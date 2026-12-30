import 'package:dio/dio.dart';
import '../../data/models/esg_models.dart';
import '../storage/auth_session_controller.dart';
import 'api_client.dart';

/// Shared Cloudflare Worker ESG Construction Safety Performance API client.
/// Queries the exact same `/api/esg/overview` endpoint as SafeSite Web so
/// numbers for the same region and period are 100% identical.
class EsgApiService {
  final ApiClient _apiClient;
  final AuthSessionController _authSession;

  EsgApiService(this._apiClient, this._authSession);

  Future<EsgOverviewModel> fetchOverview({
    required String regionId,
    int year = 2026,
    String period = 'YTD',
  }) async {
    try {
      final token = _authSession.token;
      final response = await _apiClient.dio.get<dynamic>(
        '/api/esg/overview',
        queryParameters: {
          'year': year,
          'period': period,
          'regionId': regionId.trim().toUpperCase(),
        },
        options: Options(
          headers: {
            if (token.isNotEmpty) 'Authorization': 'Bearer $token',
            'X-SafeSite-Client': 'safesite-mobile-flutter',
          },
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final status = response.statusCode ?? 500;
      final raw = response.data;
      final map = raw is Map<String, dynamic>
          ? raw
          : raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{};

      if (status >= 200 && status < 300 && map['ok'] != false) {
        return EsgOverviewModel.fromJson(map);
      }
      throw ApiException(
        map['error']?.toString() ?? '載入 ESG 安全績效資料失敗（HTTP $status）。',
        statusCode: status,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw const ApiException('ESG 安全績效查詢逾時，請稍後重試。');
      }
      if (e.type == DioExceptionType.connectionError) {
        throw const ApiException('無法連線至後端伺服器，目前無 ESG 安全績效資料。');
      }
      final data = e.response?.data;
      if (data is Map && data['error'] != null) {
        throw ApiException(
          data['error'].toString(),
          statusCode: e.response?.statusCode,
        );
      }
      throw ApiException(
        '載入 ESG 安全績效失敗（HTTP ${e.response?.statusCode ?? '未知'}）。',
        statusCode: e.response?.statusCode,
      );
    }
  }
}
