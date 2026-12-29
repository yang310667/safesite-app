import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:safesite_app/core/network/api_client.dart';
import 'package:safesite_app/core/storage/demo_auth_session.dart';
import 'package:safesite_app/data/models/contractor_model.dart';
import 'package:safesite_app/data/models/worker_attendance_model.dart';
import 'package:safesite_app/data/repositories/attendance_repository.dart';
import 'package:safesite_app/data/repositories/contractor_repository.dart';
import 'package:safesite_app/modules/attendance/attendance_controller.dart';
import 'package:safesite_app/modules/contractors/contractors_controller.dart';

class _FakeContractorRepo implements ContractorRepository {
  int fetchCalls = 0;

  @override
  Future<PaginatedContractorsResponse> fetchContractors({
    int page = 1,
    int pageSize = 20,
    String? zoneId,
    String? q,
  }) async {
    fetchCalls += 1;
    final all = [
      const ContractorModel(
        id: 'CTR-DEMO-01',
        code: 'CTR-01',
        companyName: '泰安鋼構工程股份有限公司',
        engineeringCategory: '鋼構工程',
        scopeOfWork: '鋼構吊裝',
        primaryZoneId: 'ZONE-A',
        primaryZoneName: 'A區 鋼構主體',
        contactPerson: '林建宏',
        contactOfficeExt: '#101',
        safetyOfficerName: '陳志豪',
        contractPeriod: '2026-2027',
        safetyStatus: ContractorSafetyStatus.caution,
        pendingDefectCount: 2,
        closedDefectCount: 11,
        totalWorkersCount: 20,
        todayAttendanceCount: 8,
        currentlyOnSiteCount: 6,
      ),
      const ContractorModel(
        id: 'CTR-DEMO-03',
        code: 'CTR-03',
        companyName: '永築模板工程有限公司',
        engineeringCategory: '模板支撐',
        scopeOfWork: '地下室模板',
        primaryZoneId: 'ZONE-B',
        primaryZoneName: 'B區 地下室開挖',
        contactPerson: '黃文傑',
        contactOfficeExt: '#303',
        safetyOfficerName: '許家偉',
        contractPeriod: '2026-2027',
        safetyStatus: ContractorSafetyStatus.alert,
        pendingDefectCount: 3,
        closedDefectCount: 8,
        totalWorkersCount: 18,
        todayAttendanceCount: 5,
        currentlyOnSiteCount: 4,
      ),
    ];

    final filtered = all.where((c) {
      if (zoneId != null && zoneId.isNotEmpty && c.primaryZoneId != zoneId) {
        return false;
      }
      if (q != null &&
          q.isNotEmpty &&
          !c.companyName.contains(q) &&
          !c.engineeringCategory.contains(q)) {
        return false;
      }
      return true;
    }).toList();

    return PaginatedContractorsResponse(
      total: filtered.length,
      page: page,
      pageSize: pageSize,
      totalPages: 1,
      dateTaipei: '2026-12-29',
      zones: SiteZoneOption.defaults,
      contractors: filtered,
    );
  }

  @override
  Future<ContractorDetailModel> fetchContractorDetail(String id) async {
    throw UnimplementedError();
  }

  @override
  Future<PaginatedWorkersResponse> fetchContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    throw UnimplementedError();
  }
}

class _FakeAttendanceRepo implements AttendanceRepository {
  final DemoAuthSessionService authSession;
  bool workerOnSite = false;
  final Set<String> seenInKeys = {};
  final Set<String> seenOutKeys = {};
  int todayCount = 38;
  int onSiteCount = 28;

  _FakeAttendanceRepo(this.authSession);

  WorkerAttendanceModel _buildWorker() => WorkerAttendanceModel(
    id: 'WRK-DEMO-075',
    workerCode: 'DEMO-W-075',
    name: '陳俊宇',
    contractorId: 'CTR-DEMO-01',
    contractorName: '泰安鋼構工程股份有限公司',
    trade: '鋼構焊接工',
    assignedZoneId: 'ZONE-A',
    assignedZoneName: 'A區 鋼構主體',
    isEntryBanned: false,
    banReason: '',
    attendanceStatus: workerOnSite
        ? WorkerPresenceStatus.onSite
        : WorkerPresenceStatus.notCheckedIn,
    isCrossMidnightOnSite: false,
    activeAttendanceId: workerOnSite ? 'ATT-LIVE-1' : null,
    activeZoneId: workerOnSite ? 'ZONE-A' : null,
    activeZoneName: workerOnSite ? 'A區 鋼構主體' : null,
    latestCheckInAt: workerOnSite ? '2026-12-29T10:15:00+08:00' : null,
    latestCheckOutAt: null,
    qualification: const WorkerQualificationEvaluation(
      status: WorkerQualificationStatus.meetsDemoCriteria,
      label: '符合示範檢核條件',
      badgeColor: QualificationBadgeColor.green,
      canDemoCheckIn: true,
      needsAttention: false,
      reasons: ['一般安全衛生訓練有效'],
      ruleVersion: 'DEMO-INTERNAL-v1.0',
      disclaimer: '示範內部條件，非國家標準。',
    ),
    trainingsCount: 2,
    certificatesCount: 1,
  );

  AttendanceSummaryModel _buildSummary() => AttendanceSummaryModel(
    dateTaipei: '2026-12-29',
    serverTimeTaipei: '2026-12-29T10:15:00+08:00',
    timezone: 'Asia/Taipei',
    totalWorkers: 100,
    todayCheckedInCount: todayCount,
    currentlyOnSiteCount: onSiteCount,
    crossMidnightOnSiteCount: 4,
    qualificationPendingCount: 29,
    ruleVersion: 'DEMO-INTERNAL-v1.0',
  );

  @override
  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  fetchSummary() async =>
      (summary: _buildSummary(), zones: SiteZoneOption.defaults);

  @override
  Future<PaginatedWorkersResponse> fetchWorkers({
    int page = 1,
    int pageSize = 25,
    String? contractorId,
    String? zoneId,
    String? q,
    String? attendanceStatus,
    String? qualificationStatus,
  }) async {
    return PaginatedWorkersResponse(
      total: 1,
      page: 1,
      pageSize: pageSize,
      totalPages: 1,
      dateTaipei: '2026-12-29',
      zones: SiteZoneOption.defaults,
      workers: [_buildWorker()],
    );
  }

  @override
  Future<WorkerDetailModel> fetchWorkerDetail(String workerId) async {
    return WorkerDetailModel(
      worker: _buildWorker(),
      trainings: const [],
      certificates: const [],
      attendanceHistory: const [],
    );
  }

  @override
  Future<QrResolveResponseModel> resolveQr({
    String? qrPayload,
    String? manualCode,
  }) async {
    return QrResolveResponseModel(
      source: qrPayload != null ? 'QR_SCAN' : 'MANUAL_CODE',
      queriedAtTaipei: '2026-12-29T11:20:00+08:00',
      canNormalCheckIn: true,
      zones: SiteZoneOption.defaults,
      detail: await fetchWorkerDetail('WRK-DEMO-075'),
    );
  }

  @override
  Future<AttendanceMutationResult> checkIn({
    required String workerId,
    required String zoneId,
    required String idempotencyKey,
    String note = '',
  }) async {
    if (!authSession.hasAuthorization) {
      throw const ApiException('未授權：請先輸入測試授權憑證。', statusCode: 401);
    }
    if (workerId == 'WRK-DEMO-001') {
      throw const ApiException('該人員目前處於停止進場狀態，已禁止進場。', statusCode: 403);
    }
    if (seenInKeys.contains(idempotencyKey)) {
      return AttendanceMutationResult(
        deduplicated: true,
        record: const AttendanceHistoryItem(
          id: 'ATT-LIVE-1',
          zoneId: 'ZONE-A',
          zoneName: 'A區 鋼構主體',
          checkInAt: '2026-12-29T10:15:00+08:00',
          checkInDateTaipei: '2026-12-29',
          checkOutAt: null,
          status: 'ON_SITE',
          isCrossMidnight: false,
          operatedBy: 'demo-inspector',
          note: '',
        ),
        summary: _buildSummary(),
        notice: 'dedup',
      );
    }
    if (workerOnSite) {
      throw const ApiException('人員已在場內，不可重複進場。', statusCode: 409);
    }
    seenInKeys.add(idempotencyKey);
    workerOnSite = true;
    todayCount += 1;
    onSiteCount += 1;
    return AttendanceMutationResult(
      deduplicated: false,
      record: const AttendanceHistoryItem(
        id: 'ATT-LIVE-1',
        zoneId: 'ZONE-A',
        zoneName: 'A區 鋼構主體',
        checkInAt: '2026-12-29T10:15:00+08:00',
        checkInDateTaipei: '2026-12-29',
        checkOutAt: null,
        status: 'ON_SITE',
        isCrossMidnight: false,
        operatedBy: 'demo-inspector',
        note: '',
      ),
      summary: _buildSummary(),
      notice: 'ok',
    );
  }

  @override
  Future<AttendanceMutationResult> checkOut({
    required String workerId,
    String? attendanceId,
    required String idempotencyKey,
    String note = '',
  }) async {
    if (!authSession.hasAuthorization) {
      throw const ApiException('未授權：請先輸入測試授權憑證。', statusCode: 401);
    }
    if (!workerOnSite && !seenOutKeys.contains(idempotencyKey)) {
      throw const ApiException('目前無有效在場紀錄，不可重複離場。', statusCode: 409);
    }
    final dedup = seenOutKeys.contains(idempotencyKey);
    if (!dedup) {
      seenOutKeys.add(idempotencyKey);
      workerOnSite = false;
      onSiteCount -= 1;
    }
    return AttendanceMutationResult(
      deduplicated: dedup,
      record: const AttendanceHistoryItem(
        id: 'ATT-LIVE-1',
        zoneId: 'ZONE-A',
        zoneName: 'A區 鋼構主體',
        checkInAt: '2026-12-29T10:15:00+08:00',
        checkInDateTaipei: '2026-12-29',
        checkOutAt: '2026-12-29T10:45:00+08:00',
        status: 'CHECKED_OUT',
        isCrossMidnight: false,
        operatedBy: 'demo-inspector',
        note: '',
      ),
      summary: _buildSummary(),
      notice: 'ok',
    );
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  group('Day 3 Qualification & Asia/Taipei formatting', () {
    test('Maps all 5 backend qualification states accurately', () {
      expect(
        WorkerQualificationStatus.fromApi('MEETS_DEMO_CRITERIA').label,
        '符合示範檢核條件',
      );
      expect(
        WorkerQualificationStatus.fromApi('PENDING_CONFIRMATION').label,
        '資格待確認',
      );
      expect(
        WorkerQualificationStatus.fromApi('INSUFFICIENT_DATA').label,
        '資料不足',
      );
      expect(WorkerQualificationStatus.fromApi('CERT_EXPIRED').label, '證照已過期');
      expect(WorkerQualificationStatus.fromApi('ENTRY_BANNED').label, '停止進場');
    });

    test('Formats Asia/Taipei ISO strings cleanly without timezone drift', () {
      expect(
        formatTaipeiDateTime('2026-12-28T22:15:00+08:00'),
        '2026-12-28 22:15',
      );
      expect(formatTaipeiShort('2026-12-28T22:15:00+08:00'), '12/28 22:15');
      expect(formatTaipeiDateTime(null), '—');
    });
  });

  group('Day 3 Controllers & Protected Check-In/Out flow', () {
    test(
      'ContractorsController filters by zone and refreshes cleanly',
      () async {
        final repo = _FakeContractorRepo();
        final ctrl = ContractorsController(repo);
        await ctrl.loadContractors(reset: true);
        expect(ctrl.contractors.length, 2);

        ctrl.selectZone('ZONE-B');
        await Future<void>.delayed(Duration.zero);
        expect(ctrl.contractors.length, 1);
        expect(ctrl.contractors.first.id, 'CTR-DEMO-03');
      },
    );

    test(
      'AttendanceController enforces auth, prevents double check-in/out, and updates summary',
      () async {
        final session = DemoAuthSessionService();
        final cRepo = _FakeContractorRepo();
        final aRepo = _FakeAttendanceRepo(session);
        Get.put<ContractorsController>(ContractorsController(cRepo));
        final ctrl = AttendanceController(aRepo, cRepo, session);

        await ctrl.refreshAll();
        expect(ctrl.summary.value?.todayCheckedInCount, 38);
        expect(ctrl.summary.value?.currentlyOnSiteCount, 28);
        expect(ctrl.summary.value?.crossMidnightOnSiteCount, 4);

        // Unauthorized check-in rejected
        await expectLater(
          () => ctrl.performCheckIn(workerId: 'WRK-DEMO-075', zoneId: 'ZONE-A'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
          ),
        );

        // Set runtime auth token
        session.setAuthorization(token: 'runtime-test-token', userId: 'tester');

        // Banned worker rejected
        await expectLater(
          () => ctrl.performCheckIn(workerId: 'WRK-DEMO-001', zoneId: 'ZONE-A'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
          ),
        );

        // Valid check-in updates live summary
        final inRes = await ctrl.performCheckIn(
          workerId: 'WRK-DEMO-075',
          zoneId: 'ZONE-A',
        );
        expect(inRes.deduplicated, false);
        expect(ctrl.summary.value?.currentlyOnSiteCount, 29);

        // Duplicate check-in rejected with 409
        await expectLater(
          () => ctrl.performCheckIn(workerId: 'WRK-DEMO-075', zoneId: 'ZONE-A'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
          ),
        );

        // Valid check-out updates live summary
        final outRes = await ctrl.performCheckOut(workerId: 'WRK-DEMO-075');
        expect(outRes.record.status, 'CHECKED_OUT');
        expect(ctrl.summary.value?.currentlyOnSiteCount, 28);

        // Duplicate check-out rejected with 409
        await expectLater(
          () => ctrl.performCheckOut(workerId: 'WRK-DEMO-075'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
          ),
        );
      },
    );
  });
}
