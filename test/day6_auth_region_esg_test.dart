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
import 'package:safesite_app/modules/auth/login_controller.dart';
import 'package:safesite_app/modules/contractors/contractors_controller.dart';
import 'package:safesite_app/modules/home/esg_controller.dart';
import 'package:safesite_app/modules/photos/photos_controller.dart';
import 'package:safesite_app/modules/qa/qa_controller.dart';

class _MemStorage implements KeyValueStorage {
  final Map<String, String> _map = {};

  @override
  Future<String?> getString(String key) async => _map[key];

  @override
  Future<void> remove(String key) async => _map.remove(key);

  @override
  Future<void> setString(String key, String value) async => _map[key] = value;
}

class _FakeAuthApiService extends AuthApiService {
  _FakeAuthApiService() : super(ApiClient());

  final List<String> loginLog = [];
  final List<String> switchLog = [];

  @override
  Future<List<RegionInfo>> fetchRegions() async => RegionInfo.fallbackRegions;

  @override
  Future<AuthSessionModel> login({
    required String username,
    required String password,
    String? regionId,
  }) async {
    loginLog.add('$username:${regionId ?? "AUTO"}');

    if (username == 'demo_north' && password == 'SafeSiteDemo123!') {
      return _buildSession(
        token: 'tok-demo-north',
        username: 'demo_north',
        displayName: '北區工安示範員',
        roleCode: 'SAFETY_OFFICER',
        roleName: '工安管理人員',
        region: RegionInfo.fallbackRegions[0],
        isDemo: true,
      );
    }
    if (username == 'demo_central' && password == 'SafeSiteDemo123!') {
      return _buildSession(
        token: 'tok-demo-central',
        username: 'demo_central',
        displayName: '中區工安示範員',
        roleCode: 'SAFETY_OFFICER',
        roleName: '工安管理人員',
        region: RegionInfo.fallbackRegions[1],
        isDemo: true,
      );
    }
    if (username == 'demo_south' && password == 'SafeSiteDemo123!') {
      return _buildSession(
        token: 'tok-demo-south',
        username: 'demo_south',
        displayName: '南區工安示範員',
        roleCode: 'SAFETY_OFFICER',
        roleName: '工安管理人員',
        region: RegionInfo.fallbackRegions[2],
        isDemo: true,
      );
    }
    if (username == 'viewer_south' && password == 'FormalTestPass!1') {
      return _buildSession(
        token: 'tok-formal-viewer-south',
        username: 'viewer_south',
        displayName: '南區唯讀查閱員',
        roleCode: 'VIEWER',
        roleName: '唯讀使用者',
        region: RegionInfo.fallbackRegions[2],
        isDemo: false,
      );
    }
    throw const ApiException('帳號或密碼錯誤。', statusCode: 401);
  }

  @override
  Future<AuthSessionModel> switchRegion({
    required String token,
    required String regionId,
  }) async {
    switchLog.add(regionId);
    throw const ApiException('權限不足：您的帳號未授權切換至該區域。', statusCode: 403);
  }

  @override
  Future<void> logout(String token) async {}

  AuthSessionModel _buildSession({
    required String token,
    required String username,
    required String displayName,
    required String roleCode,
    required String roleName,
    required RegionInfo region,
    required bool isDemo,
  }) {
    return AuthSessionModel(
      token: token,
      expiresAt: '2099-01-01T00:00:00Z',
      user: AuthUserProfile(
        id: 'USR-$username',
        username: username,
        displayName: displayName,
        companyName: 'SafeSite',
        contractorId: null,
        roleCode: roleCode,
        roleName: roleName,
        primaryRegionId: region.id,
        primaryRegionName: region.name,
        primarySiteId: region.siteId,
        primarySiteName: region.siteName,
        assignedRegionIds: [region.id],
        status: 'ACTIVE',
        isDemo: isDemo,
        mustChangePassword: false,
      ),
      authorizedRegions: [region],
      activeRegion: region,
      permissions: roleCode == 'VIEWER'
          ? const ['esg.read']
          : const ['esg.read', 'attendance.write'],
    );
  }
}

class _FakeEsgRepo implements EsgRepository {
  bool shouldFail = false;
  final List<String> queriedRegions = [];

  @override
  Future<EsgOverviewModel> getOverview({
    required String regionId,
    int year = 2026,
    String period = 'YTD',
  }) async {
    queriedRegions.add(regionId);
    if (shouldFail) {
      throw const ApiException('ESG 後端查詢失敗，目前無法取得資料。', statusCode: 503);
    }

    final isCentral = regionId == 'CENTRAL';
    final isSouth = regionId == 'SOUTH';

    return EsgOverviewModel.fromJson({
      'year': year,
      'period': period,
      'periodLabel': '$year 全年累計 (YTD)',
      'regionFilter': regionId,
      'isDemoData': true,
      'disclaimer': '此為示範資料',
      'warningThresholdDisclaimer':
          '橘色預警門檻（2026 目標之 80%）為 SafeSite 自訂預警規則，非 ESG 報告正式目標。',
      'sourceReference': {
        'title': '台積公司 2025 永續報告書',
        'url': 'https://esg.tsmc.com/',
        'page': 171,
      },
      'lastUpdatedAt': '2026-12-30T01:30:00Z',
      'kpis': [
        {
          'code': 'INCIDENT_RATE_PER_1000',
          'name': '營建工地事件及事故發生千人率',
          'value': isSouth ? 4.0 : (isCentral ? 1.67 : 1.2),
          'displayValue': isSouth ? '4.00' : (isCentral ? '1.67' : '1.20'),
          'unit': '‰',
          'status': isSouth ? 'RED' : 'GREEN',
          'statusLabel': isSouth ? '達到或超過年度目標上限' : '符合年度目標',
          'target2026': 3.7,
          'target2026Label': '< 3.7 ‰',
          'target2030': 3.2,
          'target2030Label': '< 3.2 ‰',
          'warningThreshold2026': 2.96,
          'warningRuleNote': '達 2.96 ‰ 顯示橘燈預警',
          'periodLabel': '2026 全年累計 (YTD)',
          'formula': '(住院＋死亡事故件數 ÷ 統計人數) × 1,000',
          'rawSummary': {
            'numeratorLabel': '住院＋死亡事故件數',
            'numeratorValue': isSouth ? 4 : 1,
            'denominatorLabel': '統計人數',
            'denominatorValue': 1000,
          },
          'sourceTitle': '台積公司 2025 永續報告書',
          'sourceUrl': 'https://esg.tsmc.com/',
          'sourcePage': 171,
        },
        {
          'code': 'FATALITY_CASES',
          'name': '營建工地職災死亡事故',
          'value': isSouth ? 1 : 0,
          'displayValue': isSouth ? '1' : '0',
          'unit': '件',
          'status': isSouth ? 'RED' : 'GREEN',
          'statusLabel': isSouth ? '達到或超過年度目標上限' : '符合年度目標',
          'target2026': 0,
          'target2026Label': '0 件',
          'target2030': 0,
          'target2030Label': '0 件',
          'periodLabel': '2026 全年累計 (YTD)',
          'formula': '統計期間營建工地職災死亡事故累計件數',
          'rawSummary': {
            'numeratorLabel': '死亡事故件數',
            'numeratorValue': isSouth ? 1 : 0,
            'denominatorLabel': '統計月數',
            'denominatorValue': 12,
          },
          'sourceTitle': '台積公司 2025 永續報告書',
          'sourceUrl': 'https://esg.tsmc.com/',
          'sourcePage': 171,
        },
        {
          'code': 'MAJOR_INJURY_FREQ_RATE',
          'name': '營建工地重大職災發生頻率',
          'value': isSouth ? 1.67 : (isCentral ? 0.72 : 0.5),
          'displayValue': isSouth ? '1.67' : (isCentral ? '0.72' : '0.50'),
          'unit': '次/百萬工時',
          'status': isSouth ? 'RED' : (isCentral ? 'YELLOW' : 'GREEN'),
          'statusLabel': isSouth
              ? '達到或超過年度目標上限'
              : (isCentral ? '接近年度目標上限' : '符合年度目標'),
          'target2026': 0.77,
          'target2026Label': '< 0.77 次/百萬工時',
          'target2030': 0.77,
          'target2030Label': '< 0.77 次/百萬工時',
          'warningThreshold2026': 0.616,
          'warningRuleNote': '達 0.62 顯示橘燈預警',
          'periodLabel': '2026 全年累計 (YTD)',
          'formula': '(住院＋死亡人次 ÷ 總經歷工時) × 1,000,000',
          'rawSummary': {
            'numeratorLabel': '住院＋死亡人次',
            'numeratorValue': isCentral ? 2 : 1,
            'denominatorLabel': '總經歷工時',
            'denominatorValue': 2000000,
          },
          'sourceTitle': '台積公司 2025 永續報告書',
          'sourceUrl': 'https://esg.tsmc.com/',
          'sourcePage': 171,
        },
      ],
      'monthlyTrends': List.generate(
        12,
        (i) => {
          'month': i + 1,
          'periodLabel': '2026-${(i + 1).toString().padLeft(2, '0')}',
          'statisticalHeadcount': 500,
          'totalWorkHours': 120000,
          'hospitalizedCaseCount': i == 5 ? 1 : 0,
          'fatalityCaseCount': isSouth && i == 8 ? 1 : 0,
          'incidentRatePerThousand': isSouth ? 3.8 : (isCentral ? 1.5 : 1.1),
          'majorInjuryFrequencyRate': isSouth ? 1.5 : (isCentral ? 0.70 : 0.45),
          'hasMissingData': false,
        },
      ),
    });
  }
}

class _RegionalFakeContractorRepo implements ContractorRepository {
  final AuthSessionController auth;
  _RegionalFakeContractorRepo(this.auth);

  @override
  Future<PaginatedContractorsResponse> fetchContractors({
    int page = 1,
    int pageSize = 20,
    String? zoneId,
    String? q,
  }) async {
    final reg = auth.activeRegionId;
    final company = reg == 'CENTRAL'
        ? '中部精機鋼構工程有限公司'
        : (reg == 'SOUTH' ? '南科先進廠房營造股份有限公司' : '泰安鋼構工程股份有限公司');
    return PaginatedContractorsResponse(
      total: 1,
      page: 1,
      pageSize: pageSize,
      totalPages: 1,
      dateTaipei: '2026-12-30',
      zones: SiteZoneOption.defaults,
      contractors: [
        ContractorModel(
          id: 'CTR-$reg-01',
          code: 'C-01',
          companyName: company,
          engineeringCategory: '鋼構工程',
          scopeOfWork: '區域示範工程',
          primaryZoneId: 'ZONE-A',
          primaryZoneName: '$reg 主工區',
          contactPerson: '聯絡人',
          contactOfficeExt: '#101',
          safetyOfficerName: '職安員',
          contractPeriod: '2026',
          safetyStatus: ContractorSafetyStatus.normal,
          pendingDefectCount: 0,
          closedDefectCount: 5,
          totalWorkersCount: 10,
          todayAttendanceCount: 4,
          currentlyOnSiteCount: 3,
        ),
      ],
    );
  }

  @override
  Future<ContractorDetailModel> fetchContractorDetail(String id) async =>
      throw UnimplementedError();

  @override
  Future<PaginatedWorkersResponse> fetchContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  }) async => const PaginatedWorkersResponse(
    total: 0,
    page: 1,
    pageSize: 50,
    totalPages: 1,
    dateTaipei: '2026-12-30',
    zones: SiteZoneOption.defaults,
    workers: [],
  );
}

class _MinimalAttendanceRepo implements AttendanceRepository {
  @override
  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  fetchSummary() async => (
    summary: const AttendanceSummaryModel(
      dateTaipei: '2026-12-30',
      serverTimeTaipei: '2026-12-30T10:00:00+08:00',
      timezone: 'Asia/Taipei',
      totalWorkers: 12,
      todayCheckedInCount: 5,
      currentlyOnSiteCount: 4,
      crossMidnightOnSiteCount: 1,
      qualificationPendingCount: 2,
      ruleVersion: 'DEMO-v1',
      isDemo: true,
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
  }) async => const PaginatedWorkersResponse(
    total: 0,
    page: 1,
    pageSize: 25,
    totalPages: 1,
    dateTaipei: '2026-12-30',
    zones: SiteZoneOption.defaults,
    workers: [],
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

class _MinimalRegRepo implements RegulationRepository {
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
  }) async => RegulationQueryResponse.fromJson({
    'status': 'answered',
    'answer': '共用官方職安法規回應',
    'citations': [],
    'highlights': [],
  });
}

class _Day6TestBinding extends Bindings {
  final _FakeAuthApiService authApi;
  final _FakeEsgRepo esgRepo;

  _Day6TestBinding(this.authApi, this.esgRepo);

  @override
  void dependencies() {
    final storage = _MemStorage();
    final demoAuth = Get.put<DemoAuthSessionService>(
      DemoAuthSessionService(),
      permanent: true,
    );
    final authSession = Get.put<AuthSessionController>(
      AuthSessionController(authApi, storage, demoAuth),
      permanent: true,
    );
    final apiClient = ApiClient();
    final photoRepo = LocalPhotoRepository(
      storage: storage,
      fileStorage: PhotoFileStorageService(),
      cloudUploadGateway: WorkerR2PhotoGateway(
        PhotoApiService(apiClient),
        demoAuth,
      ),
    );
    final contractorRepo = _RegionalFakeContractorRepo(authSession);
    final attendanceRepo = _MinimalAttendanceRepo();

    Get.put<MainShellController>(MainShellController(), permanent: true);
    Get.put<EsgController>(
      EsgController(esgRepo, authSession),
      permanent: true,
    );
    Get.put<QaController>(QaController(_MinimalRegRepo()), permanent: true);
    Get.put<PhotosController>(PhotosController(photoRepo), permanent: true);
    Get.put<ContractorsController>(
      ContractorsController(contractorRepo),
      permanent: true,
    );
    Get.put<AttendanceController>(
      AttendanceController(attendanceRepo, contractorRepo, demoAuth),
      permanent: true,
    );
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'Day 6 Demo login supports North/Central/South auto-fill and formal mode never auto-fills',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final authApi = _FakeAuthApiService();
      final esgRepo = _FakeEsgRepo();

      await tester.pumpWidget(
        SafeSiteMobileApp(
          initialBinding: _Day6TestBinding(authApi, esgRepo),
          initialRoute: AppRoutes.login,
        ),
      );
      await tester.pumpAndSettle();

      final loginCtrl = Get.find<LoginController>();
      // Default mode = Demo, default region = NORTH
      expect(loginCtrl.loginMode.value, LoginMode.demo);
      expect(loginCtrl.usernameController.text, 'demo_north');
      expect(loginCtrl.passwordController.text, 'SafeSiteDemo123!');

      // Switch to CENTRAL region
      await tester.tap(find.byKey(const Key('demo_region_CENTRAL')));
      await tester.pumpAndSettle();
      expect(loginCtrl.usernameController.text, 'demo_central');
      expect(find.textContaining('台中精密封測與廠務擴建工程'), findsOneWidget);

      // Switch to SOUTH region
      await tester.tap(find.byKey(const Key('demo_region_SOUTH')));
      await tester.pumpAndSettle();
      expect(loginCtrl.usernameController.text, 'demo_south');
      expect(find.textContaining('台南先進微影廠房統包工程'), findsOneWidget);

      // Switch to Formal mode: credentials MUST be cleared & NEVER auto-filled
      await tester.tap(find.byKey(const Key('login_mode_formal')));
      await tester.pumpAndSettle();
      expect(loginCtrl.usernameController.text, isEmpty);
      expect(loginCtrl.passwordController.text, isEmpty);
      expect(find.text('登入正式帳號'), findsOneWidget);

      // Switch back to Demo CENTRAL and login
      await tester.tap(find.byKey(const Key('login_mode_demo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('demo_region_CENTRAL')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      // Verify post-login Home displays CENTRAL region & ESG 4-light cards (including Orange 0.72!)
      expect(find.text('SafeSite · 中區'), findsOneWidget);
      expect(find.text('ESG 營建工地安全績效'), findsOneWidget);
      expect(find.text('1.67'), findsOneWidget);
      expect(find.text('0.72'), findsOneWidget);
      expect(find.text('接近警戒門檻'), findsOneWidget);

      // Tap KPI card -> verify ESG Detail Page opens with targets, line chart & formula
      await tester.tap(
        find.byKey(const Key('esg_kpi_card_MAJOR_INJURY_FREQ_RATE')),
      );
      await tester.pumpAndSettle();
      expect(find.text('月度歷史趨勢折線圖'), findsOneWidget);
      expect(find.byKey(const Key('esg_monthly_trend_chart')), findsOneWidget);
      expect(find.text('< 0.77 次/百萬工時'), findsWidgets);
      expect(find.text('指標計算公式與資料來源'), findsOneWidget);
    },
  );

  test(
    'Switching regions clears previous region caches & isolates contractors/photos/ESG; Formal VIEWER stays read-only',
    () async {
      final authApi = _FakeAuthApiService();
      final esgRepo = _FakeEsgRepo();
      _Day6TestBinding(authApi, esgRepo).dependencies();

      final auth = Get.find<AuthSessionController>();
      final esg = Get.find<EsgController>();
      final contractors = Get.find<ContractorsController>();
      final photos = Get.find<PhotosController>();
      final demoWriteSession = Get.find<DemoAuthSessionService>();

      // 1. Login NORTH Demo
      await auth.login(
        username: 'demo_north',
        password: 'SafeSiteDemo123!',
        regionId: 'NORTH',
      );
      expect(auth.activeRegionId, 'NORTH');
      expect(esg.overview.value?.regionFilter, 'NORTH');
      expect(contractors.contractors.first.companyName, '泰安鋼構工程股份有限公司');
      expect(photos.records.any((p) => p.id == 'demo-photo-001'), isTrue);
      expect(photos.records.any((p) => p.id == 'demo-photo-s01'), isFalse);

      // 2. Switch to SOUTH Demo -> previous NORTH data wiped & replaced with SOUTH data
      await auth.switchRegion('SOUTH');
      expect(auth.activeRegionId, 'SOUTH');
      expect(esg.overview.value?.regionFilter, 'SOUTH');
      expect(esg.kpis.first.status, EsgTrafficLight.red);
      expect(contractors.contractors.first.companyName, '南科先進廠房營造股份有限公司');
      expect(photos.records.any((p) => p.id == 'demo-photo-s01'), isTrue);
      expect(photos.records.any((p) => p.id == 'demo-photo-001'), isFalse);

      // 3. Logout & login as Formal VIEWER -> write authorization must remain disabled
      await auth.logout();
      expect(esg.overview.value, isNull);
      expect(contractors.contractors, isEmpty);
      expect(demoWriteSession.hasAuthorization, isFalse);

      await auth.login(username: 'viewer_south', password: 'FormalTestPass!1');
      expect(auth.isFormalMode, isTrue);
      expect(auth.activeRegionId, 'SOUTH');
      expect(demoWriteSession.hasAuthorization, isFalse);

      // Formal VIEWER cannot switch to unauthorized NORTH region (403)
      expect(() => auth.switchRegion('NORTH'), throwsA(isA<ApiException>()));
    },
  );

  test(
    'ESG API failure shows explicit error and GRAY no-data cards (never fabricates fake numbers)',
    () async {
      final authApi = _FakeAuthApiService();
      final esgRepo = _FakeEsgRepo()..shouldFail = true;
      _Day6TestBinding(authApi, esgRepo).dependencies();

      final auth = Get.find<AuthSessionController>();
      final esg = Get.find<EsgController>();

      await auth.login(
        username: 'demo_north',
        password: 'SafeSiteDemo123!',
        regionId: 'NORTH',
      );

      expect(esg.overview.value, isNull);
      expect(esg.errorMessage.value, isNotNull);
      expect(esg.kpis.length, 3);
      for (final card in esg.kpis) {
        expect(card.value, isNull);
        expect(card.status, EsgTrafficLight.gray);
        expect(card.displayValue, '—');
      }
    },
  );
}
