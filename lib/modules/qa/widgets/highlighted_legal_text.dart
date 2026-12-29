import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../data/models/regulation_qa_models.dart';

enum HighlightFilterMode {
  all('全部標記'),
  keyword('關鍵字'),
  numeric('法定數值'),
  important('義務與例外'),
  plain('純文字');

  final String label;
  const HighlightFilterMode(this.label);
}

/// Renders official legal text or answers with SafeSite smart highlighting:
/// - user query keywords
/// - statutory numbers, units, comparison thresholds, retention years, training hours
/// - mandatory requirements (obligation/prohibition) and exceptions
class HighlightedLegalText extends StatelessWidget {
  final String text;
  final List<TextHighlightSpan> highlights;
  final HighlightFilterMode filterMode;
  final String userQuery;
  final bool enableClientFallback;
  final TextStyle? baseStyle;

  const HighlightedLegalText({
    super.key,
    required this.text,
    this.highlights = const [],
    this.filterMode = HighlightFilterMode.all,
    this.userQuery = '',
    this.enableClientFallback = true,
    this.baseStyle,
  });

  static const Set<String> _importantTypes = {
    'obligation',
    'prohibition',
    'condition',
    'exception',
  };

  @override
  Widget build(BuildContext context) {
    final defaultStyle =
        baseStyle ??
        const TextStyle(
          fontSize: 14,
          height: 1.72,
          color: AppColors.textPrimary,
        );

    if (text.isEmpty || filterMode == HighlightFilterMode.plain) {
      return SelectableText(text, style: defaultStyle);
    }

    final resolvedSpans = _resolveSpans();
    if (resolvedSpans.isEmpty) {
      return SelectableText(text, style: defaultStyle);
    }

    final children = <InlineSpan>[];
    var cursor = 0;

    for (final span in resolvedSpans) {
      if (span.startOffset < cursor) continue;
      if (span.startOffset > cursor) {
        children.add(
          TextSpan(
            text: text.substring(cursor, span.startOffset),
            style: defaultStyle,
          ),
        );
      }
      children.add(
        TextSpan(
          text: text.substring(span.startOffset, span.endOffset),
          style: _styleForType(span.type, defaultStyle),
        ),
      );
      cursor = span.endOffset;
    }

    if (cursor < text.length) {
      children.add(TextSpan(text: text.substring(cursor), style: defaultStyle));
    }

    return SelectableText.rich(TextSpan(children: children));
  }

  List<TextHighlightSpan> _resolveSpans() {
    final validBackend = highlights.where((h) {
      return h.startOffset >= 0 &&
          h.endOffset > h.startOffset &&
          h.endOffset <= text.length &&
          text.substring(h.startOffset, h.endOffset) == h.text;
    }).toList();

    final combined = <TextHighlightSpan>[...validBackend];
    if (enableClientFallback) {
      combined.addAll(_buildSmartFallbackSpans(text, userQuery));
    }

    final filtered = combined.where((span) {
      return switch (filterMode) {
        HighlightFilterMode.all => true,
        HighlightFilterMode.keyword => span.type == 'keyword',
        HighlightFilterMode.numeric => span.type == 'numeric',
        HighlightFilterMode.important => _importantTypes.contains(span.type),
        HighlightFilterMode.plain => false,
      };
    }).toList();

    // Prioritize backend spans and longer specific spans when starting at same offset.
    filtered.sort((a, b) {
      final byStart = a.startOffset.compareTo(b.startOffset);
      if (byStart != 0) return byStart;
      final aBackend = a.articleId.isNotEmpty ? 0 : 1;
      final bBackend = b.articleId.isNotEmpty ? 0 : 1;
      if (aBackend != bBackend) return aBackend.compareTo(bBackend);
      return (b.endOffset - b.startOffset).compareTo(
        a.endOffset - a.startOffset,
      );
    });

    final nonOverlapping = <TextHighlightSpan>[];
    var lastEnd = 0;
    for (final span in filtered) {
      if (span.startOffset < lastEnd) continue;
      nonOverlapping.add(span);
      lastEnd = span.endOffset;
    }
    return nonOverlapping;
  }

  static List<TextHighlightSpan> _buildSmartFallbackSpans(
    String source,
    String query,
  ) {
    final spans = <TextHighlightSpan>[];

    // 1. Statutory numbers, units, comparison thresholds, retention years, training hours
    final numericPattern = RegExp(
      r'(?:(?:高度|深度|寬度|間距|距離|面積|人數|保存|留存(?:紀錄|文件|紀錄或文件)?|至少|超過|未滿|不得超過|大於|小於|達|每)?'
      r'(?:[0-9]+(?:\.[0-9]+)?|[一二三四五六七八九十百千兩點]+)'
      r'\s*(?:公尺|公分|毫米|平方公尺|公斤|公噸|小時|日|天|個月|年|人|次|度|伏特|分貝|%|％)'
      r'(?:以上|以下|以內|內|未滿|超過|以上者|以下者)?'
      r'|CNS\s*[0-9\-]+)',
    );
    for (final m in numericPattern.allMatches(source)) {
      spans.add(
        TextHighlightSpan(
          articleId: '',
          text: m.group(0)!,
          type: 'numeric',
          reason: '法定數值、保存年限或時數門檻',
          startOffset: m.start,
          endOffset: m.end,
        ),
      );
    }

    // 2. Exceptions
    final exceptionPattern = RegExp(r'但[^。；\n]{2,45}(?:不在此限|不適用|得免|除外)');
    for (final m in exceptionPattern.allMatches(source)) {
      spans.add(
        TextHighlightSpan(
          articleId: '',
          text: m.group(0)!,
          type: 'exception',
          reason: '例外規定與排除條件',
          startOffset: m.start,
          endOffset: m.end,
        ),
      );
    }

    // 3. Prohibitions
    final prohibitionPattern = RegExp(r'不得[^，。；\n]{2,18}');
    for (final m in prohibitionPattern.allMatches(source)) {
      spans.add(
        TextHighlightSpan(
          articleId: '',
          text: m.group(0)!,
          type: 'prohibition',
          reason: '法規禁止事項',
          startOffset: m.start,
          endOffset: m.end,
        ),
      );
    }

    // 4. Mandatory obligations
    final obligationPattern = RegExp(
      r'(?:應實施風險評估|應訂定[^，。；\n]{2,10}|應確實使用|應設置|應通報|應留存)',
    );
    for (final m in obligationPattern.allMatches(source)) {
      spans.add(
        TextHighlightSpan(
          articleId: '',
          text: m.group(0)!,
          type: 'obligation',
          reason: '法規強制義務',
          startOffset: m.start,
          endOffset: m.end,
        ),
      );
    }

    // 5. User query keywords (>= 2 CJK chars or alphanumeric words)
    final cleanedQuery = query.trim();
    if (cleanedQuery.isNotEmpty) {
      final tokenMatches = RegExp(r'[\u4e00-\u9fff]{2,6}|[A-Za-z0-9\-]{3,}')
          .allMatches(cleanedQuery)
          .map((m) => m.group(0)!)
          .where(
            (token) => !const {
              '請問',
              '什麼',
              '為何',
              '規定',
              '哪些',
              '需要',
              '如何',
              '可以',
              '多少',
              '以上',
              '以下',
            }.contains(token),
          )
          .toSet();

      for (final token in tokenMatches) {
        var searchStart = 0;
        while (true) {
          final index = source.indexOf(token, searchStart);
          if (index == -1) break;
          spans.add(
            TextHighlightSpan(
              articleId: '',
              text: token,
              type: 'keyword',
              reason: '查詢關鍵字',
              startOffset: index,
              endOffset: index + token.length,
            ),
          );
          searchStart = index + token.length;
        }
      }
    }

    return spans;
  }

  TextStyle _styleForType(String type, TextStyle base) {
    switch (type) {
      case 'keyword':
        return base.copyWith(
          backgroundColor: AppColors.hlKeywordBg,
          color: AppColors.hlKeywordText,
          fontWeight: FontWeight.w600,
        );
      case 'numeric':
        return base.copyWith(
          backgroundColor: AppColors.hlNumericBg,
          color: AppColors.hlNumericText,
          fontWeight: FontWeight.w700,
        );
      case 'prohibition':
        return base.copyWith(
          color: AppColors.hlProhibitionText,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
          decorationColor: AppColors.danger,
          decorationThickness: 1.8,
        );
      case 'exception':
        return base.copyWith(
          color: AppColors.hlExceptionText,
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: AppColors.textMuted,
          decorationThickness: 1.8,
        );
      case 'obligation':
      case 'condition':
      default:
        return base.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
          decorationColor: AppColors.primary,
          decorationThickness: 1.8,
        );
    }
  }
}

class HighlightLegendBar extends StatelessWidget {
  const HighlightLegendBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      children: [
        _legendSwatch('關鍵字', AppColors.hlKeywordBg, AppColors.hlKeywordText),
        _legendSwatch(
          '法定數值/門檻',
          AppColors.hlNumericBg,
          AppColors.hlNumericText,
        ),
        _legendUnderline('強制義務', AppColors.primary, TextDecorationStyle.solid),
        _legendUnderline('禁止事項', AppColors.danger, TextDecorationStyle.solid),
        _legendUnderline(
          '例外條件',
          AppColors.textMuted,
          TextDecorationStyle.dotted,
        ),
      ],
    );
  }

  Widget _legendSwatch(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }

  Widget _legendUnderline(
    String label,
    Color color,
    TextDecorationStyle style,
  ) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        decoration: TextDecoration.underline,
        decorationStyle: style,
        decorationColor: color,
        decorationThickness: 1.8,
      ),
    );
  }
}
