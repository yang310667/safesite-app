import 'dart:io';
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide FormData, MultipartFile, Response;
import 'package:path/path.dart' as p;
import '../config/app_config.dart';
import '../storage/auth_session_controller.dart';
import '../../data/models/photo_record_model.dart';
import 'api_client.dart';

class UploadedAssetResponse {
  final String assetId;
  final String objectKey;
  final String contentHash;
  final int fileSize;
  final DateTime uploadedAt;
  final bool deduplicated;

  const UploadedAssetResponse({
    required this.assetId,
    required this.objectKey,
    required this.contentHash,
    required this.fileSize,
    required this.uploadedAt,
    required this.deduplicated,
  });
}

/// Real Cloudflare Worker Photo API client (`/api/photos*`).
/// Authorization tokens are provided ONLY at runtime by the user — never hardcoded.
class PhotoApiService {
  final ApiClient _apiClient;

  PhotoApiService(this._apiClient);

  String get _activeRegionId {
    if (Get.isRegistered<AuthSessionController>()) {
      final auth = Get.find<AuthSessionController>();
      if (auth.isLoggedIn) return auth.activeRegionId;
    }
    return 'NORTH';
  }

  Map<String, String> _authHeaders(String authToken, String userId) => {
    'Authorization': 'Bearer ${authToken.trim()}',
    'X-SafeSite-User': userId.trim().isEmpty ? 'demo-inspector' : userId.trim(),
    'X-SafeSite-Client': 'safesite-mobile-flutter',
  };

  Future<Map<String, dynamic>> createOrEnsureRecord({
    required PhotoRecord record,
    required String authToken,
    required String userId,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/photos',
        queryParameters: {'regionId': _activeRegionId},
        data: {
          'id': record.id,
          'photoCode': record.photoCode,
          'projectId': PhotoUploadPolicy.defaultProjectId,
          'zoneId': record.zoneId.isNotEmpty ? record.zoneId : record.workZone,
          'zoneName': record.workZone,
          'contractorId': record.contractorId,
          'contractorName': record.contractorName,
          'title': record.title,
          'category': record.category.label,
          'description': record.notes,
          'workType': record.workType,
          'relatedCaseId': record.relatedCaseId.isNotEmpty
              ? record.relatedCaseId
              : null,
          'capturedAt': record.capturedAt.toIso8601String(),
          'capturedTimeSource': record.capturedTimeSource.apiValue,
        },
        options: Options(headers: _authHeaders(authToken, userId)),
      );
      return _validateOk(response);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<UploadedAssetResponse> uploadAssetFile({
    required String recordId,
    required String localFilePath,
    required String assetRole,
    String? parentAssetId,
    int? width,
    int? height,
    required String authToken,
    required String userId,
    void Function(double progress)? onProgress,
  }) async {
    final file = File(localFilePath);
    if (!await file.exists()) {
      throw const ApiException('找不到本機照片檔案，無法上傳。');
    }

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        localFilePath,
        filename: p.basename(localFilePath),
      ),
      'assetRole': assetRole,
      if (parentAssetId != null && parentAssetId.isNotEmpty)
        'parentAssetId': parentAssetId,
      if (width != null) 'width': width.toString(),
      if (height != null) 'height': height.toString(),
    });

    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/photos/${Uri.encodeComponent(recordId)}/assets',
        data: formData,
        options: Options(
          headers: _authHeaders(authToken, userId),
          contentType: 'multipart/form-data',
        ),
        onSendProgress: (sent, total) {
          if (total > 0 && onProgress != null) {
            onProgress((sent / total).clamp(0.0, 1.0));
          }
        },
      );
      final data = _validateOk(response);
      final asset = Map<String, dynamic>.from(data['asset'] as Map);
      return UploadedAssetResponse(
        assetId: asset['id']?.toString() ?? '',
        objectKey: asset['objectKey']?.toString() ?? '',
        contentHash: asset['contentHash']?.toString() ?? '',
        fileSize: (asset['fileSize'] as num?)?.toInt() ?? 0,
        uploadedAt:
            DateTime.tryParse(asset['uploadedAt']?.toString() ?? '') ??
            DateTime.now(),
        deduplicated: data['deduplicated'] == true,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<String> createComparison({
    required PhotoComparisonModel comparison,
    required String authToken,
    required String userId,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/photos/comparisons',
        data: {
          'beforeRecordId': comparison.beforeRecordId,
          'afterRecordId': comparison.afterRecordId,
          'relatedCaseId': comparison.relatedCaseId.isNotEmpty
              ? comparison.relatedCaseId
              : null,
          'description': comparison.description,
        },
        options: Options(headers: _authHeaders(authToken, userId)),
      );
      final data = _validateOk(response);
      final cmp = data['comparison'] as Map?;
      return cmp?['id']?.toString() ?? comparison.id;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> updateRecordMetadata({
    required PhotoRecord record,
    required String authToken,
    required String userId,
  }) async {
    try {
      final response = await _apiClient.dio.patch<dynamic>(
        '/api/photos/${Uri.encodeComponent(record.id)}',
        data: {
          'title': record.title,
          'zoneId': record.zoneId.isNotEmpty ? record.zoneId : record.workZone,
          'zoneName': record.workZone,
          'contractorId': record.contractorId,
          'contractorName': record.contractorName,
          'category': record.category.label,
          'description': record.notes,
          'workType': record.workType,
          'relatedCaseId': record.relatedCaseId.isNotEmpty
              ? record.relatedCaseId
              : null,
        },
        options: Options(headers: _authHeaders(authToken, userId)),
      );
      return _validateOk(response);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> deleteRemoteRecord({
    required String recordId,
    required String authToken,
    required String userId,
  }) async {
    try {
      final response = await _apiClient.dio.delete<dynamic>(
        '/api/photos/${Uri.encodeComponent(recordId)}',
        options: Options(headers: _authHeaders(authToken, userId)),
      );
      if (response.statusCode == 404) return;
      _validateOk(response);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return;
      throw _mapError(e);
    }
  }

  Map<String, dynamic> _validateOk(Response<dynamic> response) {
    final status = response.statusCode ?? 500;
    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (status >= 200 && status < 300) {
      return body;
    }
    final err = body['error']?.toString() ?? '雲端照片服務回應錯誤 (HTTP $status)';
    throw ApiException(err, statusCode: status);
  }

  ApiException _mapError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map && data['error'] != null) {
      return ApiException(data['error'].toString(), statusCode: status);
    }
    if (e.type == DioExceptionType.connectionError) {
      return const ApiException('目前無網路或無法連線至後端伺服器，照片已保留於本機待上傳佇列。');
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const ApiException('上傳逾時，照片已保留於本機，請於訊號穩定時重試。');
    }
    return ApiException(
      '雲端同步失敗（HTTP ${status ?? '未知'}），本機照片已安全保留。',
      statusCode: status,
    );
  }
}
