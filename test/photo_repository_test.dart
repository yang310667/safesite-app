import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:safesite_app/core/network/api_client.dart';
import 'package:safesite_app/core/storage/local_storage_service.dart';
import 'package:safesite_app/core/storage/photo_file_storage_service.dart';
import 'package:safesite_app/core/storage/photo_image_processor.dart';
import 'package:safesite_app/core/storage/r2_upload_gateway.dart';
import 'package:safesite_app/data/models/photo_record_model.dart';
import 'package:safesite_app/data/repositories/photo_repository.dart';
import 'package:safesite_app/modules/photos/photos_controller.dart';

class _MemoryStorage implements KeyValueStorage {
  final Map<String, String> store = {};

  @override
  Future<String?> getString(String key) async => store[key];

  @override
  Future<void> remove(String key) async => store.remove(key);

  @override
  Future<void> setString(String key, String value) async => store[key] = value;
}

class _NoopFileStorage extends PhotoFileStorageService {
  int deleteCount = 0;

  @override
  Future<String> persistImageFile(
    String sourcePath, {
    required String recordId,
  }) async => '/persisted/$recordId.jpg';

  @override
  Future<String> persistImageBytes(
    Uint8List bytes, {
    required String recordId,
    required String suffix,
    String ext = '.jpg',
  }) async => '/persisted/${recordId}_$suffix$ext';

  @override
  Future<void> deletePersistedImageIfOwned(String imagePath) async {
    deleteCount += 1;
  }
}

class _FakeCloudGateway implements PhotoCloudUploadGateway {
  String _token = '';
  String _user = 'demo-inspector';
  bool shouldFail = false;
  int syncCalls = 0;

  @override
  String get activeUserId => _user;

  @override
  bool get hasAuthorization => _token.isNotEmpty;

  @override
  void clearAuthorization() => _token = '';

  @override
  void setAuthorization({required String token, required String userId}) {
    _token = token.trim();
    _user = userId.trim();
  }

  @override
  Future<void> deleteRemoteRecord(String recordId) async {}

  @override
  Future<String?> syncComparison(PhotoComparisonModel comparison) async =>
      'remote-${comparison.id}';

  @override
  Future<PhotoSyncResult> syncRecord(
    PhotoRecord record, {
    void Function(double progress)? onProgress,
  }) async {
    syncCalls += 1;
    if (!hasAuthorization) {
      return PhotoSyncResult(
        synced: false,
        updatedRecord: record.copyWith(syncStatus: PhotoSyncStatus.localOnly),
        message: '未授權',
      );
    }
    if (shouldFail) {
      throw const ApiException('離線或網路失敗');
    }
    onProgress?.call(1.0);
    return PhotoSyncResult(
      synced: true,
      updatedRecord: record.copyWith(
        syncStatus: PhotoSyncStatus.synced,
        uploadedAt: DateTime(2026, 12, 28, 17, 0),
        clearSyncError: true,
      ),
      message: '已同步',
    );
  }
}

void main() {
  test(
    'LocalPhotoRepository seeds 12 Demo records and 3 before/after comparisons covering all 8 topics',
    () async {
      final storage = _MemoryStorage();
      final repo = LocalPhotoRepository(
        storage: storage,
        fileStorage: _NoopFileStorage(),
        cloudUploadGateway: _FakeCloudGateway(),
      );

      final seeded = await repo.loadAll();
      expect(seeded.length, 12);
      expect(seeded.every((e) => e.isDemo), isTrue);

      final topics = seeded.map((e) => e.workType).toSet();
      for (final requiredTopic in [
        '施工架巡檢',
        '吊掛作業',
        '臨時用電',
        '動火作業',
        '個人防護具',
        '開口防護',
        '局限空間',
        '工地整理整頓',
      ]) {
        expect(topics, contains(requiredTopic));
      }

      final comparisons = await repo.loadComparisons();
      expect(comparisons.length, greaterThanOrEqualTo(3));
      expect(
        comparisons.map((c) => c.relatedCaseId),
        containsAll(['RA-001', 'RA-002', 'RA-003']),
      );
    },
  );

  test(
    'PhotoImageProcessor resizes long edge <= 1920, rotates, computes SHA-256, and rejects invalid/oversized files',
    () {
      // 2400 x 1200 image -> resized to 1920 x 960, and with 90deg rotation -> 960 x 1920
      final rawImg = img.Image(width: 2400, height: 1200);
      img.fill(rawImg, color: img.ColorRgb8(15, 118, 110));
      final rawPng = Uint8List.fromList(img.encodePng(rawImg));

      final processed = PhotoImageProcessor.processImageBytes(
        rawPng,
        rotationDegrees: 90,
      );
      expect(processed.width, 960);
      expect(processed.height, 1920);
      expect(processed.mimeType, 'image/jpeg');
      expect(processed.sha256Hash.length, 64);
      expect(processed.fileSize, lessThan(5 * 1024 * 1024));

      // Reject invalid non-image bytes
      expect(
        () => PhotoImageProcessor.processImageBytes(
          Uint8List.fromList([1, 2, 3, 4, 5]),
        ),
        throwsA(isA<PhotoValidationException>()),
      );

      // Reject image exceeding tiny configured max size
      expect(
        () => PhotoImageProcessor.processImageBytes(
          rawPng,
          maxFileSizeBytes: 100,
        ),
        throwsA(isA<PhotoValidationException>()),
      );
    },
  );

  test(
    'Offline sync keeps local record intact on failure and succeeds on manual retry after auth',
    () async {
      final storage = _MemoryStorage();
      final fileStorage = _NoopFileStorage();
      final gateway = _FakeCloudGateway();
      final repo = LocalPhotoRepository(
        storage: storage,
        fileStorage: fileStorage,
        cloudUploadGateway: gateway,
      );

      final custom = PhotoRecord(
        id: 'photo-offline-001',
        photoCode: 'PH-20261228-101',
        title: '離線拍攝測試紀錄',
        capturedAt: DateTime(2026, 12, 28, 16, 30),
        workZone: 'A區 鋼構主體',
        category: PhotoCategory.safetyDefect,
        assets: const [
          PhotoAssetItem(
            id: 'ast-1',
            localPath: '/persisted/orig.jpg',
            annotatedLocalPath: '/persisted/ann.jpg',
            fileSize: 120000,
          ),
        ],
        isDemo: false,
        syncStatus: PhotoSyncStatus.localOnly,
      );
      await repo.saveRecord(custom);

      final controller = PhotosController(repo);
      await controller.loadAllData();

      // Without auth: stays localOnly and does not call remote sync
      final unauthOk = await controller.syncSingleRecord('photo-offline-001');
      expect(unauthOk, isFalse);
      expect(
        controller.findRecordById('photo-offline-001')!.syncStatus,
        PhotoSyncStatus.localOnly,
      );

      // Authorize, simulate offline failure -> status becomes uploadFailed, local file NOT deleted
      controller.setCloudAuthorization(token: 'test-token', userId: 'tester');
      gateway.shouldFail = true;
      final failOk = await controller.syncSingleRecord('photo-offline-001');
      expect(failOk, isFalse);
      final failedRec = controller.findRecordById('photo-offline-001')!;
      expect(failedRec.syncStatus, PhotoSyncStatus.uploadFailed);
      expect(failedRec.retryCount, 1);
      expect(fileStorage.deleteCount, 0);
      expect(failedRec.assets.first.localPath, '/persisted/orig.jpg');
      expect(failedRec.assets.first.annotatedLocalPath, '/persisted/ann.jpg');

      // Network restored -> manual retry succeeds
      gateway.shouldFail = false;
      final retryOk = await controller.syncSingleRecord(
        'photo-offline-001',
        manualRetry: true,
      );
      expect(retryOk, isTrue);
      final syncedRec = controller.findRecordById('photo-offline-001')!;
      expect(syncedRec.syncStatus, PhotoSyncStatus.synced);
      expect(syncedRec.uploadedAt, isNotNull);

      controller.onClose();
    },
  );
}
