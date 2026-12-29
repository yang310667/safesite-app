import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safesite_app/core/storage/local_storage_service.dart';
import 'package:safesite_app/data/models/regulation_qa_models.dart';
import 'package:safesite_app/data/repositories/regulation_repository.dart';
import 'package:safesite_app/modules/qa/qa_controller.dart';
import 'package:safesite_app/modules/qa/widgets/highlighted_legal_text.dart';

class _InMemoryStorage implements KeyValueStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> getString(String key) async => _data[key];

  @override
  Future<void> remove(String key) async => _data.remove(key);

  @override
  Future<void> setString(String key, String value) async => _data[key] = value;
}

class _FakeRegulationRepository implements RegulationRepository {
  final _InMemoryStorage _storage = _InMemoryStorage();
  bool shouldThrow = false;

  @override
  Future<WorkerHealthStatus> checkHealth() async {
    return const WorkerHealthStatus(
      isHealthy: true,
      service: 'safesite-regulation-worker',
      environment: 'production',
      llmConfigured: true,
      regulationsCount: 7,
      verifiedRequirementsCount: 23,
    );
  }

  @override
  Future<RegulationQueryResponse> queryRegulations({
    required String query,
    RegulationQueryMode mode = RegulationQueryMode.current,
    String? asOfDate,
  }) async {
    if (shouldThrow) {
      throw Exception('network error');
    }
    return RegulationQueryResponse.fromJson({
      'status': 'answered',
      'answer': '根據職業安全衛生設施規則第281條，從事高度二公尺以上的高處作業，應使勞工確實使用安全帶及安全帽。',
      'answerMode': 'LLM_SYNTHESIZED',
      'llmStatus': 'USED',
      'keyRequirements': [
        {
          'id': 'REQ-HARNESS-2M',
          'requirementItem': '高處作業使用安全帶、安全帽規定',
          'workType': '高處作業',
          'equipmentType': '全身背負式安全帶',
          'operator': '>=',
          'operatorLabel': '以上（≥）',
          'formattedValue': '2 公尺 以上',
          'regulationName': '職業安全衛生設施規則',
          'pcode': 'N0060009',
          'articleNo': '第 281 條',
          'officialUrl':
              'https://law.moj.gov.tw/LawClass/LawSingle.aspx?pcode=N0060009&flno=281',
        },
      ],
      'applicableConditions': ['高度二公尺以上之高處作業有墜落之虞者。'],
      'exceptions': ['經雇主採安全網等措施者，不在此限。'],
      'safetyNotes': ['作業前檢查安全帶及掛鉤完整性'],
      'citations': [
        {
          'articleId': 'N0060009-281',
          'pcode': 'N0060009',
          'regulationName': '職業安全衛生設施規則',
          'chapter': '第十一章 防護具',
          'articleNo': '第 281 條',
          'fullText':
              '雇主對於在高度二公尺以上之高處作業，勞工有墜落之虞者，應使勞工確實使用安全帶，但經雇主採安全網等措施者，不在此限。',
          'officialUrl':
              'https://law.moj.gov.tw/LawClass/LawSingle.aspx?pcode=N0060009&flno=281',
          'modifiedDate': '2026-06-30',
          'articleStatus': 'active',
          'effectiveStatus': 'EFFECTIVE',
        },
        {
          'articleId': 'N0060009-21-3',
          'pcode': 'N0060009',
          'regulationName': '職業安全衛生設施規則',
          'chapter': '第一節 工作場所',
          'articleNo': '第 21-3 條',
          'fullText': '雇主使勞工從事高風險作業前，應實施風險評估並留存紀錄或文件三年。',
          'officialUrl':
              'https://law.moj.gov.tw/LawClass/LawSingle.aspx?pcode=N0060009&flno=21-3',
          'modifiedDate': '2026-06-30',
          'articleEffectiveDate': '2027-01-01',
          'articleStatus': 'pending',
          'effectiveStatus': 'NOT_YET_EFFECTIVE',
        },
      ],
      'highlights': [
        {
          'articleId': 'N0060009-281',
          'text': '高度二公尺以上',
          'type': 'numeric',
          'reason': '法規安全數值與限制條件',
          'startOffset': 5,
          'endOffset': 12,
        },
      ],
      'verificationStatus': 'VERIFIED_WITH_LLM',
      'asOfDate': asOfDate ?? '2026-12-28',
      'queryMode': mode.apiValue,
      'responseTime': 420,
    });
  }

  @override
  Future<List<QaHistoryEntry>> loadHistory() async {
    final raw = await _storage.getString('hist');
    if (raw == null) return const [];
    return QaHistoryEntry.decodeList(raw);
  }

  @override
  Future<List<QaHistoryEntry>> addHistory(QaHistoryEntry entry) async {
    final list = List<QaHistoryEntry>.from(await loadHistory())
      ..insert(0, entry);
    await _storage.setString('hist', QaHistoryEntry.encodeList(list));
    return list;
  }

  @override
  Future<void> clearHistory() async {
    await _storage.remove('hist');
  }
}

void main() {
  test('RegulationCitation maps all effective status labels accurately', () {
    const active = RegulationCitation(
      articleId: '1',
      pcode: 'N0060009',
      regulationName: '職業安全衛生設施規則',
      chapter: '',
      articleNo: '第 281 條',
      fullText: '',
      officialUrl: '',
      articleEffectiveNote: '',
      articleStatus: 'active',
      effectiveStatus: 'EFFECTIVE',
      sourceType: 'NATIONAL_LAW',
    );
    const pending = RegulationCitation(
      articleId: '2',
      pcode: 'N0060009',
      regulationName: '職業安全衛生設施規則',
      chapter: '',
      articleNo: '第 21-3 條',
      fullText: '',
      officialUrl: '',
      articleEffectiveNote: '',
      articleStatus: 'pending',
      effectiveStatus: 'NOT_YET_EFFECTIVE',
      sourceType: 'NATIONAL_LAW',
    );
    const historical = RegulationCitation(
      articleId: '3',
      pcode: 'N0060009',
      regulationName: '職業安全衛生設施規則',
      chapter: '',
      articleNo: '第 57 條',
      fullText: '',
      officialUrl: '',
      articleEffectiveNote: '',
      articleStatus: 'historical',
      effectiveStatus: 'HISTORICAL',
      sourceType: 'NATIONAL_LAW',
    );
    const deleted = RegulationCitation(
      articleId: '4',
      pcode: 'N0060009',
      regulationName: '職業安全衛生設施規則',
      chapter: '',
      articleNo: '第 10 條',
      fullText: '',
      officialUrl: '',
      articleEffectiveNote: '',
      articleStatus: 'repealed',
      effectiveStatus: 'ABOLISHED',
      sourceType: 'NATIONAL_LAW',
    );

    expect(active.displayEffectiveStatus, '現行有效');
    expect(pending.displayEffectiveStatus, '尚未生效');
    expect(historical.displayEffectiveStatus, '歷史版本');
    expect(deleted.displayEffectiveStatus, '已刪除條文');
  });

  test(
    'QaController queries repository, stores history, and handles errors',
    () async {
      final repo = _FakeRegulationRepository();
      final controller = QaController(repo);
      controller.onInit();

      controller.queryTextController.text = '高處作業安全帶規定';
      await controller.submitQuery();

      expect(controller.response.value, isNotNull);
      expect(
        controller.response.value!.keyRequirements.first.formattedValue,
        '2 公尺 以上',
      );
      expect(controller.recentHistory.length, 1);
      expect(controller.errorMessage.value, isNull);

      repo.shouldThrow = true;
      await controller.retryLastQuery();
      expect(controller.errorMessage.value, isNotNull);

      await controller.clearHistory();
      expect(controller.recentHistory, isEmpty);
      controller.onClose();
    },
  );

  testWidgets('HighlightedLegalText renders backend & fallback highlights', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HighlightedLegalText(
            text: '雇主對於在高度二公尺以上之高處作業，應確實使用安全帶，但經雇主採安全網等措施者，不在此限。',
            userQuery: '高處作業 安全帶',
            highlights: [
              TextHighlightSpan(
                articleId: 'N0060009-281',
                text: '高度二公尺以上',
                type: 'numeric',
                reason: '數值',
                startOffset: 5,
                endOffset: 12,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(SelectableText), findsOneWidget);
  });
}
