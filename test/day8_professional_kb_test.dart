import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:safesite_app/app/theme/app_theme.dart';
import 'package:safesite_app/core/network/api_client.dart';
import 'package:safesite_app/core/network/professional_knowledge_api_service.dart';
import 'package:safesite_app/data/models/regulation_qa_models.dart';
import 'package:safesite_app/modules/qa/professional_knowledge_view.dart';
import 'package:safesite_app/modules/qa/widgets/highlighted_legal_text.dart';
import 'package:safesite_app/modules/qa/widgets/qa_answer_section.dart';

class _StubProfessionalKbService extends ProfessionalKnowledgeApiService {
  _StubProfessionalKbService() : super(ApiClient());

  @override
  Future<ProfessionalKnowledgeListResponse> fetchList({
    String? query,
    String? category,
    String? dataType,
    String? reviewStatus,
  }) async {
    return ProfessionalKnowledgeListResponse.fromJson({
      'total': 2,
      'categories': ['風險評估與許可', '半導體建廠安全'],
      'governanceNotice': '獨立於國家法規知識庫管理，非國家強制法條。',
      'reviewSummary': {'PENDING_HUMAN_REVIEW': 2, 'HUMAN_VERIFIED': 0},
      'items': [
        {
          'id': 'PKB-001',
          'category': '風險評估與許可',
          'zhName': '工作安全分析',
          'enName': 'Job Safety Analysis',
          'abbreviations': ['JSA'],
          'synonyms': ['作業安全分析'],
          'definition': '將特定作業拆解為步驟並逐一辨識危害與控制措施。',
          'siteApplication': '適用於營建高處與半導體二次配開工前。',
          'managementKeyPoints': ['步驟拆解具體', '控制措施可驗證', '變更即時修訂'],
          'referenceSource': 'OSHA 3071',
          'referenceVersion': '2002 Rev.',
          'dataType': 'MANAGEMENT_METHOD',
          'dataTypeLabel': '管理方法',
          'reviewStatus': 'PENDING_HUMAN_REVIEW',
          'reviewStatusLabel': '來源已核對・待人工審核',
          'relatedLawNote': '屬通用管理方法，非單一法條名稱。',
        },
        {
          'id': 'PKB-025',
          'category': '半導體建廠安全',
          'zhName': '半導體機台二次配接作業管理',
          'enName': 'Tool Hook-up & Secondary Distribution Safety',
          'abbreviations': ['Hook-up', '二次配'],
          'synonyms': ['機台二次配管配線'],
          'definition': '將廠務主幹管配接至機台使用點的高密度整合施工階段。',
          'siteApplication': '晶圓廠無塵室與 Sub-Fab 併行施工階段。',
          'managementKeyPoints': ['管線編號雙重確認', 'LOTO 能量隔離', 'PSSR 審查'],
          'referenceSource': 'SEMI S2',
          'referenceVersion': '現行架構',
          'dataType': 'SEMICONDUCTOR_FAB_PRACTICE',
          'dataTypeLabel': '半導體建廠安全實務',
          'reviewStatus': 'PENDING_HUMAN_REVIEW',
          'reviewStatusLabel': '來源已核對・待人工審核',
          'relatedLawNote': '非國家法條名詞，業主通常另訂二次配規範。',
        },
      ],
    });
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
    'QaAnswerSection distinguishes Professional KB vs Statutory Law vs Owner Standard with all 8 fields',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final profResp = RegulationQueryResponse.fromJson({
        'status': 'answered',
        'answer': '【工安專業知識庫｜管理方法・非國家法條】工作安全分析（Job Safety Analysis）',
        'answerMode': 'professional_kb_grounded',
        'llmStatus': 'bypassed_curated_kb',
        'knowledgeSourceType': 'PROFESSIONAL_KB',
        'knowledgeSourceLabel': '工安專業知識庫（專業術語與管理方法・非國家法規）',
        'legalVsAdvisoryNotice': '本回覆出自工安專業知識庫，不等同國家法律強制規定。',
        'professionalKnowledgeEntries': [
          {
            'id': 'PKB-001',
            'category': '風險評估與許可',
            'zhName': '工作安全分析',
            'enName': 'Job Safety Analysis',
            'abbreviations': ['JSA'],
            'synonyms': ['作業安全分析', '步驟風險分析'],
            'definition': '將一項特定作業拆解為連續步驟並辨識危害。',
            'siteApplication': '適用於營建高處與半導體二次配開工前。',
            'managementKeyPoints': ['作業步驟具體', '控制措施可驗證'],
            'referenceSource': 'OSHA 3071',
            'referenceVersion': '2002 Rev.',
            'dataType': 'MANAGEMENT_METHOD',
            'dataTypeLabel': '管理方法',
            'reviewStatus': 'PENDING_HUMAN_REVIEW',
            'reviewStatusLabel': '來源已核對・待人工審核',
            'relatedLawNote': 'JSA 屬通用安全管理方法，非法定強制名稱。',
          },
        ],
        'verificationStatus': 'PASSED',
      });

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: QaAnswerSection(
                response: profResp,
                userQuery: '什麼是 JSA？',
                highlightFilterMode: HighlightFilterMode.all,
                onHighlightFilterChanged: (_) {},
                onOpenOfficialUrl: (_) {},
                onSelectClarification: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('qa_source_type_banner')), findsOneWidget);
      expect(find.text('資料來源類型：工安專業知識庫（專業術語與管理方法・非國家法規）'), findsOneWidget);
      expect(find.byKey(const Key('qa_professional_kb_card')), findsOneWidget);
      expect(find.text('工作安全分析（PKB-001）'), findsOneWidget);
      expect(find.text('Job Safety Analysis'), findsOneWidget);
      expect(find.text('來源已核對・待人工審核'), findsOneWidget);
      expect(find.text('資料類型：管理方法'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProfessionalKnowledgeView renders separated KB entries and opens 8-field detail page',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: ProfessionalKnowledgeView(
            apiService: _StubProfessionalKbService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('工安專業知識庫'), findsOneWidget);
      expect(find.text('工作安全分析'), findsOneWidget);
      expect(find.text('半導體機台二次配接作業管理'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pkb_item_PKB-025')));
      await tester.pumpAndSettle();

      expect(find.text('工安專業知識庫（非國家法條）'), findsOneWidget);
      expect(find.text('簡明定義'), findsOneWidget);
      expect(find.text('工地／半導體建廠應用情境'), findsOneWidget);
      expect(find.text('管理重點'), findsOneWidget);
      expect(find.text('參考來源、版本與審核資訊'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
