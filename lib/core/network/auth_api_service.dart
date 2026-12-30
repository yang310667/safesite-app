import 'package:dio/dio.dart';
import '../../data/models/auth_models.dart';
import 'api_client.dart';

/// Shared Cloudflare Worker Authentication & Region API Service.
/// Uses the exact same `/api/regions` and `/api/auth/*` endpoints as SafeSite Web.
class AuthApiService {
  final ApiClient _apiClient;

  AuthApiService(this._apiClient);

  Future<List<RegionInfo>> fetchRegions() async {
    try {
      final response = await _apiClient.dio.get<dynamic>('/api/regions');
      final data = _asMap(response);
      final raw = data['regions'] as List? ?? const [];
      final list = raw
          .whereType<Map>()
          .map((e) => RegionInfo.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return list.isEmpty ? RegionInfo.fallbackRegions : list;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AuthSessionModel> login({
    required String username,
    required String password,
    String? regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/auth/login',
        data: {
          'username': username.trim(),
          'password': password,
          if (regionId != null && regionId.trim().isNotEmpty)
            'regionId': regionId.trim().toUpperCase(),
        },
        options: Options(
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final data = _validateOk(response);
      return AuthSessionModel.fromJson(data);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AuthSessionModel> fetchMe(String token) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        '/api/auth/me',
        options: Options(
          headers: {'Authorization': 'Bearer ${token.trim()}'},
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final data = _validateOk(response);
      return AuthSessionModel.fromJson(data, fallbackToken: token);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AuthSessionModel> switchRegion({
    required String token,
    required String regionId,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/auth/switch-region',
        data: {'regionId': regionId.trim().toUpperCase()},
        options: Options(
          headers: {'Authorization': 'Bearer ${token.trim()}'},
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final data = _validateOk(response);
      return AuthSessionModel.fromJson(data, fallbackToken: token);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> logout(String token) async {
    if (token.trim().isEmpty) return;
    try {
      await _apiClient.dio.post<dynamic>(
        '/api/auth/logout',
        options: Options(
          headers: {'Authorization': 'Bearer ${token.trim()}'},
          validateStatus: (status) => status != null && status < 500,
        ),
      );
    } catch (_) {
      // Best-effort remote session revocation; local session is always cleared.
    }
  }

  Future<void> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/auth/change-password',
        data: {'currentPassword': currentPassword, 'newPassword': newPassword},
        options: Options(
          headers: {'Authorization': 'Bearer ${token.trim()}'},
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      _validateOk(response);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<String> completePasswordReset({
    required String resetToken,
    required String newPassword,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/auth/complete-password-reset',
        data: {'resetToken': resetToken.trim(), 'newPassword': newPassword},
        options: Options(
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final data = _validateOk(response);
      return data['username']?.toString() ?? '';
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Map<String, dynamic> _asMap(Response<dynamic> response) {
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw ApiException('後端認證回應格式異常。', statusCode: response.statusCode);
  }

  Map<String, dynamic> _validateOk(Response<dynamic> response) {
    final status = response.statusCode ?? 500;
    final map = _asMap(response);
    if (status >= 200 && status < 300 && map['ok'] != false) {
      return map;
    }
    throw ApiException(
      map['error']?.toString() ?? '登入驗證失敗（HTTP $status）。',
      statusCode: status,
    );
  }

  ApiException _mapError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const ApiException('認證服務連線逾時，請確認網路後再試。');
    }
    if (e.type == DioExceptionType.connectionError) {
      return const ApiException('無法連線至 SafeSite 伺服器，請確認網路狀態。');
    }
    final data = e.response?.data;
    if (data is Map && data['error'] != null) {
      return ApiException(
        data['error'].toString(),
        statusCode: e.response?.statusCode,
      );
    }
    return ApiException(
      '登入服務發生異常（HTTP ${e.response?.statusCode ?? '未知'}）。',
      statusCode: e.response?.statusCode,
    );
  }
}
