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

class _TestStorage implements KeyValueStorage {
  final Map<String, String> _map = {};

  @override
  Future<String?> getString(String key) async => _map[key];

  @override
  Future<void> remove(String key) async => _map.remove(key);

  @override
  Future<void> setString(String key, String value) async => _map[key] = value;
}

class _StubRegulationRepo implements RegulationRepository {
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
    return RegulationQueryResponse.fromJson({
      'status': 'answered',
      'answer': '高度二公尺以上高處作業應確實使用安全帶及安全帽。',
      'answerMode': 'LLM_SYNTHESIZED',
      'llmStatus': 'USED',
      'keyRequirements': [
        {
          'id': 'REQ-1',
          'requirementItem': '高處作業使用安全帶規定',
          'workType': '高處作業',
          'equipmentType': '安全帶',
          'operatorLabel': '以上（≥）',
          'formattedValue': '2 公尺 以上',
          'regulationName': '職業安全衛生設施規則',
          'articleNo': '第 281 條',
        },
      ],
      'applicableConditions': ['高度二公尺以上有墜落之虞者'],
      'exceptions': ['採安全網等集體防墜措施者不在此限'],
      'safetyNotes': ['作業前檢查安全帶扣環'],
      'citations': [
        {
          'articleId': 'N0060009-281',
          'pcode': 'N0060009',
          'regulationName': '職業安全衛生設施規則',
          'chapter': '第十一章 防護具',
          'articleNo': '第 281 條',
          'fullText': '雇主對於在高度二公尺以上之高處作業，應使勞工確實使用安全帶。',
          'officialUrl':
              'https://law.moj.gov.tw/LawClass/LawSingle.aspx?pcode=N0060009&flno=281',
          'modifiedDate': '2026-06-30',
          'articleStatus': 'active',
          'effectiveStatus': 'EFFECTIVE',
        },
      ],
      'highlights': [],
      'verificationStatus': 'VERIFIED_WITH_LLM',
      'asOfDate': '2026-12-29',
      'queryMode': mode.apiValue,
      'responseTime': 350,
    });
  }
}

class _StubContractorRepo implements ContractorRepository {
  static const _c1 = ContractorModel(
    id: 'CTR-DEMO-01',
    code: 'CTR-01',
    companyName: '泰安鋼構工程股份有限公司',
    engineeringCategory: '鋼構工程',
    scopeOfWork: '主體鋼構吊裝、屋頂鋼梁組立與高架作業',
    primaryZoneId: 'ZONE-A',
    primaryZoneName: 'A區 鋼構主體',
    contactPerson: '林建宏（模擬工地主任）',
    contactOfficeExt: '工務所分機 #101（示範）',
    safetyOfficerName: '陳志豪（甲種業務主管・示範）',
    contractPeriod: '2026/03/01 - 2027/06/30',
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
  }) async {
    return const PaginatedContractorsResponse(
      total: 1,
      page: 1,
      pageSize: 20,
      totalPages: 1,
      dateTaipei: '2026-12-29',
      zones: SiteZoneOption.defaults,
      contractors: [_c1],
    );
  }

  @override
  Future<ContractorDetailModel> fetchContractorDetail(String id) async {
    return ContractorDetailModel(
      contractor: _c1,
      assignments: const [
        ContractorAssignmentItem(
          id: 'ASN-1',
          projectId: 'PRJ-DEMO-01',
          projectName: 'SafeSite 智慧廠房新建示範工程',
          zoneId: 'ZONE-A',
          zoneName: 'A區 鋼構主體',
          workScope: '主體鋼構吊裝',
          status: 'ACTIVE',
        ),
      ],
      qualificationSummary: const ContractorQualificationSummary(
        totalWorkers: 20,
        meetsDemoCriteria: 15,
        pendingOrInsufficient: 3,
        certExpired: 1,
        entryBanned: 1,
        ruleVersion: 'DEMO-INTERNAL-v1.0',
      ),
      defects: const [
        ContractorDefectSummary(
          code: 'DEF-DEMO-108',
          title: '3F 施工架爬梯口護欄插銷未鎖固（模擬）',
          severity: '高風險',
          status: '待改善',
          dueDate: '2026-12-29',
        ),
      ],
      relatedPhotos: const [
        ContractorRelatedPhotoItem(
          id: 'demo-photo-001',
          photoCode: 'PH-DEMO-001',
          title: '3F 施工架護欄巡檢（示範）',
          category: '工安缺失',
          zoneName: 'A區 鋼構主體',
          capturedAt: '2026-12-29T08:00:00+08:00',
          isDemo: true,
        ),
      ],
      workers: [_StubAttendanceRepo.sampleWorker],
    );
  }

  @override
  Future<PaginatedWorkersResponse> fetchContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    return PaginatedWorkersResponse(
      total: 1,
      page: 1,
      pageSize: 50,
      totalPages: 1,
      dateTaipei: '2026-12-29',
      zones: SiteZoneOption.defaults,
      workers: [_StubAttendanceRepo.sampleWorker],
    );
  }
}

class _StubAttendanceRepo implements AttendanceRepository {
  static final sampleWorker = WorkerAttendanceModel(
    id: 'WRK-DEMO-030',
    workerCode: 'DEMO-W-030',
    name: '林志明',
    contractorId: 'CTR-DEMO-01',
    contractorName: '泰安鋼構工程股份有限公司',
    trade: '鋼構吊裝工',
    assignedZoneId: 'ZONE-A',
    assignedZoneName: 'A區 鋼構主體',
    isEntryBanned: false,
    banReason: '',
    attendanceStatus: WorkerPresenceStatus.onSite,
    isCrossMidnightOnSite: true,
    activeAttendanceId: 'ATT-CM-1',
    activeZoneId: 'ZONE-A',
    activeZoneName: 'A區 鋼構主體',
    latestCheckInAt: '2026-12-28T22:15:00+08:00',
    latestCheckOutAt: null,
    qualification: const WorkerQualificationEvaluation(
      status: WorkerQualificationStatus.meetsDemoCriteria,
      label: '符合示範檢核條件',
      badgeColor: QualificationBadgeColor.green,
      canDemoCheckIn: true,
      needsAttention: false,
      reasons: ['一般安全衛生教育訓練有效'],
      ruleVersion: 'DEMO-INTERNAL-v1.0',
      disclaimer: '示範內部規則，非國家法定標準。',
    ),
    trainingsCount: 2,
    certificatesCount: 1,
  );

  @override
  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  fetchSummary() async {
    return (
      summary: const AttendanceSummaryModel(
        dateTaipei: '2026-12-29',
        serverTimeTaipei: '2026-12-29T10:00:00+08:00',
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
  }) async {
    return PaginatedWorkersResponse(
      total: 1,
      page: 1,
      pageSize: 25,
      totalPages: 1,
      dateTaipei: '2026-12-29',
      zones: SiteZoneOption.defaults,
      workers: [sampleWorker],
    );
  }

  @override
  Future<WorkerDetailModel> fetchWorkerDetail(String workerId) async {
    return WorkerDetailModel(
      worker: sampleWorker,
      trainings: const [
        WorkerTrainingRecord(
          id: 'TRN-1',
          courseName: '營造業一般安全衛生教育訓練（6 小時）',
          courseType: 'GENERAL_SAFETY',
          hours: 6,
          completedDate: '2026-08-12',
          expiresAt: '2029-08-12',
          status: 'VALID',
        ),
      ],
      certificates: const [
        WorkerCertificationItem(
          id: 'CRT-1',
          certType: 'SCAFFOLD',
          certName: '施工架組配作業主管',
          issuedDate: '2025-06-30',
          expiryDate: '2028-06-30',
          status: 'VALID',
        ),
      ],
      attendanceHistory: const [
        AttendanceHistoryItem(
          id: 'ATT-CM-1',
          zoneId: 'ZONE-A',
          zoneName: 'A區 鋼構主體',
          checkInAt: '2026-12-28T22:15:00+08:00',
          checkInDateTaipei: '2026-12-28',
          checkOutAt: null,
          status: 'ON_SITE',
          isCrossMidnight: true,
          operatedBy: 'demo-seed',
          note: '跨午夜夜班巡檢（示範）',
        ),
      ],
    );
  }

  @override
  Future<QrResolveResponseModel> resolveQr({
    String? qrPayload,
    String? manualCode,
  }) async {
    final detail = await fetchWorkerDetail(sampleWorker.id);
    return QrResolveResponseModel(
      source: qrPayload != null ? 'QR_SCAN' : 'MANUAL_CODE',
      queriedAtTaipei: '2026-12-29T11:20:00+08:00',
      canNormalCheckIn: detail.worker.qualification.canDemoCheckIn,
      zones: SiteZoneOption.defaults,
      detail: detail,
    );
  }

  @override
  Future<AttendanceMutationResult> checkIn({
    required String workerId,
    required String zoneId,
    required String idempotencyKey,
    String note = '',
  }) async {
    throw const ApiException('Stub check-in not expected in smoke test');
  }

  @override
  Future<AttendanceMutationResult> checkOut({
    required String workerId,
    String? attendanceId,
    required String idempotencyKey,
    String note = '',
  }) async {
    throw const ApiException('Stub check-out not expected in smoke test');
  }
}

class _StubEsgRepo implements EsgRepository {
  @override
  Future<EsgOverviewModel> getOverview({
    required String regionId,
    int year = 2026,
    String period = 'YTD',
  }) async {
    return EsgOverviewModel(
      year: year,
      period: period,
      periodLabel: '$year 全年累計 (YTD)',
      regionFilter: regionId,
      isDemoData: true,
      disclaimer: '示範資料',
      warningThresholdDisclaimer: '自訂預警門檻為 2026 目標之 80%。',
      sourceTitle: '公開 ESG 報告',
      sourceUrl: '',
      sourcePage: 171,
      lastUpdatedAt: '2026-12-30T01:00:00Z',
      kpis: EsgKpiCardModel.emptyPlaceholders(reason: '達標'),
      monthlyTrends: const [],
    );
  }
}

class _TestBinding extends Bindings {
  @override
  void dependencies() {
    final storage = _TestStorage();
    final demoAuth = Get.put<DemoAuthSessionService>(
      DemoAuthSessionService(),
      permanent: true,
    );
    final apiClient = ApiClient();
    final authSession = Get.put<AuthSessionController>(
      AuthSessionController(
        AuthApiService(apiClient),
        storage,
        demoAuth,
        initialSession: AuthSessionModel(
          token: 'test-session-token',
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
          permissions: const ['esg.read', 'attendance.write'],
        ),
      ),
      permanent: true,
    );
    final regRepo = _StubRegulationRepo();
    final photoRepo = LocalPhotoRepository(
      storage: storage,
      fileStorage: PhotoFileStorageService(),
      cloudUploadGateway: WorkerR2PhotoGateway(
        PhotoApiService(apiClient),
        demoAuth,
      ),
    );
    final contractorRepo = _StubContractorRepo();
    final attendanceRepo = _StubAttendanceRepo();

    Get.put<MainShellController>(MainShellController(), permanent: true);
    Get.put<EsgController>(
      EsgController(_StubEsgRepo(), authSession),
      permanent: true,
    );
    Get.put<QaController>(QaController(regRepo), permanent: true);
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
    'App passes Day 6 Home + Day 1 QA + Day 2 Photos + Day 3 Contractors & Attendance regression',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        SafeSiteMobileApp(
          initialBinding: _TestBinding(),
          initialRoute: AppRoutes.home,
        ),
      );
      await tester.pumpAndSettle();

      // Day 6 Home ESG Dashboard check
      expect(find.text('ESG 營建工地安全績效'), findsOneWidget);

      // Day 1 AI QA regression check
      await tester.tap(find.text('法規快查'));
      await tester.pumpAndSettle();
      expect(find.text('AI 工安法規快查'), findsOneWidget);
      expect(find.text('輸入點什麼吧'), findsOneWidget);

      await tester.tap(find.text('高處作業安全帶高度規定'));
      await tester.pumpAndSettle();
      expect(find.text('1. 直接答案'), findsOneWidget);
      final answerTop = tester.getTopLeft(find.text('1. 直接答案')).dy;
      final quickCardTop = tester.getTopLeft(find.text('常見現場快查')).dy;
      expect(answerTop, lessThan(quickCardTop));

      // Switch to Day 2 照片紀錄 2-column grid
      await tester.tap(find.text('照片紀錄'));
      await tester.pumpAndSettle();
      expect(find.text('工地照片紀錄'), findsOneWidget);
      expect(find.textContaining('施工架'), findsWidgets);

      // Open Before/After Photo Comparison view
      await tester.tap(find.byTooltip('改善前後比較'));
      await tester.pumpAndSettle();
      expect(find.text('改善前後照片比較'), findsOneWidget);
      expect(find.text('工安複查免責聲明'), findsOneWidget);
      expect(find.text('案件：RA-001'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Switch to Day 3 承攬商 -> open Detail -> verify sections -> jump to Photos filter
      await tester.tap(find.text('承攬商'));
      await tester.pumpAndSettle();
      expect(find.text('承攬商管理'), findsOneWidget);
      expect(find.text('泰安鋼構工程股份有限公司'), findsOneWidget);

      await tester.tap(find.text('泰安鋼構工程股份有限公司'));
      await tester.pumpAndSettle();
      expect(find.text('公司基本資料'), findsOneWidget);
      expect(find.text('所屬工區及承攬工程'), findsOneWidget);
      expect(find.text('聯絡窗口'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Switch to Day 3/4 人員進場 -> verify 3 backend KPIs, cross-midnight & prominent QR scan CTA
      await tester.tap(find.text('人員進場'));
      await tester.pumpAndSettle();
      expect(find.text('人員進場管理'), findsOneWidget);
      expect(find.text('掃描 QR 查核'), findsOneWidget);
      expect(find.text('38'), findsOneWidget);
      expect(find.text('28'), findsOneWidget);
      expect(find.text('含跨夜 4 人'), findsOneWidget);
      expect(find.text('29'), findsOneWidget);
      expect(find.text('跨夜在場'), findsOneWidget);
    },
  );
}
