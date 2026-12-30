import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/regulation_qa_models.dart';
import 'widgets/highlighted_legal_text.dart';

/// Day 7: Dedicated full-article detail page opened from QA citations.
/// Pushing this route via Navigator/Get.to keeps the QA tab mounted underneath,
/// so pressing Back preserves the current query, answer, and highlights intact.
class RegulationArticleDetailView extends StatelessWidget {
  final RegulationCitation citation;
  final List<TextHighlightSpan> highlights;
  final String userQuery;
  final HighlightFilterMode highlightFilterMode;
  final ValueChanged<String> onOpenOfficialUrl;

  const RegulationArticleDetailView({
    super.key,
    required this.citation,
    required this.highlights,
    required this.userQuery,
    required this.highlightFilterMode,
    required this.onOpenOfficialUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${citation.regulationName} ${citation.articleNo}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionCard(
                accentColor: AppColors.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '${citation.regulationName} ${citation.articleNo}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(
                          label: citation.displayEffectiveStatus,
                          tone: citation.statusBadgeTone,
                        ),
                      ],
                    ),
                    if (citation.chapter.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        citation.chapter,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      citation.versionSummary,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (citation.articleEffectiveNote.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        citation.articleEffectiveNote,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: '官方法規原文',
                icon: Icons.menu_book_rounded,
                accentColor: AppColors.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HighlightLegendBar(),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: HighlightedLegalText(
                        text: citation.fullText,
                        highlights: highlights,
                        userQuery: userQuery,
                        filterMode: highlightFilterMode,
                        baseStyle: const TextStyle(
                          fontSize: 15,
                          height: 1.85,
                          letterSpacing: 0.15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (citation.officialUrl.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => onOpenOfficialUrl(citation.officialUrl),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('開啟全國法規資料庫官方原文'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
