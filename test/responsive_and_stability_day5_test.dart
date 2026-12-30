import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:safesite_app/app/routes/app_routes.dart';
import 'package:safesite_app/app/routes/main_shell_view.dart';
import 'package:safesite_app/core/network/api_client.dart';
import 'package:safesite_app/core/network/auth_api_service.dart';
import 'package:safesite_app/core/network/photo_api_service.dart';
import 'package:safesite_app/core/storage/auth_session_controller.dart';
import 'package:safesite_app/core/storage/demo_auth_session.dart';
import 'package:safesite_app/core/storage/local_storage_service.dart';
import 'package:safesite_app/core/storage/photo_file_storage_service.dart';
import 'package:safesite_app/core/storage/r2_upload_gateway.dart';
import 'package:safesite_app/data/models/auth_models.dart';
import 'package:safesite_app/data/models/contractor_model.dart';
import 'package:safesite_app/data/models/esg_models.dart';
import 'package:safesite_app/data/models/regulation_qa_models.dart';
import 'package:safesite_app/data/models/worker_attendance_model.dart';
import 'package:safesite_app/data/repositories/attendance_repository.dart';
import 'package:safesite_app/data/repositories/contractor_repository.dart';
import 'package:safesite_app/data/repositories/esg_repository.dart';
import 'package:safesite_app/data/repositories/photo_repository.dart';
import 'package:safesite_app/data/repositories/regulation_repository.dart';
import 'package:safesite_app/main.dart';
import 'package:safesite_app/modules/attendance/attendance_controller.dart';
import 'package:safesite_app/modules/contractors/contractors_controller.dart';
import 'package:safesite_app/modules/home/esg_controller.dart';
import 'package:safesite_app/modules/photos/photos_controller.dart';
import 'package:safesite_app/modules/qa/qa_controller.dart';

class _MemStorage implements KeyValueStorage {
  final Map<String, String> _m = {};
  @override
  Future<String?> getString(String key) async => _m[key];
  @override
  Future<void> remove(String key) async => _m.remove(key);
  @override
  Future<void> setString(String key, String value) async => _m[key] = value;
}

class _SlowRegRepo implements RegulationRepository {
  int queryCalls = 0;
  final Completer<void>? gate;
  _SlowRegRepo({this.gate});

  @override
  Future<List<QaHistoryEntry>> addHistory(QaHistoryEntry entry) async => [
    entry,
  ];
  @override
  Future<WorkerHealthStatus> checkHealth() async => const WorkerHealthStatus(
    isHealthy: true,
    service: 'safesite-regulation-worker',
    environment: 'production',
    llmConfigured: true,
    regulationsCount: 7,
    verifiedRequirementsCount: 23,
  );
  @override
  Future<void> clearHistory() async {}
  @override
  Future<List<QaHistoryEntry>> loadHistory() async => const [];
  @override
  Future<RegulationQueryResponse> queryRegulations({
    required String query,
    RegulationQueryMode mode = RegulationQueryMode.current,
    String? asOfDate,
  }) async {
    queryCalls += 1;
    if (gate != null && !gate!.isCompleted) {
      await gate!.future;
    }
    return RegulationQueryResponse.fromJson({
      'status': 'answered',
      'answer': '施工架工作臺寬度必須在40公分以上，踏板間縫隙不得大於3公分。',
      'keyRequirements': [
        {
          'id': 'R1',
          'requirementItem': '施工架工作臺寬度',
          'operatorLabel': '以上（≥）',
          'formattedValue': '40 公分 以上',
          'regulationName': '營造安全衛生設施標準',
          'articleNo': '第 48 條',
        },
      ],
      'citations': [],
      'highlights': [],
      'verificationStatus': 'VERIFIED_WITH_LLM',
      'queryMode': mode.apiValue,
    });
  }
}

class _StubContractorRepo implements ContractorRepository {
  static const _c = ContractorModel(
    id: 'CTR-DEMO-01',
    code: 'CTR-01',
    companyName: '泰安鋼構工程股份有限公司',
    engineeringCategory: '鋼構工程',
    scopeOfWork: '主體鋼構吊裝、屋頂鋼梁組立與高架作業',
    primaryZoneId: 'ZONE-A',
    primaryZoneName: 'A區 鋼構主體',
    contactPerson: '林建宏（模擬工地主任）',
    contactOfficeExt: '分機 #101',
    safetyOfficerName: '陳志豪',
    contractPeriod: '2026/03 - 2027/06',
    safetyStatus: ContractorSafetyStatus.caution,
    pendingDefectCount: 2,
    closedDefectCount: 11,
    totalWorkersCount: 20,
    todayAttendanceCount: 8,
    currentlyOnSiteCount: 6,
  );
  @override
  Future<PaginatedContractorsResponse> fetchContractors({
    int page = 1,
    int pageSize = 20,
    String? zoneId,
    String? q,
  }) async => const PaginatedContractorsResponse(
    total: 1,
    page: 1,
    pageSize: 20,
    totalPages: 1,
    dateTaipei: '2026-12-29',
    zones: SiteZoneOption.defaults,
    contractors: [_c],
  );
  @override
  Future<ContractorDetailModel> fetchContractorDetail(String id) async =>
      throw UnimplementedError();
  @override
  Future<PaginatedWorkersResponse> fetchContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  }) async => throw UnimplementedError();
}

class _StubAttendanceRepo implements AttendanceRepository {
  static final _w = WorkerAttendanceModel(
    id: 'WRK-DEMO-075',
    workerCode: 'DEMO-W-075',
    name: '陳俊宇',
    contractorId: 'CTR-DEMO-01',
    contractorName: '泰安鋼構工程股份有限公司',
    trade: '鋼構吊裝工',
    assignedZoneId: 'ZONE-A',
    assignedZoneName: 'A區 鋼構主體',
    zoneAuthorized: true,
    zoneAuthorizationLabel: '已授權進入 A區 鋼構主體（示範）',
    isEntryBanned: false,
    banReason: '',
    attendanceStatus: WorkerPresenceStatus.onSite,
    isCrossMidnightOnSite: true,
    latestCheckInAt: '2026-12-28T22:15:00+08:00',
    qualification: const WorkerQualificationEvaluation(
      status: WorkerQualificationStatus.meetsDemoCriteria,
      label: '符合示範檢核條件',
      badgeColor: QualificationBadgeColor.green,
      canDemoCheckIn: true,
      needsAttention: false,
      reasons: ['一般安全衛生訓練有效'],
      ruleVersion: 'DEMO-INTERNAL-v1.0',
      disclaimer: '示範條件，非國家標準。',
    ),
    trainingsCount: 2,
    certificatesCount: 1,
  );

  @override
  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  fetchSummary() async => (
    summary: const AttendanceSummaryModel(
      dateTaipei: '2026-12-29',
      serverTimeTaipei: '2026-12-29T14:30:00+08:00',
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
  Future<PaginatedWorkersResponse> fetchWorkers({
    int page = 1,
    int pageSize = 25,
    String? contractorId,
    String? zoneId,
    String? q,
    String? attendanceStatus,
    String? qualificationStatus,
  }) async => PaginatedWorkersResponse(
    total: 1,
    page: 1,
    pageSize: 25,
    totalPages: 1,
    dateTaipei: '2026-12-29',
    zones: SiteZoneOption.defaults,
    workers: [_w],
  );

  @override
  Future<WorkerDetailModel> fetchWorkerDetail(String workerId) async =>
      throw UnimplementedError();
  @override
  Future<QrResolveResponseModel> resolveQr({
    String? qrPayload,
    String? manualCode,
  }) async => throw UnimplementedError();
  @override
  Future<AttendanceMutationResult> checkIn({
    required String workerId,
    required String zoneId,
    required String idempotencyKey,
    String note = '',
  }) async => throw UnimplementedError();
  @override
  Future<AttendanceMutationResult> checkOut({
    required String workerId,
    String? attendanceId,
    required String idempotencyKey,
    String note = '',
  }) async => throw UnimplementedError();
}

class _StubEsgRepo implements EsgRepository {
  @override
  Future<EsgOverviewModel> getOverview({
    required String regionId,
    int year = 2026,
    String period = 'YTD',
  }) async => EsgOverviewModel(
    year: year,
    period: period,
    periodLabel: '$year 全年累計 (YTD)',
    regionFilter: regionId,
    isDemoData: true,
    disclaimer: '',
    warningThresholdDisclaimer: '',
    sourceTitle: '公開 ESG 報告',
    sourceUrl: '',
    sourcePage: 171,
    lastUpdatedAt: '2026-12-30T01:00:00Z',
    kpis: EsgKpiCardModel.emptyPlaceholders(reason: '達標'),
    monthlyTrends: const [],
  );
}

class _Day5Binding extends Bindings {
  @override
  void dependencies() {
    final storage = _MemStorage();
    final auth = Get.put<DemoAuthSessionService>(
      DemoAuthSessionService(),
      permanent: true,
    );
    final apiClient = ApiClient();
    final authSession = Get.put<AuthSessionController>(
      AuthSessionController(
        AuthApiService(apiClient),
        storage,
        auth,
        initialSession: AuthSessionModel(
          token: 'test-token',
          expiresAt: '2099-01-01T00:00:00Z',
          user: const AuthUserProfile(
            id: 'USR-DEMO-N',
            username: 'demo_north',
            displayName: '北區工安示範員',
            companyName: 'SafeSite Demo',
            contractorId: null,
            roleCode: 'SAFETY_OFFICER',
            roleName: '工安管理人員',
            primaryRegionId: 'NORTH',
            primaryRegionName: '北區',
            primarySiteId: 'SITE-FAB-X1',
            primarySiteName: '新竹先進製程晶圓廠新建工程 (Fab-X1)',
            assignedRegionIds: ['NORTH'],
            status: 'ACTIVE',
            isDemo: true,
            mustChangePassword: false,
          ),
          authorizedRegions: [RegionInfo.fallbackRegions.first],
          activeRegion: RegionInfo.fallbackRegions.first,
          permissions: const ['esg.read'],
        ),
      ),
      permanent: true,
    );
    final cRepo = _StubContractorRepo();
    final aRepo = _StubAttendanceRepo();
    final photoRepo = LocalPhotoRepository(
      storage: storage,
      fileStorage: PhotoFileStorageService(),
      cloudUploadGateway: WorkerR2PhotoGateway(
        PhotoApiService(apiClient),
        auth,
      ),
    );
    Get.put<MainShellController>(MainShellController(), permanent: true);
    Get.put<EsgController>(
      EsgController(_StubEsgRepo(), authSession),
      permanent: true,
    );
    Get.put<QaController>(QaController(_SlowRegRepo()), permanent: true);
    Get.put<PhotosController>(PhotosController(photoRepo), permanent: true);
    Get.put<ContractorsController>(
      ContractorsController(cRepo),
      permanent: true,
    );
    Get.put<AttendanceController>(
      AttendanceController(aRepo, cRepo, auth),
      permanent: true,
    );
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  test(
    'QaController blocks duplicate API calls while request is in-flight',
    () async {
      final gate = Completer<void>();
      final repo = _SlowRegRepo(gate: gate);
      final ctrl = QaController(repo);
      ctrl.queryTextController.text = '施工架工作臺寬度規定';

      final f1 = ctrl.submitQuery();
      final f2 = ctrl.submitQuery();
      final f3 = ctrl.submitQuery();
      gate.complete();
      await Future.wait([f1, f2, f3]);

      expect(repo.queryCalls, 1);
      ctrl.onClose();
    },
  );

  final deviceMatrix = <({String name, Size size, double textScale})>[
    (
      name: 'Small Android (320x568)',
      size: const Size(320, 568),
      textScale: 1.0,
    ),
    (
      name: 'Normal Android (360x800)',
      size: const Size(360, 800),
      textScale: 1.0,
    ),
    (
      name: 'Large Android (412x915)',
      size: const Size(412, 915),
      textScale: 1.0,
    ),
    (name: 'iPhone (390x844)', size: const Size(390, 844), textScale: 1.0),
    (
      name: 'Accessibility 1.35x Font Scale (360x780)',
      size: const Size(360, 780),
      textScale: 1.35,
    ),
  ];

  for (final device in deviceMatrix) {
    testWidgets(
      'All 4 tabs render cleanly with zero RenderFlex overflow on ${device.name}',
      (tester) async {
        await tester.binding.setSurfaceSize(device.size);
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final errors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: device.size,
              textScaler: TextScaler.linear(device.textScale),
            ),
            child: SafeSiteMobileApp(
              initialBinding: _Day5Binding(),
              initialRoute: AppRoutes.home,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tab 0: 首頁 ESG
        expect(find.text('ESG 營建工地安全績效'), findsOneWidget);

        // Tab 1: 法規快查
        await tester.tap(find.text('法規快查'));
        await tester.pumpAndSettle();
        expect(find.text('AI 工安法規快查'), findsOneWidget);

        // Tab 2: 照片紀錄
        await tester.tap(find.text('照片紀錄'));
        await tester.pumpAndSettle();
        expect(find.text('工地照片紀錄'), findsOneWidget);

        // Tab 3: 承攬商
        await tester.tap(find.text('承攬商'));
        await tester.pumpAndSettle();
        expect(find.text('承攬商管理'), findsOneWidget);

        // Tab 4: 人員進場
        await tester.tap(find.text('人員進場'));
        await tester.pumpAndSettle();
        expect(find.text('人員進場管理'), findsOneWidget);

        FlutterError.onError = prevOnError;

        final overflowErrors = errors
            .where((e) => e.toString().contains('RenderFlex overflowed'))
            .toList();
        expect(
          overflowErrors,
          isEmpty,
          reason:
              'Overflow detected on ${device.name}: ${overflowErrors.map((e) => e.exceptionAsString()).join('; ')}',
        );
      },
    );
  }
}
