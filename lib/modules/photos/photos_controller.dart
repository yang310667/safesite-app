import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../core/storage/demo_auth_session.dart';
import '../../core/storage/photo_image_processor.dart';
import '../../data/models/photo_record_model.dart';
import '../../data/repositories/photo_repository.dart';

/// Draft item in the photo creation/edit form before saving.
class DraftPhotoAsset {
  final String id;
  final String sourcePath;
  final bool isAssetImage;
  final int rotationDegrees;
  final Uint8List? annotatedBytes;
  final String? existingAnnotatedPath;
  final PhotoAssetItem? existingAsset;

  const DraftPhotoAsset({
    required this.id,
    required this.sourcePath,
    this.isAssetImage = false,
    this.rotationDegrees = 0,
    this.annotatedBytes,
    this.existingAnnotatedPath,
    this.existingAsset,
  });

  bool get hasAnnotation =>
      annotatedBytes != null ||
      (existingAnnotatedPath != null && existingAnnotatedPath!.isNotEmpty);

  DraftPhotoAsset copyWith({
    int? rotationDegrees,
    Uint8List? annotatedBytes,
    bool clearAnnotation = false,
  }) {
    return DraftPhotoAsset(
      id: id,
      sourcePath: sourcePath,
      isAssetImage: isAssetImage,
      rotationDegrees: rotationDegrees ?? this.rotationDegrees,
      annotatedBytes: clearAnnotation
          ? null
          : (annotatedBytes ?? this.annotatedBytes),
      existingAnnotatedPath: clearAnnotation ? null : existingAnnotatedPath,
      existingAsset: existingAsset,
    );
  }
}

class PhotosController extends GetxController {
  final PhotoRepository _repository;
  final ImagePicker _imagePicker;

  PhotosController(this._repository, {ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final RxList<PhotoRecord> records = <PhotoRecord>[].obs;
  final RxList<PhotoComparisonModel> comparisons = <PhotoComparisonModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxBool isSyncingQueue = false.obs;

  // Authorization state (runtime-only token; never hardcoded)
  final RxBool hasCloudAuth = false.obs;
  final RxString activeCloudUser = 'demo-inspector'.obs;

  // Upload progress per recordId (0.0 .. 1.0)
  final RxMap<String, double> uploadProgress = <String, double>{}.obs;

  // Filters
  final RxString selectedZone = ''.obs;
  final RxString selectedContractor = ''.obs;
  final Rxn<PhotoCategory> selectedCategory = Rxn<PhotoCategory>();
  final Rxn<DateTime> selectedDate = Rxn<DateTime>();
  final RxString searchQuery = ''.obs;

  List<String> get availableZones {
    final zones = <String>{
      ...LocalPhotoRepository.defaultWorkZones,
      ...records.map((e) => e.workZone).where((z) => z.isNotEmpty),
    };
    return zones.toList();
  }

  List<String> get availableContractors {
    final contractors = <String>{
      ...LocalPhotoRepository.defaultContractors,
      ...records.map((e) => e.contractorName).where((c) => c.isNotEmpty),
    };
    return contractors.toList();
  }

  List<String> get availableWorkTypes => LocalPhotoRepository.defaultWorkTypes;

  bool get hasActiveFilters =>
      selectedZone.value.isNotEmpty ||
      selectedContractor.value.isNotEmpty ||
      selectedCategory.value != null ||
      selectedDate.value != null ||
      searchQuery.value.trim().isNotEmpty;

  int get pendingSyncCount => records
      .where(
        (r) =>
            !r.isDemo &&
            (r.syncStatus == PhotoSyncStatus.pendingUpload ||
                r.syncStatus == PhotoSyncStatus.uploadFailed ||
                r.syncStatus == PhotoSyncStatus.localOnly),
      )
      .length;

  List<PhotoRecord> get filteredRecords {
    final q = searchQuery.value.trim().toLowerCase();
    return records.where((item) {
      if (selectedZone.value.isNotEmpty &&
          item.workZone != selectedZone.value) {
        return false;
      }
      if (selectedContractor.value.isNotEmpty &&
          item.contractorName != selectedContractor.value) {
        return false;
      }
      if (selectedCategory.value != null &&
          item.category != selectedCategory.value) {
        return false;
      }
      if (selectedDate.value != null) {
        final d = selectedDate.value!;
        if (item.capturedAt.year != d.year ||
            item.capturedAt.month != d.month ||
            item.capturedAt.day != d.day) {
          return false;
        }
      }
      if (q.isNotEmpty) {
        final match =
            item.title.toLowerCase().contains(q) ||
            item.photoCode.toLowerCase().contains(q) ||
            item.workType.toLowerCase().contains(q) ||
            item.relatedCaseId.toLowerCase().contains(q) ||
            item.contractorName.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    hasCloudAuth.value = _repository.cloudUploadGateway.hasAuthorization;
    activeCloudUser.value = _repository.cloudUploadGateway.activeUserId;
    if (Get.isRegistered<DemoAuthSessionService>()) {
      final session = Get.find<DemoAuthSessionService>();
      ever<String>(session.tokenObs, (_) {
        hasCloudAuth.value = _repository.cloudUploadGateway.hasAuthorization;
      });
      ever<String>(session.userIdObs, (_) {
        activeCloudUser.value = _repository.cloudUploadGateway.activeUserId;
      });
    }
    if (Get.isRegistered<AuthSessionController>()) {
      Get.find<AuthSessionController>().registerRegionalHooks(
        onClearPreviousRegion: clearRegionalData,
        onLoadNewRegion: (_) => loadAllData(),
      );
    }
    loadAllData();
  }

  void clearRegionalData() {
    records.clear();
    comparisons.clear();
    uploadProgress.clear();
    selectedZone.value = '';
    selectedContractor.value = '';
    selectedCategory.value = null;
    selectedDate.value = null;
    searchQuery.value = '';
  }

  Future<void> loadAllData() async {
    isLoading.value = true;
    try {
      final loadedRecords = await _repository.loadAll();
      final loadedComparisons = await _repository.loadComparisons();
      records.assignAll(loadedRecords);
      comparisons.assignAll(loadedComparisons);
    } finally {
      isLoading.value = false;
    }
  }

  void setCloudAuthorization({required String token, required String userId}) {
    _repository.cloudUploadGateway.setAuthorization(
      token: token,
      userId: userId,
    );
    hasCloudAuth.value = _repository.cloudUploadGateway.hasAuthorization;
    activeCloudUser.value = _repository.cloudUploadGateway.activeUserId;
  }

  void clearCloudAuthorization() {
    _repository.cloudUploadGateway.clearAuthorization();
    hasCloudAuth.value = false;
  }

  void setZoneFilter(String zone) {
    selectedZone.value = selectedZone.value == zone ? '' : zone;
  }

  void applyContractorFilter(String contractorName) {
    selectedZone.value = '';
    selectedCategory.value = null;
    selectedDate.value = null;
    searchQuery.value = '';
    selectedContractor.value = contractorName.trim();
  }

  void setCategoryFilter(PhotoCategory? category) {
    selectedCategory.value = selectedCategory.value == category
        ? null
        : category;
  }

  void setDateFilter(DateTime? date) {
    selectedDate.value = date;
  }

  void clearFilters() {
    selectedZone.value = '';
    selectedContractor.value = '';
    selectedCategory.value = null;
    selectedDate.value = null;
    searchQuery.value = '';
  }

  String generateNextPhotoCode() {
    final datePart = DateFormat('yyyyMMdd').format(DateTime.now());
    final seq = (records.length + 1).toString().padLeft(3, '0');
    return 'PH-$datePart-$seq';
  }

  /// Single photo capture from camera or gallery.
  Future<String?> pickImageFromSource(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(source: source);
      return picked?.path;
    } on PlatformException catch (e) {
      _notifyPickerError(e, isCamera: source == ImageSource.camera);
      return null;
    } catch (_) {
      Get.snackbar(
        '無法選取照片',
        source == ImageSource.camera
            ? '此裝置目前不支援相機拍攝，請改從相簿選擇照片。'
            : '選取相簿照片時發生異常，請重試。',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.navy,
        colorText: Colors.white,
      );
      return null;
    }
  }

  /// Multi-photo selection from gallery.
  Future<List<String>> pickMultipleImagesFromGallery() async {
    try {
      final picked = await _imagePicker.pickMultiImage();
      return picked.map((e) => e.path).toList();
    } on PlatformException catch (e) {
      _notifyPickerError(e, isCamera: false);
      return const [];
    } catch (_) {
      Get.snackbar(
        '無法選取多張照片',
        '從相簿批次選取照片時發生異常，請重試。',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.navy,
        colorText: Colors.white,
      );
      return const [];
    }
  }

  void _notifyPickerError(PlatformException e, {required bool isCamera}) {
    final code = e.code.toLowerCase();
    final isDenied =
        code.contains('denied') ||
        code.contains('access') ||
        code.contains('permission');
    final isCameraUnavailable = code.contains('camera') && isCamera;

    Get.snackbar(
      isDenied
          ? '未取得裝置權限'
          : isCameraUnavailable
          ? '無法啟用相機'
          : '選取照片失敗',
      isDenied
          ? '請於系統設定中允許 SafeSite 存取${isCamera ? "相機" : "相簿"}後再試。'
          : isCameraUnavailable
          ? '目前裝置或模擬器無法使用相機，建議改由相簿選取照片。'
          : (e.message ?? '無法讀取所選照片，請稍後再試。'),
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.navy,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );
  }

  /// Validates, rotates, compresses (<=1920px, <=5MB, EXIF stripped), and saves
  /// both original and optional annotated derivative separately into durable app storage.
  Future<bool> savePhotoRecord({
    PhotoRecord? existing,
    required String photoCode,
    required String title,
    required DateTime capturedAt,
    required CapturedTimeSource capturedTimeSource,
    required String workZone,
    required String contractorName,
    required PhotoCategory category,
    required String workType,
    required String relatedCaseId,
    required String notes,
    required List<DraftPhotoAsset> draftAssets,
  }) async {
    if (draftAssets.isEmpty) {
      Get.snackbar(
        '尚未選擇照片',
        '請至少拍攝或選取一張現場照片。',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.warning,
        colorText: Colors.white,
      );
      return false;
    }

    isSaving.value = true;
    try {
      final recordId =
          existing?.id ?? 'photo-${DateTime.now().millisecondsSinceEpoch}';
      final persistedAssets = <PhotoAssetItem>[];

      for (var i = 0; i < draftAssets.length; i++) {
        final draft = draftAssets[i];

        PhotoAssetItem item;
        if (draft.isAssetImage) {
          item =
              draft.existingAsset ??
              PhotoAssetItem(
                id: draft.id,
                localPath: draft.sourcePath,
                isAssetImage: true,
              );
        } else if (draft.existingAsset != null && draft.rotationDegrees == 0) {
          item = draft.existingAsset!;
        } else {
          // Process original image: validate, rotate, resize <=1920px, JPEG compress, strip EXIF
          final rawBytes = await File(draft.sourcePath).readAsBytes();
          final processed = PhotoImageProcessor.processImageBytes(
            rawBytes,
            rotationDegrees: draft.rotationDegrees,
          );
          final savedOriginalPath = await _repository.persistProcessedBytes(
            processed.bytes,
            recordId: recordId,
            suffix: 'orig_$i',
            ext: '.jpg',
          );
          item = PhotoAssetItem(
            id: draft.id,
            localPath: savedOriginalPath,
            isAssetImage: false,
            mimeType: processed.mimeType,
            fileSize: processed.fileSize,
            width: processed.width,
            height: processed.height,
            contentHash: processed.sha256Hash,
          );
        }

        // Save annotated derivative separately — NEVER overwrite original image!
        if (draft.annotatedBytes != null) {
          final processedAnn = PhotoImageProcessor.processImageBytes(
            draft.annotatedBytes!,
          );
          final savedAnnotatedPath = await _repository.persistProcessedBytes(
            processedAnn.bytes,
            recordId: recordId,
            suffix: 'ann_$i',
            ext: '.jpg',
          );
          item = item.copyWith(
            annotatedLocalPath: savedAnnotatedPath,
            annotatedContentHash: processedAnn.sha256Hash,
          );
        } else if (draft.existingAnnotatedPath != null &&
            draft.existingAnnotatedPath!.isNotEmpty) {
          item = item.copyWith(annotatedLocalPath: draft.existingAnnotatedPath);
        }

        persistedAssets.add(item);
      }

      final zoneId =
          LocalPhotoRepository.zoneNameToId[workZone.trim()] ?? workZone.trim();
      final isDemo = existing?.isDemo ?? false;
      final initialSyncStatus = isDemo
          ? PhotoSyncStatus.localOnly
          : (hasCloudAuth.value
                ? PhotoSyncStatus.pendingUpload
                : PhotoSyncStatus.localOnly);

      final record = PhotoRecord(
        id: recordId,
        photoCode: photoCode.trim(),
        title: title.trim(),
        capturedAt: capturedAt,
        capturedTimeSource: capturedTimeSource,
        createdAt: existing?.createdAt ?? DateTime.now(),
        uploadedAt: existing?.uploadedAt,
        zoneId: zoneId,
        workZone: workZone.trim(),
        contractorName: contractorName.trim(),
        category: category,
        workType: workType.trim(),
        relatedCaseId: relatedCaseId.trim(),
        notes: notes.trim(),
        assets: persistedAssets,
        isDemo: isDemo,
        syncStatus: initialSyncStatus,
        retryCount: 0,
      );

      final updated = await _repository.saveRecord(record);
      records.assignAll(updated);

      // Foreground reliable sync if user has valid authorization token
      if (!isDemo && hasCloudAuth.value) {
        await syncSingleRecord(recordId);
      }
      return true;
    } on PhotoValidationException catch (e) {
      Get.snackbar(
        '照片格式或大小不符規範',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.danger,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
      return false;
    } on FileSystemException catch (e) {
      Get.snackbar(
        '照片儲存失敗',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.danger,
        colorText: Colors.white,
      );
      return false;
    } catch (_) {
      Get.snackbar(
        '照片儲存失敗',
        '處理或寫入本機照片時發生錯誤，請重新嘗試。',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.danger,
        colorText: Colors.white,
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Uploads a single record to Worker R2/D1 with progress & retry guard.
  /// Never deletes local files if upload fails!
  Future<bool> syncSingleRecord(
    String recordId, {
    bool manualRetry = false,
  }) async {
    final target = records.firstWhereOrNull((r) => r.id == recordId);
    if (target == null || target.isDemo) return false;

    if (!hasCloudAuth.value) {
      final localOnly = target.copyWith(
        syncStatus: PhotoSyncStatus.localOnly,
        lastSyncError: '無有效測試授權憑證，照片保留於本機，未寫入雲端 API。',
      );
      records.assignAll(await _repository.saveRecord(localOnly));
      return false;
    }

    if (!manualRetry && target.retryCount >= PhotoUploadPolicy.maxRetryCount) {
      return false;
    }

    final uploadingRecord = target.copyWith(
      syncStatus: PhotoSyncStatus.uploading,
      clearSyncError: true,
    );
    records.assignAll(await _repository.saveRecord(uploadingRecord));
    uploadProgress[recordId] = 0.05;

    try {
      final result = await _repository.cloudUploadGateway.syncRecord(
        uploadingRecord,
        onProgress: (p) => uploadProgress[recordId] = p,
      );
      records.assignAll(await _repository.saveRecord(result.updatedRecord));
      uploadProgress.remove(recordId);
      return result.synced;
    } on ApiException catch (e) {
      final failedRecord = target.copyWith(
        syncStatus: PhotoSyncStatus.uploadFailed,
        retryCount: manualRetry ? 1 : (target.retryCount + 1),
        lastSyncError: e.message,
      );
      records.assignAll(await _repository.saveRecord(failedRecord));
      uploadProgress.remove(recordId);
      return false;
    } catch (_) {
      final failedRecord = target.copyWith(
        syncStatus: PhotoSyncStatus.uploadFailed,
        retryCount: manualRetry ? 1 : (target.retryCount + 1),
        lastSyncError: '網路異常或伺服器無回應，本機照片已安全保留，請稍後重試。',
      );
      records.assignAll(await _repository.saveRecord(failedRecord));
      uploadProgress.remove(recordId);
      return false;
    }
  }

  /// Foreground batch sync for all queued / failed / local-only non-demo records.
  Future<({int synced, int failed})> syncPendingQueue({
    bool includeLocalOnly = true,
  }) async {
    if (!hasCloudAuth.value) {
      Get.snackbar(
        '尚未輸入測試授權憑證',
        '無有效授權時僅保留本機照片紀錄，請先點選右上角鑰匙圖示輸入測試 Token。',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.navy,
        colorText: Colors.white,
      );
      return (synced: 0, failed: 0);
    }

    if (isSyncingQueue.value) return (synced: 0, failed: 0);
    isSyncingQueue.value = true;
    var synced = 0;
    var failed = 0;

    try {
      final candidates = records.where((r) {
        if (r.isDemo) return false;
        if (r.syncStatus == PhotoSyncStatus.synced) return false;
        if (r.syncStatus == PhotoSyncStatus.localOnly && !includeLocalOnly) {
          return false;
        }
        return true;
      }).toList();

      for (final rec in candidates) {
        final ok = await syncSingleRecord(rec.id, manualRetry: true);
        if (ok) {
          synced += 1;
        } else {
          failed += 1;
        }
      }

      // Also sync any unsynced user-created before/after comparisons
      for (final cmp in comparisons.where(
        (c) => !c.isDemo && c.syncStatus != PhotoSyncStatus.synced,
      )) {
        try {
          final remoteId = await _repository.cloudUploadGateway.syncComparison(
            cmp,
          );
          if (remoteId != null) {
            comparisons.assignAll(
              await _repository.saveComparison(
                cmp.copyWith(
                  syncStatus: PhotoSyncStatus.synced,
                  remoteId: remoteId,
                ),
              ),
            );
          }
        } catch (_) {
          // Keep local comparison intact on failure
        }
      }
    } finally {
      isSyncingQueue.value = false;
    }

    return (synced: synced, failed: failed);
  }

  Future<void> deletePhotoRecord(String id) async {
    final target = records.firstWhereOrNull((r) => r.id == id);
    if (target != null &&
        !target.isDemo &&
        target.syncStatus == PhotoSyncStatus.synced &&
        hasCloudAuth.value) {
      try {
        await _repository.cloudUploadGateway.deleteRemoteRecord(id);
      } catch (_) {
        // Proceed with local cleanup cleanly
      }
    }
    final updated = await _repository.deleteRecord(id);
    records.assignAll(updated);
  }

  Future<void> createComparison({
    required String beforeRecordId,
    required String afterRecordId,
    required String relatedCaseId,
    required String description,
  }) async {
    var item = PhotoComparisonModel(
      id: 'cmp-${DateTime.now().millisecondsSinceEpoch}',
      beforeRecordId: beforeRecordId,
      afterRecordId: afterRecordId,
      relatedCaseId: relatedCaseId.trim(),
      description: description.trim(),
      createdAt: DateTime.now(),
      isDemo: false,
      syncStatus: PhotoSyncStatus.localOnly,
    );

    if (hasCloudAuth.value) {
      try {
        final remoteId = await _repository.cloudUploadGateway.syncComparison(
          item,
        );
        if (remoteId != null) {
          item = item.copyWith(
            syncStatus: PhotoSyncStatus.synced,
            remoteId: remoteId,
          );
        }
      } catch (_) {
        item = item.copyWith(syncStatus: PhotoSyncStatus.pendingUpload);
      }
    }

    comparisons.assignAll(await _repository.saveComparison(item));
  }

  PhotoRecord? findRecordById(String id) {
    return records.firstWhereOrNull((r) => r.id == id);
  }
}
