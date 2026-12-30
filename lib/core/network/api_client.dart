import 'package:dio/dio.dart';
import '../config/app_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Object? originalError;

  const ApiException(this.message, {this.statusCode, this.originalError});

  @override
  String toString() => message;
}

typedef SessionExpiredCallback = Future<void> Function(String reason);

class ApiClient {
  late final Dio dio;

  /// Invoked globally whenever an authenticated API request receives HTTP 401
  /// (expired, revoked, or disabled account session).
  SessionExpiredCallback? onUnauthorized;

  ApiClient({String? baseUrl, Dio? customDio, this.onUnauthorized}) {
    dio =
        customDio ??
        Dio(
          BaseOptions(
            baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
            sendTimeout: AppConfig.sendTimeout,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            // SafeSite Worker may return structured JSON on HTTP 400.
            validateStatus: (status) =>
                status != null &&
                ((status >= 200 && status < 300) || status == 400),
          ),
        );

    dio.interceptors.add(
      InterceptorsWrapper(
        onResponse: (response, handler) {
          _maybeNotifyUnauthorized(
            response.requestOptions,
            response.statusCode,
            response.data,
          );
          handler.next(response);
        },
        onError: (err, handler) {
          _maybeNotifyUnauthorized(
            err.requestOptions,
            err.response?.statusCode,
            err.response?.data,
          );
          handler.next(err);
        },
      ),
    );
  }

  void _maybeNotifyUnauthorized(
    RequestOptions options,
    int? statusCode,
    dynamic data,
  ) {
    if (statusCode != 401 || onUnauthorized == null) return;
    final path = options.path;
    // Ignore login/password-reset attempts (wrong password 401 is NOT a session timeout)
    if (path.contains('/api/auth/login') ||
        path.contains('/api/auth/complete-password-reset')) {
      return;
    }
    final authHeader =
        options.headers['Authorization']?.toString() ??
        options.headers['authorization']?.toString() ??
        '';
    if (!authHeader.toLowerCase().startsWith('bearer ')) return;

    String reason = '登入工作階段已逾時或遭撤銷，請重新登入。';
    if (data is Map && data['error'] != null) {
      reason = data['error'].toString();
    }
    onUnauthorized?.call(reason);
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
  }) async {
    try {
      final response = await dio.post<dynamic>(path, data: body);
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Map<String, dynamic> _normalizeResponse(Response<dynamic> response) {
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw ApiException(
      '後端回傳資料格式異常（預期 JSON 物件）。',
      statusCode: response.statusCode,
    );
  }

  ApiException _mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          '法規查詢服務連線逾時，請確認網路狀態後重試。',
          statusCode: e.response?.statusCode,
          originalError: e,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          '無法連線至 SafeSite 法規後端伺服器，請確認網路連線。',
          statusCode: e.response?.statusCode,
          originalError: e,
        );
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        final data = e.response?.data;
        String? serverMsg;
        if (data is Map) {
          serverMsg = (data['error'] ?? data['answer'] ?? data['message'])
              ?.toString();
        }
        return ApiException(
          serverMsg?.isNotEmpty == true
              ? serverMsg!
              : '伺服器回應錯誤（HTTP ${status ?? '未知'}），請稍後再試。',
          statusCode: status,
          originalError: e,
        );
      case DioExceptionType.cancel:
        return ApiException('已取消法規查詢請求。', originalError: e);
      case DioExceptionType.badCertificate:
        return ApiException('HTTPS 安全憑證驗證失敗，請檢查裝置日期或網路環境。', originalError: e);
      case DioExceptionType.unknown:
      default:
        return ApiException('連線發生異常，請確認網路後再試一次。', originalError: e);
    }
  }
}
