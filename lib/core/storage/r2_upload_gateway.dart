import '../network/photo_api_service.dart';
import '../../data/models/photo_record_model.dart';
import 'demo_auth_session.dart';

class PhotoSyncResult {
  final bool synced;
  final PhotoRecord updatedRecord;
  final String message;

  const PhotoSyncResult({
    required this.synced,
    required this.updatedRecord,
    required this.message,
  });
}

abstract class PhotoCloudUploadGateway {
  bool get hasAuthorization;
  String get activeUserId;
  void setAuthorization({required String token, required String userId});
  void clearAuthorization();

  Future<PhotoSyncResult> syncRecord(
    PhotoRecord record, {
    void Function(double progress)? onProgress,
  });

  Future<String?> syncComparison(PhotoComparisonModel comparison);
  Future<void> deleteRemoteRecord(String recordId);
}

/// Day 2 Worker R2/D1 Gateway implementation backed by shared [DemoAuthSessionService].
/// - Without runtime test authorization token: refuses remote writes cleanly and keeps record local-only.
/// - With valid token: creates D1 record + uploads original and optional annotated derivative to R2 via Worker.
class WorkerR2PhotoGateway implements PhotoCloudUploadGateway {
  final PhotoApiService _apiService;
  final DemoAuthSessionService _authSession;

  WorkerR2PhotoGateway(this._apiService, [DemoAuthSessionService? authSession])
    : _authSession = authSession ?? DemoAuthSessionService();

  @override
  bool get hasAuthorization => _authSession.hasAuthorization;

  @override
  String get activeUserId => _authSession.userId;

  String get _authToken => _authSession.token;
  String get _userId => _authSession.userId;

  @override
  void setAuthorization({required String token, required String userId}) {
    _authSession.setAuthorization(token: token, userId: userId);
  }

  @override
  void clearAuthorization() {
    _authSession.clearAuthorization();
  }

  @override
  Future<PhotoSyncResult> syncRecord(
    PhotoRecord record, {
    void Function(double progress)? onProgress,
  }) async {
    if (!hasAuthorization) {
      return PhotoSyncResult(
        synced: false,
        updatedRecord: record.copyWith(
          syncStatus: PhotoSyncStatus.localOnly,
          lastSyncError: '尚未輸入測試授權憑證，照片僅保存於本機。',
        ),
        message: '尚未授權：照片已保留於本機，輸入測試授權憑證後即可同步至隔離 Demo 雲端。',
      );
    }

    if (record.isDemo) {
      return PhotoSyncResult(
        synced: true,
        updatedRecord: record.copyWith(
          syncStatus: PhotoSyncStatus.synced,
          clearSyncError: true,
        ),
        message: 'Demo 展示資料已內建於本機與雲端展示庫。',
      );
    }

    // 1. Ensure D1 record metadata exists; if already created on remote, PATCH updated metadata
    //    so note/title edits in APP stay consistent with Cloudflare D1 & SafeSite Web.
    onProgress?.call(0.1);
    final ensureRes = await _apiService.createOrEnsureRecord(
      record: record,
      authToken: _authToken,
      userId: _userId,
    );
    if (ensureRes['deduplicated'] == true || ensureRes['existed'] == true) {
      await _apiService.updateRecordMetadata(
        record: record,
        authToken: _authToken,
        userId: _userId,
      );
    }

    // 2. Upload each asset (original first, then optional annotated derivative separately)
    final updatedAssets = <PhotoAssetItem>[];
    final totalSteps = record.assets.fold<int>(
      0,
      (sum, a) => sum + 1 + (a.hasAnnotation ? 1 : 0),
    );
    var completedSteps = 0;
    DateTime? latestUploadedAt;

    for (final asset in record.assets) {
      var nextAsset = asset;

      if (!asset.isAssetImage &&
          (asset.remoteAssetId == null || asset.remoteAssetId!.isEmpty)) {
        final res = await _apiService.uploadAssetFile(
          recordId: record.id,
          localFilePath: asset.localPath,
          assetRole: 'original',
          width: asset.width,
          height: asset.height,
          authToken: _authToken,
          userId: _userId,
          onProgress: (p) {
            if (totalSteps > 0) {
              onProgress?.call(
                (0.1 + 0.85 * ((completedSteps + p) / totalSteps)).clamp(
                  0.1,
                  0.95,
                ),
              );
            }
          },
        );
        latestUploadedAt = res.uploadedAt;
        nextAsset = nextAsset.copyWith(
          remoteAssetId: res.assetId,
          contentHash: res.contentHash,
          fileSize: res.fileSize,
          uploadedAt: res.uploadedAt,
        );
      }
      completedSteps += 1;

      if (nextAsset.hasAnnotation &&
          (nextAsset.remoteAnnotatedAssetId == null ||
              nextAsset.remoteAnnotatedAssetId!.isEmpty)) {
        final annRes = await _apiService.uploadAssetFile(
          recordId: record.id,
          localFilePath: nextAsset.annotatedLocalPath!,
          assetRole: 'annotated',
          parentAssetId: nextAsset.remoteAssetId,
          authToken: _authToken,
          userId: _userId,
          onProgress: (p) {
            if (totalSteps > 0) {
              onProgress?.call(
                (0.1 + 0.85 * ((completedSteps + p) / totalSteps)).clamp(
                  0.1,
                  0.98,
                ),
              );
            }
          },
        );
        latestUploadedAt = annRes.uploadedAt;
        nextAsset = nextAsset.copyWith(
          remoteAnnotatedAssetId: annRes.assetId,
          annotatedContentHash: annRes.contentHash,
          uploadedAt: annRes.uploadedAt,
        );
        completedSteps += 1;
      }

      updatedAssets.add(nextAsset);
    }

    onProgress?.call(1.0);
    final syncedRecord = record.copyWith(
      assets: updatedAssets,
      uploadedAt: latestUploadedAt ?? DateTime.now(),
      syncStatus: PhotoSyncStatus.synced,
      retryCount: 0,
      clearSyncError: true,
    );

    return PhotoSyncResult(
      synced: true,
      updatedRecord: syncedRecord,
      message: '已成功同步至 Cloudflare D1 與 R2 隔離 Demo 環境。',
    );
  }

  @override
  Future<String?> syncComparison(PhotoComparisonModel comparison) async {
    if (!hasAuthorization || comparison.isDemo) return null;
    return _apiService.createComparison(
      comparison: comparison,
      authToken: _authToken,
      userId: _userId,
    );
  }

  @override
  Future<void> deleteRemoteRecord(String recordId) async {
    if (!hasAuthorization) return;
    await _apiService.deleteRemoteRecord(
      recordId: recordId,
      authToken: _authToken,
      userId: _userId,
    );
  }
}
