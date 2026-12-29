import '../../core/network/contractor_worker_api_service.dart';
import '../models/contractor_model.dart';
import '../models/worker_attendance_model.dart';

/// Repository contract for Workers, Qualifications & Attendance backed by Cloudflare Worker + D1.
abstract class AttendanceRepository {
  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  fetchSummary();

  Future<PaginatedWorkersResponse> fetchWorkers({
    int page = 1,
    int pageSize = 25,
    String? contractorId,
    String? zoneId,
    String? q,
    String? attendanceStatus,
    String? qualificationStatus,
  });

  Future<WorkerDetailModel> fetchWorkerDetail(String workerId);

  Future<QrResolveResponseModel> resolveQr({
    String? qrPayload,
    String? manualCode,
  });

  Future<AttendanceMutationResult> checkIn({
    required String workerId,
    required String zoneId,
    required String idempotencyKey,
    String note = '',
  });

  Future<AttendanceMutationResult> checkOut({
    required String workerId,
    String? attendanceId,
    required String idempotencyKey,
    String note = '',
  });
}

class WorkerAttendanceRepository implements AttendanceRepository {
  final ContractorWorkerApiService _apiService;

  WorkerAttendanceRepository(this._apiService);

  @override
  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  fetchSummary() {
    return _apiService.getAttendanceSummary();
  }

  @override
  Future<PaginatedWorkersResponse> fetchWorkers({
    int page = 1,
    int pageSize = 25,
    String? contractorId,
    String? zoneId,
    String? q,
    String? attendanceStatus,
    String? qualificationStatus,
  }) {
    return _apiService.listWorkers(
      page: page,
      pageSize: pageSize,
      contractorId: contractorId,
      zoneId: zoneId,
      q: q,
      attendanceStatus: attendanceStatus,
      qualificationStatus: qualificationStatus,
    );
  }

  @override
  Future<WorkerDetailModel> fetchWorkerDetail(String workerId) {
    return _apiService.getWorkerDetail(workerId);
  }

  @override
  Future<QrResolveResponseModel> resolveQr({
    String? qrPayload,
    String? manualCode,
  }) {
    return _apiService.resolveQr(qrPayload: qrPayload, manualCode: manualCode);
  }

  @override
  Future<AttendanceMutationResult> checkIn({
    required String workerId,
    required String zoneId,
    required String idempotencyKey,
    String note = '',
  }) {
    return _apiService.checkIn(
      workerId: workerId,
      zoneId: zoneId,
      idempotencyKey: idempotencyKey,
      note: note,
    );
  }

  @override
  Future<AttendanceMutationResult> checkOut({
    required String workerId,
    String? attendanceId,
    required String idempotencyKey,
    String note = '',
  }) {
    return _apiService.checkOut(
      workerId: workerId,
      attendanceId: attendanceId,
      idempotencyKey: idempotencyKey,
      note: note,
    );
  }
}
