import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/network/api_client.dart';
import '../../data/models/regulation_qa_models.dart';
import '../../data/repositories/regulation_repository.dart';
import 'widgets/highlighted_legal_text.dart';

class QuickQuestionPreset {
  final String label;
  final String query;
  final RegulationQueryMode mode;
  final String? asOfDate;

  const QuickQuestionPreset({
    required this.label,
    required this.query,
    this.mode = RegulationQueryMode.current,
    this.asOfDate,
  });
}

class QaController extends GetxController {
  final RegulationRepository _repository;

  QaController(this._repository);

  final TextEditingController queryTextController = TextEditingController();
  final FocusNode queryFocusNode = FocusNode();
  final ScrollController scrollController = ScrollController();

  final Rx<RegulationQueryMode> queryMode = RegulationQueryMode.current.obs;
  final RxString asOfDate = ''.obs;
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final Rxn<RegulationQueryResponse> response = Rxn<RegulationQueryResponse>();
  final RxString activeQuery = ''.obs;
  final RxList<QaHistoryEntry> recentHistory = <QaHistoryEntry>[].obs;
  final Rx<HighlightFilterMode> highlightFilterMode =
      HighlightFilterMode.all.obs;

  final Rxn<WorkerHealthStatus> healthStatus = Rxn<WorkerHealthStatus>();
  final RxBool isCheckingHealth = false.obs;

  static const List<QuickQuestionPreset> quickQuestions = [
    QuickQuestionPreset(label: '安全母索立柱間距規定', query: '安全母索的立柱間隔多少至少一支？'),
    QuickQuestionPreset(label: '高處作業安全帶高度規定', query: '高處作業幾公尺以上需要使用安全帶？'),
    QuickQuestionPreset(label: '什麼是 JSA 工作安全分析', query: '什麼是 JSA？工地要怎麼執行？'),
    QuickQuestionPreset(
      label: '半導體 Hook-up 安全重點',
      query: '半導體建廠 Hook-up 二次配作業有哪些安全管理重點？',
    ),
    QuickQuestionPreset(label: '吊鉤防滑舌片規定', query: '吊掛作業吊鉤防滑舌片有什麼法規規定？'),
    QuickQuestionPreset(
      label: '2027 危險作業事前通報',
      query: '2027 有哪些高風險作業需要事前通報？',
      mode: RegulationQueryMode.upcoming,
    ),
  ];

  @override
  void onInit() {
    super.onInit();
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    // Load history into recentHistory ONLY; never auto-fill input or answer.
    recentHistory.assignAll(await _repository.loadHistory());
    await checkBackendHealth();
  }

  /// Day 7: Called whenever the user enters QA fresh from Home or another tab.
  /// Clears previous input, answer, and error state while keeping recentHistory intact.
  void resetForFreshEntry() {
    queryFocusNode.unfocus();
    queryTextController.clear();
    response.value = null;
    errorMessage.value = null;
    activeQuery.value = '';
    queryMode.value = RegulationQueryMode.current;
    asOfDate.value = '';
    highlightFilterMode.value = HighlightFilterMode.all;
    if (scrollController.hasClients) {
      scrollController.jumpTo(0);
    }
  }

  /// Day 7: Explicit user-triggered "重新查詢" action to clear the screen and start fresh.
  void startNewQuery() {
    resetForFreshEntry();
    queryFocusNode.requestFocus();
  }

  Future<void> checkBackendHealth() async {
    isCheckingHealth.value = true;
    try {
      healthStatus.value = await _repository.checkHealth();
    } catch (_) {
      healthStatus.value = null;
    } finally {
      isCheckingHealth.value = false;
    }
  }

  void setQueryMode(RegulationQueryMode mode) {
    queryMode.value = mode;
    if (mode == RegulationQueryMode.asOfDate && asOfDate.value.isEmpty) {
      asOfDate.value = '2027-01-01';
    }
  }

  void setAsOfDate(DateTime date) {
    asOfDate.value = DateFormat('yyyy-MM-dd').format(date);
  }

  void setHighlightFilterMode(HighlightFilterMode mode) {
    highlightFilterMode.value = mode;
  }

  Future<void> selectQuickQuestion(QuickQuestionPreset preset) async {
    if (isLoading.value) return;
    queryTextController.text = preset.query;
    queryMode.value = preset.mode;
    if (preset.asOfDate != null) {
      asOfDate.value = preset.asOfDate!;
    } else if (preset.mode != RegulationQueryMode.asOfDate) {
      asOfDate.value = '';
    }
    await submitQuery();
  }

  Future<void> selectHistoryEntry(QaHistoryEntry entry) async {
    if (isLoading.value) return;
    queryTextController.text = entry.query;
    queryMode.value = RegulationQueryMode.fromApiValue(entry.queryMode);
    asOfDate.value = entry.asOfDate ?? '';
    await submitQuery();
  }

  Future<void> submitClarification(String optionText) async {
    if (isLoading.value) return;
    queryTextController.text = optionText;
    await submitQuery();
  }

  Future<void> submitQuery() async {
    if (isLoading.value) return;
    final trimmed = queryTextController.text.trim();
    if (trimmed.isEmpty) {
      errorMessage.value = '請先輸入想查詢的工安法規問題或現場情境。';
      return;
    }

    queryFocusNode.unfocus();
    isLoading.value = true;
    errorMessage.value = null;
    activeQuery.value = trimmed;
    if (scrollController.hasClients && scrollController.offset > 80) {
      scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }

    final effectiveDate =
        queryMode.value == RegulationQueryMode.asOfDate &&
            asOfDate.value.isNotEmpty
        ? asOfDate.value
        : null;

    try {
      final result = await _repository.queryRegulations(
        query: trimmed,
        mode: queryMode.value,
        asOfDate: effectiveDate,
      );
      response.value = result;

      final updatedHistory = await _repository.addHistory(
        QaHistoryEntry(
          query: trimmed,
          queryMode: queryMode.value.apiValue,
          asOfDate: effectiveDate,
          queriedAt: DateTime.now(),
        ),
      );
      recentHistory.assignAll(updatedHistory);
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = '法規查詢發生未預期錯誤，請稍後再試。';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> retryLastQuery() async {
    if (queryTextController.text.trim().isEmpty &&
        activeQuery.value.isNotEmpty) {
      queryTextController.text = activeQuery.value;
    }
    await submitQuery();
  }

  Future<void> clearHistory() async {
    await _repository.clearHistory();
    recentHistory.clear();
  }

  Future<void> openOfficialUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      Get.snackbar(
        '連結格式無效',
        '無法開啟此法規來源連結。',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      Get.snackbar(
        '無法開啟瀏覽器',
        '請手動前往 $url 查閱官方條文。',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  void onClose() {
    queryTextController.dispose();
    queryFocusNode.dispose();
    scrollController.dispose();
    super.onClose();
  }
}
