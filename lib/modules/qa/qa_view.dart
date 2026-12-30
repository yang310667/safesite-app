import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../core/config/app_config.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/regulation_qa_models.dart';
import 'professional_knowledge_view.dart';
import 'qa_controller.dart';
import 'regulation_article_detail_view.dart';
import 'widgets/qa_answer_section.dart';

class QaView extends GetView<QaController> {
  const QaView({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('AI 工安法規快查'),
          actions: [
            IconButton(
              key: const Key('open_professional_kb_btn'),
              tooltip: '工安專業知識庫',
              icon: const Icon(Icons.auto_stories_rounded),
              onPressed: () {
                Get.to<dynamic>(
                  () => ProfessionalKnowledgeView(
                    onAskTermInQa: (q) {
                      controller.queryTextController.text = q;
                      controller.submitQuery();
                    },
                  ),
                );
              },
            ),
            Obx(() {
              final health = controller.healthStatus.value;
              final checking = controller.isCheckingHealth.value;
              final isOnline = health?.isHealthy == true;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: InkWell(
                  onTap: checking ? null : controller.checkBackendHealth,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isOnline
                          ? AppColors.primary.withValues(alpha: 0.28)
                          : Colors.white12,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isOnline
                            ? AppColors.primaryLight
                            : Colors.white30,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isOnline
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_off_rounded,
                          size: 14,
                          color: isOnline
                              ? const Color(0xFF5EEAD4)
                              : const Color(0xFFFDE68A),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          checking
                              ? '連線中'
                              : isOnline
                              ? '即時 API (${health!.regulationsCount} 部)'
                              : '檢查連線',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            controller: controller.scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildQueryInputCard(context),
                Obx(() {
                  if (controller.isLoading.value) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _buildLoadingCard(),
                    );
                  }
                  final err = controller.errorMessage.value;
                  if (err != null) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _buildErrorCard(err),
                    );
                  }
                  final resp = controller.response.value;
                  if (resp != null) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: QaAnswerSection(
                        response: resp,
                        userQuery: controller.activeQuery.value,
                        highlightFilterMode:
                            controller.highlightFilterMode.value,
                        onHighlightFilterChanged:
                            controller.setHighlightFilterMode,
                        onOpenOfficialUrl: controller.openOfficialUrl,
                        onSelectClarification: controller.submitClarification,
                        onStartNewQuery: controller.startNewQuery,
                        onOpenArticleDetail: (citation) {
                          Get.to<dynamic>(
                            () => RegulationArticleDetailView(
                              citation: citation,
                              highlights: resp.highlightsForArticle(
                                citation.articleId,
                              ),
                              userQuery: controller.activeQuery.value,
                              highlightFilterMode:
                                  controller.highlightFilterMode.value,
                              onOpenOfficialUrl: controller.openOfficialUrl,
                            ),
                          );
                        },
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                }),
                const SizedBox(height: 12),
                _buildQuickQuestionsCard(),
                Obx(() {
                  final isIdle =
                      !controller.isLoading.value &&
                      controller.errorMessage.value == null &&
                      controller.response.value == null;
                  if (!isIdle) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _buildIntroCard(),
                  );
                }),
                const SizedBox(height: 12),
                _buildRecentHistoryCard(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQueryInputCard(BuildContext context) {
    return SectionCard(
      accentColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.gavel_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  '輸入現場工安情境或法規問題',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              StatusBadge(
                label: AppConfig.environmentLabel,
                tone: BadgeTone.neutral,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller.queryTextController,
            focusNode: controller.queryFocusNode,
            minLines: 1,
            maxLines: 3,
            maxLength: 300,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => controller.submitQuery(),
            decoration: InputDecoration(
              hintText: '輸入點什麼吧',
              counterText: '',
              suffixIcon: IconButton(
                tooltip: '清除輸入',
                icon: const Icon(Icons.clear_rounded, size: 20),
                onPressed: () {
                  controller.queryTextController.clear();
                  controller.errorMessage.value = null;
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Obx(() {
            final currentMode = controller.queryMode.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: RegulationQueryMode.values.map((mode) {
                    final selected = mode == currentMode;
                    return ChoiceChip(
                      label: Text(mode.label),
                      selected: selected,
                      selectedColor:
                          mode == RegulationQueryMode.upcoming ||
                              mode == RegulationQueryMode.asOfDate
                          ? AppColors.warningBg
                          : AppColors.primarySurface,
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? (mode == RegulationQueryMode.upcoming ||
                                      mode == RegulationQueryMode.asOfDate
                                  ? AppColors.warning
                                  : AppColors.primary)
                            : AppColors.textSecondary,
                      ),
                      onSelected: (_) => controller.setQueryMode(mode),
                    );
                  }).toList(),
                ),
                if (currentMode == RegulationQueryMode.asOfDate) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => _pickAsOfDate(context),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.warningBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '查詢基準日：${controller.asOfDate.value.isEmpty ? "請選擇日期" : controller.asOfDate.value}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const Text(
                            '變更日期',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          }),
          const SizedBox(height: 12),
          Obx(() {
            final hasResultOrError =
                controller.response.value != null ||
                controller.errorMessage.value != null ||
                controller.activeQuery.value.isNotEmpty;
            return Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: controller.isLoading.value
                        ? null
                        : controller.submitQuery,
                    icon: controller.isLoading.value
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.search_rounded),
                    label: Text(
                      controller.isLoading.value ? '正在查詢官方法規...' : '送出法規查詢',
                    ),
                  ),
                ),
                if (hasResultOrError && !controller.isLoading.value) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    key: const Key('qa_new_query_button'),
                    onPressed: controller.startNewQuery,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('重新查詢'),
                  ),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }

  Future<void> _pickAsOfDate(BuildContext context) async {
    final initial =
        DateTime.tryParse(controller.asOfDate.value) ?? DateTime(2027, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2030, 12, 31),
      helpText: '選擇法規查詢基準日期',
    );
    if (picked != null) {
      controller.setAsOfDate(picked);
    }
  }

  Widget _buildQuickQuestionsCard() {
    return SectionCard(
      title: '常見現場快查',
      icon: Icons.bolt_rounded,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: QaController.quickQuestions.map((preset) {
          final is2027 = preset.mode != RegulationQueryMode.current;
          return ActionChip(
            avatar: Icon(
              is2027 ? Icons.new_releases_outlined : Icons.help_outline_rounded,
              size: 16,
              color: is2027 ? AppColors.warning : AppColors.primary,
            ),
            label: Text(preset.label, style: const TextStyle(fontSize: 12.5)),
            backgroundColor: is2027
                ? AppColors.warningBg
                : AppColors.surfaceSubtle,
            side: BorderSide(
              color: is2027 ? AppColors.warningBorder : AppColors.border,
            ),
            onPressed: () => controller.selectQuickQuestion(preset),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLoadingCard() {
    return SectionCard(
      accentColor: AppColors.primary,
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 14),
            Text(
              '正在連線 SafeSite Cloudflare Worker RAG 引擎...',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6),
            Text(
              '系統正比對全國法規資料庫條文、數值門檻與 2027 施行版本，請稍候。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return SectionCard(
      title: '查詢失敗',
      icon: Icons.error_outline_rounded,
      accentColor: AppColors.danger,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.danger,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: controller.retryLastQuery,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('重試此次查詢'),
              ),
              OutlinedButton.icon(
                onPressed: controller.startNewQuery,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('重新查詢'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIntroCard() {
    return SectionCard(
      title: '真實串接 SafeSite 法規問答後端',
      icon: Icons.verified_user_outlined,
      accentColor: AppColors.primary,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '本模組直接沿用 SafeSite 既有 Cloudflare Workers RAG API，查詢結果將依序呈現直接答案、重要法定數值、適用條件與例外、現場安全注意事項、法規版本狀態及官方法規原文。',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusBadge(
                label: '現行有效',
                tone: BadgeTone.success,
                compact: true,
              ),
              StatusBadge(
                label: '尚未生效',
                tone: BadgeTone.warning,
                compact: true,
              ),
              StatusBadge(label: '歷史版本', tone: BadgeTone.info, compact: true),
              StatusBadge(
                label: '已刪除條文',
                tone: BadgeTone.danger,
                compact: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentHistoryCard(BuildContext context) {
    return Obx(() {
      if (controller.recentHistory.isEmpty) {
        return const SizedBox.shrink();
      }
      return SectionCard(
        title: '近期查詢紀錄',
        icon: Icons.history_rounded,
        trailing: TextButton.icon(
          onPressed: () => _confirmClearHistory(context),
          icon: const Icon(Icons.delete_outline_rounded, size: 16),
          label: const Text('清除'),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            visualDensity: VisualDensity.compact,
          ),
        ),
        child: Column(
          children: controller.recentHistory.map((entry) {
            final modeLabel = RegulationQueryMode.fromApiValue(
              entry.queryMode,
            ).label;
            return InkWell(
              onTap: () => controller.selectHistoryEntry(entry),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.north_west_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.query,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.asOfDate != null && entry.asOfDate!.isNotEmpty
                                ? '$modeLabel · 基準日 ${entry.asOfDate}'
                                : modeLabel,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      );
    });
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清除近期查詢紀錄'),
        content: const Text('確定要清除所有本機儲存的近期法規查詢紀錄嗎？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('清除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.clearHistory();
    }
  }
}
