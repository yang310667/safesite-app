import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;
import '../../data/models/contractor_model.dart';
import '../../data/models/worker_attendance_model.dart';
import '../storage/auth_session_controller.dart';
import '../storage/demo_auth_session.dart';
import 'api_client.dart';

/// Real Cloudflare Worker + D1 API Service for Day 3 Contractors, Workers,
/// Qualifications & Attendance (`/api/contractors*`, `/api/workers*`, `/api/attendance*`).
///
/// SECURITY:
/// - Public GET endpoints return Demo data only (zero PII / National IDs / personal phones).
/// - Protected POST check-in/check-out endpoints require a runtime Bearer token from
///   [DemoAuthSessionService] + unique `X-Idempotency-Key`.
class ContractorWorkerApiService {
  final ApiClient _apiClient;
  final DemoAuthSessionService _authSession;

  ContractorWorkerApiService(this._apiClient, this._authSession);

  String get _activeRegionId {
    if (Get.isRegistered<AuthSessionController>()) {
      final auth = Get.find<AuthSessionController>();
      if (auth.isLoggedIn) return auth.activeRegionId;
    }
    return 'NORTH';
  }

  String get _activeBearerToken {
    if (Get.isRegistered<AuthSessionController>()) {
      final auth = Get.find<AuthSessionController>();
      if (auth.isLoggedIn && auth.token.isNotEmpty) {
        return auth.token;
      }
    }
    return _authSession.token;
  }

  Map<String, String> _readHeaders() {
    final token = _activeBearerToken;
    return {
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      'X-SafeSite-Client': 'safesite-mobile-flutter',
    };
  }

  Map<String, String> _writeHeaders({required String idempotencyKey}) {
    final token = _authSession.token.isNotEmpty
        ? _authSession.token
        : _activeBearerToken;
    return {
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      'X-SafeSite-User': _authSession.userId,
      'X-SafeSite-Client': 'safesite-mobile-flutter',
      'X-Idempotency-Key': idempotencyKey,
    };
  }

  Future<PaginatedContractorsResponse> listContractors({
    int page = 1,
    int pageSize = 20,
    String? zoneId,
    String? q,
  }) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        '/api/contractors',
        queryParameters: {
          'page': page,
          'pageSize': pageSize,
          'regionId': _activeRegionId,
          if (zoneId != null && zoneId.trim().isNotEmpty)
            'zoneId': zoneId.trim(),
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        },
        options: Options(headers: _readHeaders()),
      );
      final data = _validateOk(response);
      final rawZones = data['zones'] as List? ?? const [];
      final rawContractors = data['contractors'] as List? ?? const [];
      return PaginatedContractorsResponse(
        total: (data['total'] as num?)?.toInt() ?? rawContractors.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
        dateTaipei: data['dateTaipei']?.toString() ?? '',
        zones: rawZones.isEmpty
            ? SiteZoneOption.defaults
            : rawZones
                  .whereType<Map>()
                  .map(
                    (e) =>
                        SiteZoneOption.fromJson(Map<String, dynamic>.from(e)),
                  )
                  .toList(),
        contractors: rawContractors
            .whereType<Map>()
            .map((e) => ContractorModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<ContractorDetailModel> getContractorDetail(String id) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        '/api/contractors/${Uri.encodeComponent(id)}',
        queryParameters: {'regionId': _activeRegionId},
        options: Options(headers: _readHeaders()),
      );
      final data = _validateOk(response);
      final raw = data['contractor'];
      if (raw is! Map) {
        throw const ApiException('承攬商詳細資料格式異常，請稍後再試。');
      }
      return ContractorDetailModel.fromJson(Map<String, dynamic>.from(raw));
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<PaginatedWorkersResponse> listContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        '/api/contractors/${Uri.encodeComponent(contractorId)}/workers',
        queryParameters: {
          'page': page,
          'pageSize': pageSize,
          'regionId': _activeRegionId,
        },
        options: Options(headers: _readHeaders()),
      );
      final data = _validateOk(response);
      final rawWorkers = data['workers'] as List? ?? const [];
      return PaginatedWorkersResponse(
        total: (data['total'] as num?)?.toInt() ?? rawWorkers.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
        dateTaipei: data['dateTaipei']?.toString() ?? '',
        zones: SiteZoneOption.defaults,
        workers: rawWorkers
            .whereType<Map>()
            .map(
              (e) =>
                  WorkerAttendanceModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList(),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<PaginatedWorkersResponse> listWorkers({
    int page = 1,
    int pageSize = 25,
    String? contractorId,
    String? zoneId,
    String? q,
    String? attendanceStatus,
    String? qualificationStatus,
  }) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        '/api/workers',
        queryParameters: {
          'page': page,
          'pageSize': pageSize,
          'regionId': _activeRegionId,
          if (contractorId != null && contractorId.trim().isNotEmpty)
            'contractorId': contractorId.trim(),
          if (zoneId != null && zoneId.trim().isNotEmpty)
            'zoneId': zoneId.trim(),
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (attendanceStatus != null && attendanceStatus.trim().isNotEmpty)
            'attendanceStatus': attendanceStatus.trim(),
          if (qualificationStatus != null &&
              qualificationStatus.trim().isNotEmpty)
            'qualificationStatus': qualificationStatus.trim(),
        },
        options: Options(headers: _readHeaders()),
      );
      final data = _validateOk(response);
      final rawZones = data['zones'] as List? ?? const [];
      final rawWorkers = data['workers'] as List? ?? const [];
      return PaginatedWorkersResponse(
        total: (data['total'] as num?)?.toInt() ?? rawWorkers.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
        dateTaipei: data['dateTaipei']?.toString() ?? '',
        zones: rawZones.isEmpty
            ? SiteZoneOption.defaults
            : rawZones
                  .whereType<Map>()
                  .map(
                    (e) =>
                        SiteZoneOption.fromJson(Map<String, dynamic>.from(e)),
                  )
                  .toList(),
        workers: rawWorkers
            .whereType<Map>()
            .map(
              (e) =>
                  WorkerAttendanceModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList(),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<WorkerDetailModel> getWorkerDetail(String workerId) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        '/api/workers/${Uri.encodeComponent(workerId)}',
        queryParameters: {'regionId': _activeRegionId},
        options: Options(headers: _readHeaders()),
      );
      final data = _validateOk(response);
      return WorkerDetailModel.fromJson(data);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  /// Day 4: Resolves a scanned SafeSite QR payload or manual worker code via backend D1.
  Future<QrResolveResponseModel> resolveQr({
    String? qrPayload,
    String? manualCode,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/workers/resolve-qr',
        queryParameters: {'regionId': _activeRegionId},
        data: {
          if (qrPayload != null && qrPayload.trim().isNotEmpty)
            'qrPayload': qrPayload.trim(),
          if (manualCode != null && manualCode.trim().isNotEmpty)
            'manualCode': manualCode.trim(),
        },
        options: Options(headers: _readHeaders()),
      );
      final data = _validateOk(response);
      return QrResolveResponseModel.fromJson(data);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  getAttendanceSummary() async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        '/api/attendance/summary',
        queryParameters: {'regionId': _activeRegionId},
        options: Options(headers: _readHeaders()),
      );
      final data = _validateOk(response);
      final sumRaw = data['summary'];
      if (sumRaw is! Map) {
        throw const ApiException('進場總覽資料格式異常，請稍後重試。');
      }
      final rawZones = data['zones'] as List? ?? const [];
      return (
        summary: AttendanceSummaryModel.fromJson(
          Map<String, dynamic>.from(sumRaw),
        ),
        zones: rawZones.isEmpty
            ? SiteZoneOption.defaults
            : rawZones
                  .whereType<Map>()
                  .map(
                    (e) =>
                        SiteZoneOption.fromJson(Map<String, dynamic>.from(e)),
                  )
                  .toList(),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AttendanceMutationResult> checkIn({
    required String workerId,
    required String zoneId,
    required String idempotencyKey,
    String note = '',
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/attendance/check-in',
        queryParameters: {'regionId': _activeRegionId},
        data: {
          'workerId': workerId,
          'zoneId': zoneId,
          if (note.trim().isNotEmpty) 'note': note.trim(),
          'idempotencyKey': idempotencyKey,
        },
        options: Options(
          headers: _writeHeaders(idempotencyKey: idempotencyKey),
        ),
      );
      final data = _validateOk(response);
      return AttendanceMutationResult(
        deduplicated: data['deduplicated'] == true,
        record: AttendanceHistoryItem.fromJson(
          Map<String, dynamic>.from(data['record'] as Map),
        ),
        summary: AttendanceSummaryModel.fromJson(
          Map<String, dynamic>.from(data['summary'] as Map),
        ),
        notice:
            data['notice']?.toString() ?? '已完成示範進場登記（後端 Asia/Taipei 伺服器時間）。',
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<AttendanceMutationResult> checkOut({
    required String workerId,
    String? attendanceId,
    required String idempotencyKey,
    String note = '',
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/api/attendance/check-out',
        queryParameters: {'regionId': _activeRegionId},
        data: {
          'workerId': workerId,
          if (attendanceId != null && attendanceId.isNotEmpty)
            'attendanceId': attendanceId,
          if (note.trim().isNotEmpty) 'note': note.trim(),
          'idempotencyKey': idempotencyKey,
        },
        options: Options(
          headers: _writeHeaders(idempotencyKey: idempotencyKey),
        ),
      );
      final data = _validateOk(response);
      return AttendanceMutationResult(
        deduplicated: data['deduplicated'] == true,
        record: AttendanceHistoryItem.fromJson(
          Map<String, dynamic>.from(data['record'] as Map),
        ),
        summary: AttendanceSummaryModel.fromJson(
          Map<String, dynamic>.from(data['summary'] as Map),
        ),
        notice: '已完成示範離場登記（後端 Asia/Taipei 伺服器時間）。',
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Map<String, dynamic> _validateOk(Response<dynamic> response) {
    final status = response.statusCode ?? 500;
    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (status >= 200 && status < 300 && body['ok'] != false) {
      return body;
    }
    final err = body['error']?.toString() ?? '伺服器回應異常 (HTTP $status)';
    throw ApiException(err, statusCode: status);
  }

  ApiException _mapError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map && data['error'] != null) {
      return ApiException(data['error'].toString(), statusCode: status);
    }
    if (e.type == DioExceptionType.connectionError) {
      return const ApiException('無法連線至 SafeSite 雲端伺服器，請確認網路連線後重試。');
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const ApiException('伺服器連線逾時，請稍後重試。');
    }
    return ApiException(
      '請求失敗（HTTP ${status ?? '未知'}），請稍後重試。',
      statusCode: status,
    );
  }
}
