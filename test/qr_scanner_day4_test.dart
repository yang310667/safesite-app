import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:safesite_app/app/theme/app_theme.dart';
import 'package:safesite_app/core/network/api_client.dart';
import 'package:safesite_app/core/storage/demo_auth_session.dart';
import 'package:safesite_app/core/utils/qr_code_parser.dart';
import 'package:safesite_app/data/models/contractor_model.dart';
import 'package:safesite_app/data/models/worker_attendance_model.dart';
import 'package:safesite_app/data/repositories/attendance_repository.dart';
import 'package:safesite_app/data/repositories/contractor_repository.dart';
import 'package:safesite_app/modules/attendance/attendance_controller.dart';
import 'package:safesite_app/modules/attendance/qr_scanner_view.dart';
import 'package:safesite_app/modules/attendance/worker_qr_check_view.dart';

class _EmptyContractorRepo implements ContractorRepository {
  @override
  Future<ContractorDetailModel> fetchContractorDetail(String id) async =>
      throw UnimplementedError();

  @override
  Future<PaginatedContractorsResponse> fetchContractors({
    int page = 1,
    int pageSize = 20,
    String? zoneId,
    String? q,
  }) async => const PaginatedContractorsResponse(
    total: 0,
    page: 1,
    pageSize: 20,
    totalPages: 1,
    dateTaipei: '2026-12-29',
    zones: SiteZoneOption.defaults,
    contractors: [],
  );

  @override
  Future<PaginatedWorkersResponse> fetchContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  }) async => throw UnimplementedError();
}

class _QrMockAttendanceRepo implements AttendanceRepository {
  bool simulateOffline = false;
  bool workerOnSite = false;
  int checkInCalls = 0;
  int checkOutCalls = 0;

  WorkerAttendanceModel _makeWorker({
    required String id,
    required String code,
    required String name,
    required WorkerQualificationStatus qualStatus,
    required QualificationBadgeColor badgeColor,
    required bool canCheckIn,
    required bool onSite,
    required List<String> reasons,
  }) {
    return WorkerAttendanceModel(
      id: id,
      workerCode: code,
      qrOpaqueId: 'OPQ0755BA11A',
      qrPayload: 'SAFESITE:v1:DEMO:OPQ0755BA11A',
      name: name,
      contractorId: 'CTR-DEMO-01',
      contractorName: '泰安鋼構工程股份有限公司',
      trade: '鋼構吊裝工',
      assignedZoneId: 'ZONE-A',
      assignedZoneName: 'A區 鋼構主體',
      zoneAuthorized: canCheckIn,
      zoneAuthorizationLabel: canCheckIn ? '已授權進入 A區 鋼構主體（示範）' : '尚未具備正常進場授權',
      isEntryBanned: qualStatus == WorkerQualificationStatus.entryBanned,
      banReason: '',
      attendanceStatus: onSite
          ? WorkerPresenceStatus.onSite
          : WorkerPresenceStatus.notCheckedIn,
      isCrossMidnightOnSite: false,
      activeAttendanceId: onSite ? 'ATT-1' : null,
      activeZoneId: onSite ? 'ZONE-A' : null,
      activeZoneName: onSite ? 'A區 鋼構主體' : null,
      latestCheckInAt: onSite ? '2026-12-29T10:00:00+08:00' : null,
      qualification: WorkerQualificationEvaluation(
        status: qualStatus,
        label: qualStatus.label,
        badgeColor: badgeColor,
        canDemoCheckIn: canCheckIn,
        needsAttention: !canCheckIn,
        reasons: reasons,
        ruleVersion: 'DEMO-INTERNAL-v1.0',
        disclaimer: 'Demo 檢核條件不等同正式法定資格，不能據此認定人員可以實際進場施工。',
      ),
      trainingsCount: 1,
      certificatesCount: 1,
    );
  }

  @override
  Future<QrResolveResponseModel> resolveQr({
    String? qrPayload,
    String? manualCode,
  }) async {
    if (simulateOffline) {
      throw const ApiException('無法連線至 SafeSite 雲端伺服器，請確認網路連線後重試。');
    }

    final key = (qrPayload ?? manualCode ?? '').trim();
    if (key.contains('EXPIRED') || key == 'DEMO-W-006') {
      final w = _makeWorker(
        id: 'WRK-DEMO-006',
        code: 'DEMO-W-006',
        name: '林過期',
        qualStatus: WorkerQualificationStatus.certExpired,
        badgeColor: QualificationBadgeColor.red,
        canCheckIn: false,
        onSite: false,
        reasons: ['證照已過期：施工架組配主管（效期 2026-10-01）'],
      );
      return QrResolveResponseModel(
        source: qrPayload != null ? 'QR_SCAN' : 'MANUAL_CODE',
        queriedAtTaipei: '2026-12-29T11:30:00+08:00',
        canNormalCheckIn: false,
        zones: SiteZoneOption.defaults,
        detail: WorkerDetailModel(
          worker: w,
          trainings: const [],
          certificates: const [
            WorkerCertificationItem(
              id: 'C1',
              certType: 'SCAFFOLD',
              certName: '施工架組配主管',
              issuedDate: '2023-10-01',
              expiryDate: '2026-10-01',
              status: 'EXPIRED',
            ),
          ],
          attendanceHistory: const [],
        ),
      );
    }

    final w = _makeWorker(
      id: 'WRK-DEMO-075',
      code: 'DEMO-W-075',
      name: '陳合規',
      qualStatus: WorkerQualificationStatus.meetsDemoCriteria,
      badgeColor: QualificationBadgeColor.green,
      canCheckIn: true,
      onSite: workerOnSite,
      reasons: ['已通過目前示範檢核條件'],
    );
    return QrResolveResponseModel(
      source: qrPayload != null ? 'QR_SCAN' : 'MANUAL_CODE',
      queriedAtTaipei: '2026-12-29T11:30:00+08:00',
      canNormalCheckIn: true,
      zones: SiteZoneOption.defaults,
      detail: WorkerDetailModel(
        worker: w,
        trainings: const [
          WorkerTrainingRecord(
            id: 'T1',
            courseName: '營造業一般安全衛生教育訓練',
            courseType: 'GENERAL_SAFETY',
            hours: 6,
            completedDate: '2026-08-12',
            expiresAt: '2029-08-12',
            status: 'VALID',
          ),
        ],
        certificates: const [
          WorkerCertificationItem(
            id: 'C2',
            certType: 'CRANE',
            certName: '吊掛作業訓練',
            issuedDate: '2025-05-01',
            expiryDate: '2028-05-01',
            status: 'VALID',
          ),
        ],
        attendanceHistory: const [],
      ),
    );
  }

  @override
  Future<AttendanceMutationResult> checkIn({
    required String workerId,
    required String zoneId,
    required String idempotencyKey,
    String note = '',
  }) async {
    checkInCalls += 1;
    workerOnSite = true;
    return AttendanceMutationResult(
      deduplicated: false,
      record: const AttendanceHistoryItem(
        id: 'ATT-NEW-1',
        zoneId: 'ZONE-A',
        zoneName: 'A區 鋼構主體',
        checkInAt: '2026-12-29T11:31:00+08:00',
        checkInDateTaipei: '2026-12-29',
        checkOutAt: null,
        status: 'ON_SITE',
        isCrossMidnight: false,
        operatedBy: 'demo-inspector',
        note: '',
      ),
      summary: const AttendanceSummaryModel(
        dateTaipei: '2026-12-29',
        serverTimeTaipei: '2026-12-29T11:31:00+08:00',
        timezone: 'Asia/Taipei',
        totalWorkers: 100,
        todayCheckedInCount: 39,
        currentlyOnSiteCount: 29,
        crossMidnightOnSiteCount: 4,
        qualificationPendingCount: 29,
        ruleVersion: 'DEMO-INTERNAL-v1.0',
      ),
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
    checkOutCalls += 1;
    workerOnSite = false;
    return AttendanceMutationResult(
      deduplicated: false,
      record: const AttendanceHistoryItem(
        id: 'ATT-NEW-1',
        zoneId: 'ZONE-A',
        zoneName: 'A區 鋼構主體',
        checkInAt: '2026-12-29T11:31:00+08:00',
        checkInDateTaipei: '2026-12-29',
        checkOutAt: '2026-12-29T11:45:00+08:00',
        status: 'CHECKED_OUT',
        isCrossMidnight: false,
        operatedBy: 'demo-inspector',
        note: '',
      ),
      summary: const AttendanceSummaryModel(
        dateTaipei: '2026-12-29',
        serverTimeTaipei: '2026-12-29T11:45:00+08:00',
        timezone: 'Asia/Taipei',
        totalWorkers: 100,
        todayCheckedInCount: 39,
        currentlyOnSiteCount: 28,
        crossMidnightOnSiteCount: 4,
        qualificationPendingCount: 29,
        ruleVersion: 'DEMO-INTERNAL-v1.0',
      ),
      notice: 'ok',
    );
  }

  @override
  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  fetchSummary() async => (
    summary: const AttendanceSummaryModel(
      dateTaipei: '2026-12-29',
      serverTimeTaipei: '2026-12-29T11:30:00+08:00',
      timezone: 'Asia/Taipei',
      totalWorkers: 100,
      todayCheckedInCount: 38,
      currentlyOnSiteCount: 28,
      crossMidnightOnSiteCount: 4,
      qualificationPendingCount: 29,
      ruleVersion: 'DEMO-INTERNAL-v1.0',
    ),
    zones: SiteZoneOption.defaults,
  );

  @override
  Future<WorkerDetailModel> fetchWorkerDetail(String workerId) async =>
      throw UnimplementedError();

  @override
  Future<PaginatedWorkersResponse> fetchWorkers({
    int page = 1,
    int pageSize = 25,
    String? contractorId,
    String? zoneId,
    String? q,
    String? attendanceStatus,
    String? qualificationStatus,
  }) async => const PaginatedWorkersResponse(
    total: 0,
    page: 1,
    pageSize: 25,
    totalPages: 1,
    dateTaipei: '2026-12-29',
    zones: SiteZoneOption.defaults,
    workers: [],
  );
}

void main() {
  tearDown(() {
    Get.reset();
  });

  group('Day 4 SafeSiteQrParser security & format tests', () {
    test('Accepts valid SAFESITE:v1:DEMO:<opaque_id> payload', () {
      final res = SafeSiteQrParser.parseScannedQr(
        'SAFESITE:v1:DEMO:OPQ0755BA11A',
      );
      expect(res.isValid, true);
      expect(res.version, 'v1');
      expect(res.environment, 'DEMO');
      expect(res.opaqueWorkerId, 'OPQ0755BA11A');
    });

    test('Strictly blocks external URLs and phishing links', () {
      for (final url in [
        'https://evil.example.com/login',
        'http://phish.test/qr',
        'www.unknown-site.tw',
        'javascript:alert(1)',
      ]) {
        final res = SafeSiteQrParser.parseScannedQr(url);
        expect(res.isValid, false);
        expect(res.errorCode, QrParseErrorCode.externalUrlBlocked);
      }
    });

    test('Rejects arbitrary or wrong-version QR strings', () {
      final res = SafeSiteQrParser.parseScannedQr('SAFESITE:v2:PROD:12345');
      expect(res.isValid, false);
      expect(res.errorCode, QrParseErrorCode.invalidFormat);
    });
  });

  group('Day 4 QR Scanner & Qualification Check widget flows', () {
    testWidgets(
      'Scanner blocks invalid/URL QR without navigating and supports valid QR scan -> manual check-in -> check-out',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final auth = Get.put<DemoAuthSessionService>(DemoAuthSessionService());
        auth.setAuthorization(token: 'runtime-token', userId: 'inspector');
        final repo = _QrMockAttendanceRepo();
        Get.put<AttendanceController>(
          AttendanceController(repo, _EmptyContractorRepo(), auth),
        );

        late void Function(String) triggerScan;
        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.light,
            home: QrScannerView(
              scannerBuilder: (ctx, onScan) {
                triggerScan = onScan;
                return const SizedBox.expand();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Scan an external URL -> blocked in-place, never opens link
        triggerScan('https://malicious.example.com/steal');
        await tester.pumpAndSettle();
        expect(find.text('無法識別此 QR Code'), findsOneWidget);
        expect(find.textContaining('不會自動開啟陌生連結'), findsOneWidget);

        // Tap 重新掃描 to resume camera
        await tester.tap(find.text('重新掃描').first);
        await tester.pumpAndSettle();

        // 2. Scan a valid qualified QR -> navigates to qualification check page (NO auto check-in!)
        triggerScan('SAFESITE:v1:DEMO:OPQ0755BA11A');
        await tester.pumpAndSettle();
        expect(find.text('人員資格查核結果'), findsOneWidget);
        expect(find.text('綠燈｜符合示範檢核條件'), findsOneWidget);
        expect(repo.checkInCalls, 0); // Scanning NEVER auto-checks-in!

        // 3. Manual confirmation Check-In
        await tester.tap(find.text('人工確認辦理進場'));
        await tester.pumpAndSettle();
        expect(find.text('人工確認辦理示範進場'), findsOneWidget);
        await tester.tap(find.text('確認進場'));
        await tester.pumpAndSettle();
        expect(repo.checkInCalls, 1);

        // Now worker is ON_SITE -> check-in button replaced by Check-Out button (duplicate check-in prevented)
        expect(find.text('人工確認辦理離場'), findsOneWidget);
        await tester.tap(find.text('人工確認辦理離場'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('確認離場'));
        await tester.pumpAndSettle();
        expect(repo.checkOutCalls, 1);

        // Drain queued GetX snackbar timers (scan + check-in + check-out)
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Expired certificate shows RED banner and locks normal check-in',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final auth = Get.put<DemoAuthSessionService>(DemoAuthSessionService());
        final repo = _QrMockAttendanceRepo();
        Get.put<AttendanceController>(
          AttendanceController(repo, _EmptyContractorRepo(), auth),
        );

        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.light,
            home: const WorkerQrCheckView(manualCode: 'DEMO-W-006'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('紅燈｜不符合檢核條件'), findsOneWidget);
        expect(find.text('資格不足或未通過檢核，不得辦理正常進場'), findsOneWidget);
        expect(find.text('人工確認辦理進場'), findsNothing);
      },
    );

    testWidgets(
      'Offline/API error shows GRAY state and prevents self-approval',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final auth = Get.put<DemoAuthSessionService>(DemoAuthSessionService());
        final repo = _QrMockAttendanceRepo()..simulateOffline = true;
        Get.put<AttendanceController>(
          AttendanceController(repo, _EmptyContractorRepo(), auth),
        );

        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.light,
            home: const WorkerQrCheckView(
              qrPayload: 'SAFESITE:v1:DEMO:OPQ0755BA11A',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('灰色警示：資料不足或無法連線'), findsOneWidget);
        expect(find.textContaining('不得自行核准人員進場'), findsOneWidget);
        expect(find.text('人工確認辦理進場'), findsNothing);
      },
    );
  });
}
