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
  final Map<String, String> _data = {};

  @override
  Future<String?> getString(String key) async => _data[key];

  @override
  Future<void> remove(String key) async => _data.remove(key);

  @override
  Future<void> setString(String key, String value) async => _data[key] = value;
}

class _Day7MockRegulationRepo implements RegulationRepository {
  final List<QaHistoryEntry> _history = [
    QaHistoryEntry(
      query: '歷史查詢：施工架踏板縫隙最大幾公分？',
      queryMode: 'current',
      queriedAt: DateTime(2026, 12, 29, 9, 30),
    ),
  ];

  @override
  Future<List<QaHistoryEntry>> loadHistory() async => List.of(_history);

  @override
  Future<List<QaHistoryEntry>> addHistory(QaHistoryEntry entry) async {
    _history.removeWhere((e) => e.query == entry.query);
    _history.insert(0, entry);
    return List.of(_history);
  }

  @override
  Future<void> clearHistory() async => _history.clear();

  @override
  Future<WorkerHealthStatus> checkHealth() async => const WorkerHealthStatus(
    isHealthy: true,
    service: 'safesite-regulation-worker',
    environment: 'production',
    llmConfigured: true,
    regulationsCount: 7,
    verifiedRequirementsCount: 40,
  );

  @override
  Future<RegulationQueryResponse> queryRegulations({
    required String query,
    RegulationQueryMode mode = RegulationQueryMode.current,
    String? asOfDate,
  }) async {
    if (query.contains('壁厚')) {
      return RegulationQueryResponse.fromJson({
        'status': 'answered',
        'answer': '直接結論：目前知識庫收錄之現行法規條文中，未找到「安全母索立柱鋼管壁厚（公釐／mm）」之直接數值規範。',
        'answerMode': 'no_direct_rule_grounded',
        'llmStatus': 'bypassed_anti_hallucination',
        'directMatchStatus': 'NO_DIRECT_RULE',
        'intentAnalysis': {
          'workType': '高處防墜與安全母索作業',
          'topic': '安全母索及墜落防護',
          'targetObject': '安全母索立柱鋼管',
          'queryPurpose': '厚度／斷面規格',
          'numericRequired': true,
          'numericDimension': 'thickness',
          'expectedUnits': ['mm', '公釐'],
          'applicableConditions': [],
        },
        'noDirectRuleGuidance': {
          'missingDetail': '目前知識庫收錄之現行法規條文中，未找到安全母索立柱鋼管壁厚之直接數值規範。',
          'relatedRegulationNote':
              '相關法規依據：《營造安全衛生設施標準》第 23 條僅規範錨錠須承受每人 2,300 公斤拉力。',
          'ownerSpecNote': '業主／專案內部規範：鋼管壁厚應依執業技師結構強度計算書及業主規範辦理。',
          'generalSafetyAdvice': '一般安全建議：切勿任意使用未經強度核算之薄壁鋼管作為母索立柱。',
          'clarificationPrompt': '請問您現場採用的安全母索系統屬於鋼構夾具式或預埋式立柱？',
        },
        'citations': [
          {
            'articleId': 'N0060014-23',
            'pcode': 'N0060014',
            'regulationName': '營造安全衛生設施標準',
            'chapter': '第三章 墜落災害防止',
            'articleNo': '第 23 條',
            'fullText': '安全母索錨錠應至少承受每人二千三百公斤之拉力。',
            'officialUrl':
                'https://law.moj.gov.tw/LawClass/LawSingle.aspx?pcode=N0060014&flno=23',
            'articleStatus': 'active',
            'effectiveStatus': 'EFFECTIVE',
          },
        ],
        'verificationStatus': 'PASSED',
        'queryMode': mode.apiValue,
        'responseTime': 120,
      });
    }

    return RegulationQueryResponse.fromJson({
      'status': 'answered',
      'answer':
          '直接回答：依《營造安全衛生設施標準》第 23 條第 8 款第 1 目，水平安全母索相鄰二錨錠點（立柱）最大間距為 L = 4(H - 3)，上限 10 公尺（H ≧ 3.8 公尺）。',
      'answerMode': 'day7_precision_direct',
      'llmStatus': 'grounded_deterministic',
      'directMatchStatus': 'DIRECT_MATCH',
      'intentAnalysis': {
        'workType': '高處防墜與安全母索作業',
        'topic': '安全母索及墜落防護',
        'targetObject': '安全母索立柱（法規用語：錨錠點）',
        'queryPurpose': '設置間距',
        'numericRequired': true,
        'numericDimension': 'spacing',
        'expectedUnits': ['公尺'],
        'applicableConditions': ['水平安全母索設置高度 H ≧ 3.8 公尺'],
      },
      'keyRequirements': [
        {
          'id': 'REQ-LIFELINE-ANCHOR-SPACING',
          'requirementItem': '水平安全母索相鄰二錨錠點最大間距（立柱間隔上限）',
          'workType': '高處防墜與安全母索作業',
          'equipmentType': '水平安全母索／錨錠點（立柱）',
          'operatorLabel': '以下',
          'formattedValue': '10 公尺（公式 L=4(H-3)，H≧3.8 公尺）',
          'regulationName': '營造安全衛生設施標準',
          'articleNo': '第 23 條',
        },
      ],
      'applicableConditions': ['水平安全母索設置高度 H 應大於 3.8 公尺，公式 L=4(H-3) 上限 10 公尺。'],
      'exceptions': ['垂直淨空 H 較低時須依公式縮短間距；業主規範更嚴格時應從嚴辦理。'],
      'safetyNotes': ['每組錨錠須承受每人 2,300 公斤以上拉力。'],
      'citations': [
        {
          'articleId': 'N0060014-23',
          'pcode': 'N0060014',
          'regulationName': '營造安全衛生設施標準',
          'chapter': '第三章 墜落災害防止',
          'articleNo': '第 23 條',
          'fullText':
              '水平安全母索之設置高度應大於三點八公尺，相鄰二錨錠點間之最大間距得採下式計算之值，其計算值超過十公尺者，以十公尺計：L=4（H-3），其中H≧3.8，且L≦10。',
          'officialUrl':
              'https://law.moj.gov.tw/LawClass/LawSingle.aspx?pcode=N0060014&flno=23',
          'modifiedDate': '2026-06-30',
          'articleStatus': 'active',
          'effectiveStatus': 'EFFECTIVE',
        },
      ],
      'highlights': [],
      'verificationStatus': 'PASSED',
      'queryMode': mode.apiValue,
      'responseTime': 140,
    });
  }
}

class _DummyContractorRepo implements ContractorRepository {
  @override
  Future<ContractorDetailModel> fetchContractorDetail(String id) =>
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
    dateTaipei: '2026-12-30',
    zones: SiteZoneOption.defaults,
    contractors: [],
  );

  @override
  Future<PaginatedWorkersResponse> fetchContractorWorkers(
    String contractorId, {
    int page = 1,
    int pageSize = 50,
  }) => throw UnimplementedError();
}

class _DummyAttendanceRepo implements AttendanceRepository {
  @override
  Future<AttendanceMutationResult> checkIn({
    required String workerId,
    required String zoneId,
    required String idempotencyKey,
    String note = '',
  }) => throw UnimplementedError();

  @override
  Future<AttendanceMutationResult> checkOut({
    required String workerId,
    String? attendanceId,
    required String idempotencyKey,
    String note = '',
  }) => throw UnimplementedError();

  @override
  Future<({AttendanceSummaryModel summary, List<SiteZoneOption> zones})>
  fetchSummary() async => (
    summary: const AttendanceSummaryModel(
      dateTaipei: '2026-12-30',
      serverTimeTaipei: '2026-12-30T10:00:00+08:00',
      timezone: 'Asia/Taipei',
      totalWorkers: 0,
      todayCheckedInCount: 0,
      currentlyOnSiteCount: 0,
      crossMidnightOnSiteCount: 0,
      qualificationPendingCount: 0,
      ruleVersion: 'DEMO-INTERNAL-v1.0',
    ),
    zones: SiteZoneOption.defaults,
  );

  @override
  Future<WorkerDetailModel> fetchWorkerDetail(String workerId) =>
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
    dateTaipei: '2026-12-30',
    zones: SiteZoneOption.defaults,
    workers: [],
  );

  @override
  Future<QrResolveResponseModel> resolveQr({
    String? qrPayload,
    String? manualCode,
  }) => throw UnimplementedError();
}

class _DummyEsgRepo implements EsgRepository {
  @override
  Future<EsgOverviewModel> getOverview({
    required String regionId,
    int year = 2026,
    String period = 'YTD',
  }) async => EsgOverviewModel(
    year: year,
    period: period,
    periodLabel: '2026 YTD',
    regionFilter: regionId,
    isDemoData: true,
    disclaimer: '示範資料',
    warningThresholdDisclaimer: '自訂預警門檻',
    sourceTitle: 'ESG',
    sourceUrl: '',
    sourcePage: 171,
    lastUpdatedAt: '2026-12-30T01:00:00Z',
    kpis: EsgKpiCardModel.emptyPlaceholders(reason: '達標'),
    monthlyTrends: const [],
  );
}

class _Day7Binding extends Bindings {
  final _Day7MockRegulationRepo regRepo;

  _Day7Binding(this.regRepo);

  @override
  void dependencies() {
    final storage = _MemStorage();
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
          token: 'day7-token',
          expiresAt: '2099-01-01T00:00:00Z',
          user: const AuthUserProfile(
            id: 'USR-DEMO-N',
            username: 'demo_north',
            displayName: '北區示範工安員',
            companyName: 'SafeSite Demo',
            contractorId: null,
            roleCode: 'SAFETY_OFFICER',
            roleName: '工安人員',
            primaryRegionId: 'NORTH',
            primaryRegionName: '北區',
            primarySiteId: 'SITE-FAB-X1',
            primarySiteName: '新竹示範工程',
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

    Get.put<MainShellController>(MainShellController(), permanent: true);
    Get.put<EsgController>(
      EsgController(_DummyEsgRepo(), authSession),
      permanent: true,
    );
    Get.put<QaController>(QaController(regRepo), permanent: true);
    Get.put<PhotosController>(
      PhotosController(
        LocalPhotoRepository(
          storage: storage,
          fileStorage: PhotoFileStorageService(),
          cloudUploadGateway: WorkerR2PhotoGateway(
            PhotoApiService(apiClient),
            demoAuth,
          ),
        ),
      ),
      permanent: true,
    );
    final contractorRepo = _DummyContractorRepo();
    Get.put<ContractorsController>(
      ContractorsController(contractorRepo),
      permanent: true,
    );
    Get.put<AttendanceController>(
      AttendanceController(_DummyAttendanceRepo(), contractorRepo, demoAuth),
      permanent: true,
    );
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'Day 7 QA lifecycle: re-enter from Home clears state, article detail Back preserves answer, and 重新查詢 resets cleanly',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final regRepo = _Day7MockRegulationRepo();
      await tester.pumpWidget(
        SafeSiteMobileApp(
          initialBinding: _Day7Binding(regRepo),
          initialRoute: AppRoutes.home,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Enter QA from Home: history is loaded, but input & answer MUST be empty (never auto-filled)
      await tester.tap(find.byKey(const Key('home_feature_entry_1')));
      await tester.pumpAndSettle();

      final qaCtrl = Get.find<QaController>();
      expect(qaCtrl.queryTextController.text, isEmpty);
      expect(qaCtrl.response.value, isNull);
      expect(qaCtrl.recentHistory.length, 1);
      expect(find.text('歷史查詢：施工架踏板縫隙最大幾公分？'), findsOneWidget);

      // 2. Run mandatory regression query「安全母索的立柱間隔多少至少一支？」
      await tester.tap(find.text('安全母索立柱間距規定'));
      await tester.pumpAndSettle();

      expect(find.text('1. 直接答案'), findsOneWidget);
      expect(find.text('主題：安全母索及墜落防護'), findsOneWidget);
      expect(find.text('對象：安全母索立柱（法規用語：錨錠點）'), findsOneWidget);
      expect(find.text('目的：設置間距'), findsOneWidget);
      expect(qaCtrl.response.value, isNotNull);

      // 3. Open official regulation full-article detail page and return -> MUST PRESERVE query & answer!
      final detailBtn = find.byKey(
        const Key('open_article_detail_N0060014-23'),
      );
      await tester.ensureVisible(detailBtn);
      await tester.tap(detailBtn);
      await tester.pumpAndSettle();

      expect(find.text('官方法規原文'), findsOneWidget);
      expect(find.text('開啟全國法規資料庫官方原文'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(qaCtrl.response.value, isNotNull);
      expect(qaCtrl.queryTextController.text, '安全母索的立柱間隔多少至少一支？');
      expect(find.text('1. 直接答案'), findsOneWidget);

      // 4. Tap explicit「重新查詢」button -> clears input, answer, and error while preserving history
      final newQueryBtn = find.byKey(const Key('qa_new_query_button'));
      await tester.ensureVisible(newQueryBtn);
      await tester.tap(newQueryBtn);
      await tester.pumpAndSettle();

      expect(qaCtrl.queryTextController.text, isEmpty);
      expect(qaCtrl.response.value, isNull);
      expect(qaCtrl.errorMessage.value, isNull);
      expect(qaCtrl.recentHistory.length, greaterThanOrEqualTo(2));

      // 5. Submit a new query, switch back to Home, then re-enter QA -> MUST clear previous input/answer/error!
      await tester.enterText(find.byType(TextField), '安全母索的立柱間隔多少至少一支？');
      await tester.tap(find.text('送出法規查詢'));
      await tester.pumpAndSettle();
      expect(qaCtrl.response.value, isNotNull);

      // Return to Home tab
      await tester.tap(find.text('首頁'));
      await tester.pumpAndSettle();

      // Re-enter QA from Home
      await tester.tap(find.byKey(const Key('home_feature_entry_1')));
      await tester.pumpAndSettle();

      expect(qaCtrl.queryTextController.text, isEmpty);
      expect(qaCtrl.response.value, isNull);
      expect(qaCtrl.errorMessage.value, isNull);
      expect(qaCtrl.activeQuery.value, isEmpty);
      // History is still intact, never auto-filled into input
      expect(qaCtrl.recentHistory.isNotEmpty, isTrue);
    },
  );

  testWidgets(
    'Day 7 NO_DIRECT_RULE guidance renders clearly without overflow on compact 320x568 viewport',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final regRepo = _Day7MockRegulationRepo();
      await tester.pumpWidget(
        SafeSiteMobileApp(
          initialBinding: _Day7Binding(regRepo),
          initialRoute: AppRoutes.home,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('法規快查'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '安全母索的立柱鋼管壁厚法規規定至少要幾公釐？');
      await tester.tap(find.text('送出法規查詢'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('qa_no_direct_rule_card')), findsOneWidget);
      expect(find.text('無直接明文規範'), findsOneWidget);
      expect(find.text('相關法規依據'), findsOneWidget);
      expect(find.text('業主／內部規範'), findsOneWidget);
      expect(find.text('一般安全建議'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
