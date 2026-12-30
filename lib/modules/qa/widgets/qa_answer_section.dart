import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/regulation_qa_models.dart';
import 'highlighted_legal_text.dart';

/// Displays the live AI Regulation QA response in the exact 7-section order:
/// 1. 直接答案
/// 2. 重要數值
/// 3. 適用條件及例外
/// 4. 現場安全注意事項
/// 5. 法規名稱、條號及版本
/// 6. 官方法規原文（預設收合）
/// 7. 官方法規來源連結
class QaAnswerSection extends StatelessWidget {
  final RegulationQueryResponse response;
  final String userQuery;
  final HighlightFilterMode highlightFilterMode;
  final ValueChanged<HighlightFilterMode> onHighlightFilterChanged;
  final ValueChanged<String> onOpenOfficialUrl;
  final ValueChanged<String> onSelectClarification;
  final VoidCallback? onStartNewQuery;
  final ValueChanged<RegulationCitation>? onOpenArticleDetail;

  const QaAnswerSection({
    super.key,
    required this.response,
    required this.userQuery,
    required this.highlightFilterMode,
    required this.onHighlightFilterChanged,
    required this.onOpenOfficialUrl,
    required this.onSelectClarification,
    this.onStartNewQuery,
    this.onOpenArticleDetail,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 0. 明確標記資料來源類型（區分國家法規 / 工安專業知識庫 / 業主規範庫）
        _buildKnowledgeSourceBanner(),
        const SizedBox(height: 12),

        // 1. 直接答案
        _buildDirectAnswerCard(),
        const SizedBox(height: 12),

        // 1B. 工安專業知識庫結構化條目卡（8 項完整欄位）
        if (response.professionalKnowledgeEntries.isNotEmpty) ...[
          _buildProfessionalKnowledgeSection(),
          const SizedBox(height: 12),
        ],

        // Clarification options if backend asks to narrow down
        if (response.clarificationOptions.isNotEmpty) ...[
          _buildClarificationCard(),
          const SizedBox(height: 12),
        ],

        // 2. 重要數值
        if (response.keyRequirements.isNotEmpty) ...[
          _buildKeyRequirementsSection(),
          const SizedBox(height: 12),
        ],

        // 3. 適用條件及例外
        if (response.applicableConditions.isNotEmpty ||
            response.exceptions.isNotEmpty) ...[
          _buildConditionsAndExceptionsSection(),
          const SizedBox(height: 12),
        ],

        // 4. 現場安全注意事項
        if (response.safetyNotes.isNotEmpty) ...[
          _buildSafetyNotesSection(),
          const SizedBox(height: 12),
        ],

        // 5. 法規名稱、條號及版本
        if (response.citations.isNotEmpty) ...[
          _buildRegulationMetadataSection(),
          const SizedBox(height: 12),
        ],

        // 6. 官方法規原文（預設收合）
        if (response.citations.isNotEmpty) ...[
          _buildOfficialVerbatimSection(),
          const SizedBox(height: 12),
        ],

        // 7. 官方法規來源連結（僅法規知識庫或含官方引用時顯示）
        if (response.citations.isNotEmpty || !response.isProfessionalKb)
          _buildOfficialLinksSection(),
      ],
    );
  }

  Widget _buildKnowledgeSourceBanner() {
    final bool isProf = response.isProfessionalKb;
    final bool isOwner = response.isOwnerStandard;
    final Color accent = isProf
        ? const Color(0xFF4338CA)
        : isOwner
        ? AppColors.warning
        : AppColors.primary;
    final Color bg = isProf
        ? const Color(0xFFEEF2FF)
        : isOwner
        ? AppColors.warningBg
        : AppColors.primarySurface;
    final Color border = isProf
        ? const Color(0xFFC7D2FE)
        : isOwner
        ? AppColors.warningBorder
        : AppColors.primaryBorder;
    final IconData icon = isProf
        ? Icons.auto_stories_rounded
        : isOwner
        ? Icons.lock_outline_rounded
        : Icons.gavel_rounded;

    return Container(
      key: const Key('qa_source_type_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '資料來源類型：${response.knowledgeSourceLabel}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          if (response.legalVsAdvisoryNotice.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              response.legalVsAdvisoryNotice,
              style: const TextStyle(
                fontSize: 12,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProfessionalKnowledgeSection() {
    const Color pkbAccent = Color(0xFF4338CA);
    return SectionCard(
      key: const Key('qa_professional_kb_card'),
      title: '工安專業知識條目明細（非國家法條）',
      icon: Icons.auto_stories_rounded,
      accentColor: pkbAccent,
      child: Column(
        children: response.professionalKnowledgeEntries.map((entry) {
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${entry.zhName}（${entry.id}）',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.enName,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: pkbAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: entry.reviewStatusLabel,
                      tone: entry.isHumanVerified
                          ? BadgeTone.success
                          : BadgeTone.warning,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge(
                      label: '資料類型：${entry.dataTypeLabel}',
                      tone: BadgeTone.info,
                      compact: true,
                    ),
                    if (entry.abbreviations.isNotEmpty)
                      StatusBadge(
                        label: '縮寫：${entry.abbreviations.join(' / ')}',
                        tone: BadgeTone.primary,
                        compact: true,
                      ),
                    if (entry.synonyms.isNotEmpty)
                      StatusBadge(
                        label: '同義詞：${entry.synonyms.take(3).join('、')}',
                        tone: BadgeTone.neutral,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '簡明定義：${entry.definition}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '工地應用情境：${entry.siteApplication}',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.55,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '參考來源：${entry.referenceSource}（版本：${entry.referenceVersion}）',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                if (entry.relatedLawNote.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.warningBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.warningBorder),
                    ),
                    child: Text(
                      '法律義務區分：${entry.relatedLawNote}',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDirectAnswerCard() {
    final modeLabel = RegulationQueryMode.fromApiValue(
      response.queryMode,
    ).label;
    final metaParts = <String>[
      '查詢模式：$modeLabel',
      if (response.asOfDate != null && response.asOfDate!.isNotEmpty)
        '基準日 ${response.asOfDate}',
      if (response.responseTime != null && response.responseTime! > 0)
        '回應 ${response.responseTime} ms',
    ];

    final intent = response.intentAnalysis;
    final guidance = response.noDirectRuleGuidance;
    final isNoDirectRule = response.isNoDirectRule;

    return SectionCard(
      title: '1. 直接答案',
      icon: isNoDirectRule
          ? Icons.info_outline_rounded
          : Icons.verified_rounded,
      accentColor: isNoDirectRule ? AppColors.warning : AppColors.primary,
      trailing: StatusBadge(
        label: isNoDirectRule
            ? '無直接明文規範'
            : (response.verificationStatus.contains('VERIFIED') ||
                  response.verificationStatus == 'PASSED')
            ? '法規核對完成'
            : response.status == 'error'
            ? '查詢異常'
            : '法規回覆',
        tone: isNoDirectRule
            ? BadgeTone.warning
            : response.status == 'error'
            ? BadgeTone.danger
            : BadgeTone.primary,
        compact: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (intent != null &&
              (intent.topic.isNotEmpty ||
                  (intent.targetObject != null &&
                      intent.targetObject!.isNotEmpty))) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (intent.topic.isNotEmpty)
                  StatusBadge(
                    label: '主題：${intent.topic}',
                    tone: BadgeTone.primary,
                    compact: true,
                  ),
                if (intent.targetObject != null &&
                    intent.targetObject!.isNotEmpty)
                  StatusBadge(
                    label: '對象：${intent.targetObject}',
                    tone: BadgeTone.info,
                    compact: true,
                  ),
                if (intent.queryPurpose.isNotEmpty)
                  StatusBadge(
                    label: '目的：${intent.queryPurpose}',
                    tone: BadgeTone.warning,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (guidance != null) ...[
            Container(
              key: const Key('qa_no_direct_rule_card'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warningBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.warningBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '目前未找到直接數值或明文規範（已阻斷推論）',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (guidance.missingDetail.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      guidance.missingDetail,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                  if (guidance.relatedRegulationNote.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildGuidanceRow(
                      '相關法規依據',
                      guidance.relatedRegulationNote,
                      AppColors.primary,
                    ),
                  ],
                  if (guidance.ownerSpecNote.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildGuidanceRow(
                      '業主／內部規範',
                      guidance.ownerSpecNote,
                      AppColors.info,
                    ),
                  ],
                  if (guidance.generalSafetyAdvice.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildGuidanceRow(
                      '一般安全建議',
                      guidance.generalSafetyAdvice,
                      AppColors.warning,
                    ),
                  ],
                  if (guidance.clarificationPrompt.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      guidance.clarificationPrompt,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ] else
            HighlightedLegalText(
              text: response.answer.isNotEmpty
                  ? response.answer
                  : '後端未回傳摘要文字，請查閱下方引用的官方法規條文。',
              userQuery: userQuery,
              filterMode: highlightFilterMode,
              baseStyle: const TextStyle(
                fontSize: 15,
                height: 1.75,
                letterSpacing: 0.15,
                color: AppColors.textPrimary,
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: metaParts
                .map(
                  (m) => StatusBadge(
                    label: m,
                    tone: BadgeTone.neutral,
                    compact: true,
                  ),
                )
                .toList(),
          ),
          if (response.verificationNotes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              response.verificationNotes.first,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
          if (onStartNewQuery != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onStartNewQuery,
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const Text('清空並重新查詢'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGuidanceRow(String tag, String text, Color accent) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            tag,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClarificationCard() {
    return SectionCard(
      title: '需要進一步釐清情境',
      icon: Icons.help_outline_rounded,
      accentColor: AppColors.warning,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: response.clarificationOptions.map((option) {
          return ActionChip(
            label: Text(option),
            onPressed: () => onSelectClarification(option),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildKeyRequirementsSection() {
    return SectionCard(
      title: '2. 重要數值與法定門檻',
      icon: Icons.straighten_rounded,
      accentColor: AppColors.warning,
      child: Column(
        children: response.keyRequirements.map((req) {
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        req.requirementItem,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (req.operatorLabel.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: req.operatorLabel,
                        tone: BadgeTone.warning,
                        compact: true,
                      ),
                    ],
                  ],
                ),
                if (req.formattedValue.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.hlNumericBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.hlNumericBorder),
                    ),
                    child: Text(
                      req.formattedValue,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.hlNumericText,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (req.workType.isNotEmpty)
                      StatusBadge(
                        label: '作業：${req.workType}',
                        tone: BadgeTone.primary,
                        compact: true,
                      ),
                    if (req.equipmentType.isNotEmpty)
                      StatusBadge(
                        label: '設備：${req.equipmentType}',
                        tone: BadgeTone.neutral,
                        compact: true,
                      ),
                    if (req.regulationName.isNotEmpty)
                      StatusBadge(
                        label: '${req.regulationName} ${req.articleNo}',
                        tone: BadgeTone.info,
                        compact: true,
                      ),
                  ],
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildConditionsAndExceptionsSection() {
    return SectionCard(
      title: '3. 適用條件及例外',
      icon: Icons.rule_rounded,
      accentColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (response.applicableConditions.isNotEmpty) ...[
            const Text(
              '適用條件',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            ...response.applicableConditions.map(
              (cond) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(8),
                  border: const Border(
                    left: BorderSide(color: AppColors.primary, width: 3),
                  ),
                ),
                child: HighlightedLegalText(
                  text: cond,
                  userQuery: userQuery,
                  filterMode: highlightFilterMode,
                  baseStyle: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
          if (response.exceptions.isNotEmpty) ...[
            if (response.applicableConditions.isNotEmpty)
              const SizedBox(height: 6),
            const Text(
              '例外與但書',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(height: 6),
            ...response.exceptions.map(
              (ex) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(8),
                  border: const Border(
                    left: BorderSide(color: AppColors.warning, width: 3),
                  ),
                ),
                child: HighlightedLegalText(
                  text: ex,
                  userQuery: userQuery,
                  filterMode: highlightFilterMode,
                  baseStyle: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSafetyNotesSection() {
    return SectionCard(
      title: '4. 現場安全注意事項',
      icon: Icons.health_and_safety_rounded,
      accentColor: AppColors.danger,
      child: Column(
        children: response.safetyNotes.map((note) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    note,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRegulationMetadataSection() {
    return SectionCard(
      title: '5. 法規名稱、條號及版本狀態',
      icon: Icons.gavel_rounded,
      accentColor: AppColors.navy,
      child: Column(
        children: response.citations.map((c) {
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        '${c.regulationName} ${c.articleNo}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: c.displayEffectiveStatus,
                      tone: c.statusBadgeTone,
                      compact: true,
                    ),
                  ],
                ),
                if (c.chapter.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    c.chapter,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  c.versionSummary,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                if (c.articleEffectiveNote.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    c.articleEffectiveNote,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.warning,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (onOpenArticleDetail != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      key: Key('open_article_detail_${c.articleId}'),
                      onPressed: () => onOpenArticleDetail!(c),
                      icon: const Icon(Icons.article_outlined, size: 16),
                      label: const Text('查看完整條文'),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOfficialVerbatimSection() {
    return SectionCard(
      title: '6. 官方法規原文（預設收合）',
      icon: Icons.menu_book_rounded,
      accentColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: HighlightFilterMode.values.map((mode) {
                final selected = mode == highlightFilterMode;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(mode.label),
                    selected: selected,
                    onSelected: (_) => onHighlightFilterChanged(mode),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          const HighlightLegendBar(),
          const SizedBox(height: 10),
          ...response.citations.map((citation) {
            final articleHighlights = response.highlightsForArticle(
              citation.articleId,
            );
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Theme(
                data: ThemeData(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: false,
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 2,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  title: Text(
                    '${citation.regulationName} ${citation.articleNo}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Row(
                    children: [
                      StatusBadge(
                        label: citation.displayEffectiveStatus,
                        tone: citation.statusBadgeTone,
                        compact: true,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '點擊展開完整官方法規原文',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: HighlightedLegalText(
                        text: citation.fullText,
                        highlights: articleHighlights,
                        userQuery: userQuery,
                        filterMode: highlightFilterMode,
                        baseStyle: const TextStyle(
                          fontSize: 14,
                          height: 1.78,
                          letterSpacing: 0.15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOfficialLinksSection() {
    final uniqueCitationLinks = <String, RegulationCitation>{};
    for (final c in response.citations) {
      if (c.officialUrl.isNotEmpty) {
        uniqueCitationLinks[c.officialUrl] = c;
      }
    }

    return SectionCard(
      title: '7. 官方法規來源連結',
      icon: Icons.open_in_new_rounded,
      accentColor: AppColors.info,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (uniqueCitationLinks.isEmpty)
            InkWell(
              onTap: () => onOpenOfficialUrl('https://law.moj.gov.tw/'),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  '全國法規資料庫官網 (https://law.moj.gov.tw/)',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.info,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            )
          else
            ...uniqueCitationLinks.values.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => onOpenOfficialUrl(c.officialUrl),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.infoBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.link_rounded,
                          size: 18,
                          color: AppColors.info,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.regulationName} ${c.articleNo}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.info,
                                ),
                              ),
                              Text(
                                c.officialUrl,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.open_in_new_rounded,
                          size: 16,
                          color: AppColors.info,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (response.attachments.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              '官方附表 PDF',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            ...response.attachments.map(
              (att) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: () => onOpenOfficialUrl(att.officialUrl),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${att.articleNo} ${att.title}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.open_in_new_rounded,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            response.disclaimer,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.45,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
