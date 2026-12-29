import 'dart:convert';
import '../../core/widgets/status_badge.dart';

enum PhotoCategory {
  dailyInspection('日常巡檢', BadgeTone.primary),
  safetyDefect('工安缺失', BadgeTone.danger),
  beforeImprovement('改善前', BadgeTone.warning),
  afterImprovement('改善後', BadgeTone.success),
  highRiskWork('高風險作業', BadgeTone.danger),
  other('其他', BadgeTone.neutral);

  final String label;
  final BadgeTone tone;

  const PhotoCategory(this.label, this.tone);

  static PhotoCategory fromLabel(String? value) {
    return PhotoCategory.values.firstWhere(
      (e) => e.label == value || e.name == value,
      orElse: () => PhotoCategory.other,
    );
  }
}

enum PhotoSyncStatus {
  localOnly('僅本機', BadgeTone.neutral),
  pendingUpload('待上傳', BadgeTone.info),
  uploading('上傳中', BadgeTone.warning),
  synced('已同步', BadgeTone.success),
  uploadFailed('上傳失敗', BadgeTone.danger);

  final String label;
  final BadgeTone tone;

  const PhotoSyncStatus(this.label, this.tone);

  static PhotoSyncStatus fromName(String? value) {
    return PhotoSyncStatus.values.firstWhere(
      (e) => e.name == value || e.label == value,
      orElse: () => PhotoSyncStatus.localOnly,
    );
  }
}

enum CapturedTimeSource {
  camera('camera', '裝置相機拍攝時間（僅供參考）'),
  galleryImport('gallery_import', '相簿匯入時間（僅供參考）'),
  demoSeed('demo_seed', 'Demo 預設時間');

  final String apiValue;
  final String label;
  const CapturedTimeSource(this.apiValue, this.label);

  static CapturedTimeSource fromApiValue(String? value) {
    return CapturedTimeSource.values.firstWhere(
      (e) => e.apiValue == value || e.name == value,
      orElse: () => CapturedTimeSource.camera,
    );
  }
}

/// Represents a single image inside a multi-photo record.
/// Original photo and optional annotated derivative are ALWAYS stored separately.
class PhotoAssetItem {
  final String id;
  final String localPath;
  final String? annotatedLocalPath;
  final bool isAssetImage;
  final String mimeType;
  final int fileSize;
  final int? width;
  final int? height;
  final String contentHash;
  final String? annotatedContentHash;
  final String? remoteAssetId;
  final String? remoteAnnotatedAssetId;
  final DateTime? uploadedAt;

  const PhotoAssetItem({
    required this.id,
    required this.localPath,
    this.annotatedLocalPath,
    this.isAssetImage = false,
    this.mimeType = 'image/jpeg',
    this.fileSize = 0,
    this.width,
    this.height,
    this.contentHash = '',
    this.annotatedContentHash,
    this.remoteAssetId,
    this.remoteAnnotatedAssetId,
    this.uploadedAt,
  });

  bool get hasAnnotation =>
      annotatedLocalPath != null && annotatedLocalPath!.isNotEmpty;

  String get displayPath => hasAnnotation ? annotatedLocalPath! : localPath;

  PhotoAssetItem copyWith({
    String? id,
    String? localPath,
    String? annotatedLocalPath,
    bool clearAnnotation = false,
    bool? isAssetImage,
    String? mimeType,
    int? fileSize,
    int? width,
    int? height,
    String? contentHash,
    String? annotatedContentHash,
    String? remoteAssetId,
    String? remoteAnnotatedAssetId,
    DateTime? uploadedAt,
  }) {
    return PhotoAssetItem(
      id: id ?? this.id,
      localPath: localPath ?? this.localPath,
      annotatedLocalPath: clearAnnotation
          ? null
          : (annotatedLocalPath ?? this.annotatedLocalPath),
      isAssetImage: isAssetImage ?? this.isAssetImage,
      mimeType: mimeType ?? this.mimeType,
      fileSize: fileSize ?? this.fileSize,
      width: width ?? this.width,
      height: height ?? this.height,
      contentHash: contentHash ?? this.contentHash,
      annotatedContentHash: clearAnnotation
          ? null
          : (annotatedContentHash ?? this.annotatedContentHash),
      remoteAssetId: remoteAssetId ?? this.remoteAssetId,
      remoteAnnotatedAssetId:
          remoteAnnotatedAssetId ?? this.remoteAnnotatedAssetId,
      uploadedAt: uploadedAt ?? this.uploadedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'localPath': localPath,
    'annotatedLocalPath': annotatedLocalPath,
    'isAssetImage': isAssetImage,
    'mimeType': mimeType,
    'fileSize': fileSize,
    'width': width,
    'height': height,
    'contentHash': contentHash,
    'annotatedContentHash': annotatedContentHash,
    'remoteAssetId': remoteAssetId,
    'remoteAnnotatedAssetId': remoteAnnotatedAssetId,
    'uploadedAt': uploadedAt?.toIso8601String(),
  };

  factory PhotoAssetItem.fromJson(Map<String, dynamic> json) {
    return PhotoAssetItem(
      id: json['id']?.toString() ?? '',
      localPath: json['localPath']?.toString() ?? '',
      annotatedLocalPath: json['annotatedLocalPath']?.toString(),
      isAssetImage: json['isAssetImage'] == true,
      mimeType: json['mimeType']?.toString() ?? 'image/jpeg',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      width: (json['width'] as num?)?.toInt(),
      height: (json['height'] as num?)?.toInt(),
      contentHash: json['contentHash']?.toString() ?? '',
      annotatedContentHash: json['annotatedContentHash']?.toString(),
      remoteAssetId: json['remoteAssetId']?.toString(),
      remoteAnnotatedAssetId: json['remoteAnnotatedAssetId']?.toString(),
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'].toString())
          : null,
    );
  }
}

class PhotoRecord {
  final String id;
  final String photoCode;
  final String title;
  final DateTime capturedAt;
  final CapturedTimeSource capturedTimeSource;
  final DateTime createdAt;
  final DateTime? uploadedAt;
  final String zoneId;
  final String workZone;
  final String? contractorId;
  final String contractorName;
  final PhotoCategory category;
  final String workType;
  final String relatedCaseId;
  final String notes;
  final List<PhotoAssetItem> assets;
  final bool isDemo;
  final PhotoSyncStatus syncStatus;
  final int retryCount;
  final String? lastSyncError;

  const PhotoRecord({
    required this.id,
    required this.photoCode,
    required this.title,
    required this.capturedAt,
    this.capturedTimeSource = CapturedTimeSource.camera,
    DateTime? createdAt,
    this.uploadedAt,
    this.zoneId = '',
    required this.workZone,
    this.contractorId,
    this.contractorName = '',
    required this.category,
    this.workType = '',
    this.relatedCaseId = '',
    this.notes = '',
    required this.assets,
    this.isDemo = false,
    this.syncStatus = PhotoSyncStatus.localOnly,
    this.retryCount = 0,
    this.lastSyncError,
  }) : createdAt = createdAt ?? capturedAt;

  /// Convenience accessors for primary thumbnail / backwards compatibility.
  String get imagePath => assets.isNotEmpty ? assets.first.displayPath : '';
  String get originalImagePath =>
      assets.isNotEmpty ? assets.first.localPath : '';
  bool get isAssetImage =>
      assets.isNotEmpty ? assets.first.isAssetImage : false;
  int get totalFileSize =>
      assets.fold<int>(0, (sum, item) => sum + item.fileSize);
  bool get hasAnnotatedAssets => assets.any((a) => a.hasAnnotation);

  PhotoRecord copyWith({
    String? id,
    String? photoCode,
    String? title,
    DateTime? capturedAt,
    CapturedTimeSource? capturedTimeSource,
    DateTime? createdAt,
    DateTime? uploadedAt,
    String? zoneId,
    String? workZone,
    String? contractorId,
    String? contractorName,
    PhotoCategory? category,
    String? workType,
    String? relatedCaseId,
    String? notes,
    List<PhotoAssetItem>? assets,
    bool? isDemo,
    PhotoSyncStatus? syncStatus,
    int? retryCount,
    String? lastSyncError,
    bool clearSyncError = false,
  }) {
    return PhotoRecord(
      id: id ?? this.id,
      photoCode: photoCode ?? this.photoCode,
      title: title ?? this.title,
      capturedAt: capturedAt ?? this.capturedAt,
      capturedTimeSource: capturedTimeSource ?? this.capturedTimeSource,
      createdAt: createdAt ?? this.createdAt,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      zoneId: zoneId ?? this.zoneId,
      workZone: workZone ?? this.workZone,
      contractorId: contractorId ?? this.contractorId,
      contractorName: contractorName ?? this.contractorName,
      category: category ?? this.category,
      workType: workType ?? this.workType,
      relatedCaseId: relatedCaseId ?? this.relatedCaseId,
      notes: notes ?? this.notes,
      assets: assets ?? this.assets,
      isDemo: isDemo ?? this.isDemo,
      syncStatus: syncStatus ?? this.syncStatus,
      retryCount: retryCount ?? this.retryCount,
      lastSyncError: clearSyncError
          ? null
          : (lastSyncError ?? this.lastSyncError),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'photoCode': photoCode,
    'title': title,
    'capturedAt': capturedAt.toIso8601String(),
    'capturedTimeSource': capturedTimeSource.apiValue,
    'createdAt': createdAt.toIso8601String(),
    'uploadedAt': uploadedAt?.toIso8601String(),
    'zoneId': zoneId,
    'workZone': workZone,
    'contractorId': contractorId,
    'contractorName': contractorName,
    'category': category.label,
    'workType': workType,
    'relatedCaseId': relatedCaseId,
    'notes': notes,
    'assets': assets.map((e) => e.toJson()).toList(),
    'isDemo': isDemo,
    'syncStatus': syncStatus.name,
    'retryCount': retryCount,
    'lastSyncError': lastSyncError,
  };

  factory PhotoRecord.fromJson(Map<String, dynamic> json) {
    final parsedAssets = <PhotoAssetItem>[];
    final rawAssets = json['assets'];
    if (rawAssets is List) {
      for (final item in rawAssets) {
        if (item is Map) {
          parsedAssets.add(
            PhotoAssetItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    } else if ((json['imagePath']?.toString() ?? '').isNotEmpty) {
      // Backwards-compatible migration from Day 1 single-image record format.
      parsedAssets.add(
        PhotoAssetItem(
          id: '${json['id'] ?? 'legacy'}-asset-0',
          localPath: json['imagePath'].toString(),
          isAssetImage: json['isAssetImage'] == true,
        ),
      );
    }

    final captured =
        DateTime.tryParse(json['capturedAt']?.toString() ?? '') ??
        DateTime.now();

    return PhotoRecord(
      id: json['id']?.toString() ?? '',
      photoCode: json['photoCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      capturedAt: captured,
      capturedTimeSource: CapturedTimeSource.fromApiValue(
        json['capturedTimeSource']?.toString(),
      ),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? captured,
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'].toString())
          : null,
      zoneId: json['zoneId']?.toString() ?? '',
      workZone: json['workZone']?.toString() ?? '',
      contractorId: json['contractorId']?.toString(),
      contractorName: json['contractorName']?.toString() ?? '',
      category: PhotoCategory.fromLabel(json['category']?.toString()),
      workType: json['workType']?.toString() ?? '',
      relatedCaseId: json['relatedCaseId']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      assets: parsedAssets,
      isDemo: json['isDemo'] == true,
      syncStatus: PhotoSyncStatus.fromName(json['syncStatus']?.toString()),
      retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
      lastSyncError: json['lastSyncError']?.toString(),
    );
  }

  static String encodeList(List<PhotoRecord> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<PhotoRecord> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((e) => PhotoRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}

class PhotoComparisonModel {
  final String id;
  final String beforeRecordId;
  final String afterRecordId;
  final String relatedCaseId;
  final String description;
  final DateTime createdAt;
  final bool isDemo;
  final PhotoSyncStatus syncStatus;
  final String? remoteId;

  const PhotoComparisonModel({
    required this.id,
    required this.beforeRecordId,
    required this.afterRecordId,
    this.relatedCaseId = '',
    this.description = '',
    required this.createdAt,
    this.isDemo = false,
    this.syncStatus = PhotoSyncStatus.localOnly,
    this.remoteId,
  });

  PhotoComparisonModel copyWith({
    PhotoSyncStatus? syncStatus,
    String? remoteId,
  }) {
    return PhotoComparisonModel(
      id: id,
      beforeRecordId: beforeRecordId,
      afterRecordId: afterRecordId,
      relatedCaseId: relatedCaseId,
      description: description,
      createdAt: createdAt,
      isDemo: isDemo,
      syncStatus: syncStatus ?? this.syncStatus,
      remoteId: remoteId ?? this.remoteId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'beforeRecordId': beforeRecordId,
    'afterRecordId': afterRecordId,
    'relatedCaseId': relatedCaseId,
    'description': description,
    'createdAt': createdAt.toIso8601String(),
    'isDemo': isDemo,
    'syncStatus': syncStatus.name,
    'remoteId': remoteId,
  };

  factory PhotoComparisonModel.fromJson(Map<String, dynamic> json) {
    return PhotoComparisonModel(
      id: json['id']?.toString() ?? '',
      beforeRecordId: json['beforeRecordId']?.toString() ?? '',
      afterRecordId: json['afterRecordId']?.toString() ?? '',
      relatedCaseId: json['relatedCaseId']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isDemo: json['isDemo'] == true,
      syncStatus: PhotoSyncStatus.fromName(json['syncStatus']?.toString()),
      remoteId: json['remoteId']?.toString(),
    );
  }

  static String encodeList(List<PhotoComparisonModel> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<PhotoComparisonModel> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((e) => PhotoComparisonModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
