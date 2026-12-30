import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/app_colors.dart';
import '../../data/models/esg_models.dart';

/// Day 6 ESG Safety Performance Detail Page.
/// Displays:
/// - YTD cumulative value & traffic-light status
/// - 2026 annual target vs 2030 target
/// - Custom warning threshold disclaimer (distinct from official targets)
/// - Monthly historical trend line chart
/// - Calculation formula, numerator/denominator breakdown, statistical period & source link
class EsgDetailView extends StatelessWidget {
  final EsgKpiCardModel kpi;
  final EsgOverviewModel? overview;
  final String regionName;
  final String siteName;
  final bool isDemoMode;

  const EsgDetailView({
    super.key,
    required this.kpi,
    required this.overview,
    required this.regionName,
    required this.siteName,
    required this.isDemoMode,
  });

  @override
  Widget build(BuildContext context) {
    final trends = overview?.monthlyTrends ?? const <MonthlyEsgTrendPoint>[];
    final status = kpi.status;

    return Scaffold(
      appBar: AppBar(title: Text(kpi.name)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildRegionChipRow(),
              const SizedBox(height: 12),
              _buildHeroKpiCard(context, status),
              const SizedBox(height: 12),
              _buildTargetsCard(context),
              const SizedBox(height: 12),
              _buildTrendChartCard(context, trends),
              const SizedBox(height: 12),
              _buildFormulaAndSourceCard(context),
              if (overview?.warningThresholdDisclaimer.isNotEmpty == true ||
                  kpi.warningRuleNote.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildWarningDisclaimerCard(),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegionChipRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.primaryBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  siteName.isNotEmpty ? '$regionName・$siteName' : regionName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isDemoMode || (overview?.isDemoData ?? true))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.warningBorder),
            ),
            child: const Text(
              'Demo 模擬績效資料',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.warning,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeroKpiCard(BuildContext context, EsgTrafficLight status) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '當年度累計數值',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: status.bgColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: status.borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(status.icon, size: 15, color: status.color),
                      const SizedBox(width: 5),
                      Text(
                        status.shortLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: status.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  kpi.displayValue,
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    color: status.color,
                    height: 1.05,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    kpi.unit,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '統計期間：${kpi.periodLabel.isNotEmpty ? kpi.periodLabel : (overview?.periodLabel ?? '2026 年度累計')}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (overview?.lastUpdatedAt != null &&
                overview!.lastUpdatedAt!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '資料更新時間：${_formatTimestamp(overview!.lastUpdatedAt!)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
            if (kpi.deltaDisplay.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '較前期變化：${kpi.deltaDisplay}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTargetsCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '年度與長期目標對照',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TargetTile(
                    label: '2026 年度目標',
                    value: kpi.target2026Label.isNotEmpty
                        ? kpi.target2026Label
                        : '—',
                    highlight: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TargetTile(
                    label: '2030 年長期目標',
                    value: kpi.target2030Label.isNotEmpty
                        ? kpi.target2030Label
                        : '—',
                    highlight: false,
                  ),
                ),
              ],
            ),
            if (kpi.warningThreshold2026 != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: EsgTrafficLight.orange.bgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: EsgTrafficLight.orange.borderColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 16,
                      color: EsgTrafficLight.orange.color,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'SafeSite 自訂橘燈預警門檻：≥ ${kpi.warningThreshold2026!.toStringAsFixed(2)} ${kpi.unit}（2026 目標之 80%，非正式 ESG 目標）',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: EsgTrafficLight.orange.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTrendChartCard(
    BuildContext context,
    List<MonthlyEsgTrendPoint> trends,
  ) {
    final values = trends.map((t) => t.valueForMetric(kpi.code)).toList();
    final hasAnyPoint = values.any((v) => v != null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '月度歷史趨勢折線圖',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${overview?.year ?? 2026} 年 1–12 月',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (!hasAnyPoint)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 28,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.show_chart_rounded,
                      size: 30,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(height: 8),
                    Text(
                      '目前尚無月度歷史趨勢資料',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _LegendItem(color: AppColors.primary, label: '月度數值'),
                  if (kpi.target2026 != null && kpi.target2026! > 0)
                    _LegendItem(
                      color: AppColors.danger,
                      label: '2026 目標 (${kpi.target2026Label})',
                      dashed: true,
                    ),
                  if (kpi.warningThreshold2026 != null &&
                      kpi.warningThreshold2026! > 0)
                    _LegendItem(
                      color: EsgTrafficLight.orange.color,
                      label: '自訂預警門檻',
                      dashed: true,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                key: const Key('esg_monthly_trend_chart'),
                height: 200,
                width: double.infinity,
                child: CustomPaint(
                  painter: _EsgTrendLineChartPainter(
                    trends: trends,
                    values: values,
                    target2026: kpi.target2026,
                    warningThreshold: kpi.warningThreshold2026,
                    isIntegerMetric: kpi.code == 'FATALITY_CASES',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              SizedBox(
                height: 62,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: trends.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final pt = trends[idx];
                    final val = values[idx];
                    return Container(
                      width: 68,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${pt.month}月',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            val == null
                                ? '無資料'
                                : (kpi.code == 'FATALITY_CASES'
                                      ? val.toInt().toString()
                                      : val.toStringAsFixed(2)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: val == null
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFormulaAndSourceCard(BuildContext context) {
    final raw = kpi.rawSummary;
    final srcTitle = kpi.sourceTitle.isNotEmpty
        ? kpi.sourceTitle
        : (overview?.sourceTitle ?? '公開 ESG 永續報告書參考基準');
    final srcUrl = kpi.sourceUrl.isNotEmpty
        ? kpi.sourceUrl
        : (overview?.sourceUrl ?? '');
    final srcPage = kpi.sourcePage > 0
        ? kpi.sourcePage
        : (overview?.sourcePage ?? 171);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '指標計算公式與資料來源',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            _DetailInfoRow(
              label: '計算公式',
              value: kpi.formula.isNotEmpty ? kpi.formula : '依共用後端統一統計口徑計算',
            ),
            if (raw.numeratorLabel.isNotEmpty)
              _DetailInfoRow(
                label: raw.numeratorLabel,
                value: '${raw.numeratorValue}',
              ),
            if (raw.denominatorLabel.isNotEmpty)
              _DetailInfoRow(
                label: raw.denominatorLabel,
                value: '${raw.denominatorValue}',
              ),
            if (kpi.caliberNote.isNotEmpty)
              _DetailInfoRow(label: '統計口徑說明', value: kpi.caliberNote),
            _DetailInfoRow(
              label: '資料來源',
              value:
                  'SafeSite 共用 Cloudflare D1 安全績效資料庫（與 Web 相同統計口徑）\n目標基準參考：$srcTitle（p.$srcPage）',
            ),
            if (srcUrl.isNotEmpty) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final uri = Uri.tryParse(srcUrl);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('開啟公開 ESG 報告來源連結'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWarningDisclaimerCard() {
    final text = overview?.warningThresholdDisclaimer.isNotEmpty == true
        ? overview!.warningThresholdDisclaimer
        : kpi.warningRuleNote;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    final taipei = dt.toUtc().add(const Duration(hours: 8));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${taipei.year}-${two(taipei.month)}-${two(taipei.day)} ${two(taipei.hour)}:${two(taipei.minute)} (台北時間)';
  }
}

class _TargetTile extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _TargetTile({
    required this.label,
    required this.value,
    required this.highlight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? AppColors.primarySurface : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight ? AppColors.primaryBorder : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: highlight ? AppColors.primaryDark : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;

  const _LegendItem({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: dashed ? 2 : 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Lightweight, dependency-free line chart painter for 12-month ESG trend history.
class _EsgTrendLineChartPainter extends CustomPainter {
  final List<MonthlyEsgTrendPoint> trends;
  final List<double?> values;
  final double? target2026;
  final double? warningThreshold;
  final bool isIntegerMetric;

  _EsgTrendLineChartPainter({
    required this.trends,
    required this.values,
    required this.target2026,
    required this.warningThreshold,
    required this.isIntegerMetric,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (trends.isEmpty) return;

    const double leftPad = 38;
    const double rightPad = 14;
    const double topPad = 16;
    const double bottomPad = 26;
    final chartWidth = math.max(10.0, size.width - leftPad - rightPad);
    final chartHeight = math.max(10.0, size.height - topPad - bottomPad);

    double maxVal = 0;
    for (final v in values) {
      if (v != null && v > maxVal) maxVal = v;
    }
    if (target2026 != null && target2026! > maxVal) maxVal = target2026!;
    if (warningThreshold != null && warningThreshold! > maxVal) {
      maxVal = warningThreshold!;
    }
    if (maxVal <= 0) {
      maxVal = isIntegerMetric ? 2.0 : 1.0;
    } else {
      maxVal = maxVal * 1.18;
    }

    double yFor(double v) {
      final ratio = (v / maxVal).clamp(0.0, 1.0);
      return topPad + chartHeight * (1 - ratio);
    }

    double xFor(int idx) {
      if (trends.length <= 1) return leftPad + chartWidth / 2;
      return leftPad + (chartWidth * idx / (trends.length - 1));
    }

    // Horizontal grid lines + Y-axis labels
    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    const gridSteps = 4;
    for (int i = 0; i <= gridSteps; i++) {
      final v = maxVal * i / gridSteps;
      final y = yFor(v);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartWidth, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: isIntegerMetric ? v.round().toString() : v.toStringAsFixed(1),
          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 6, y - tp.height / 2));
    }

    // Dashed target & warning threshold reference lines
    if (target2026 != null && target2026! > 0) {
      _drawDashedLine(
        canvas,
        Offset(leftPad, yFor(target2026!)),
        Offset(leftPad + chartWidth, yFor(target2026!)),
        AppColors.danger.withValues(alpha: 0.75),
      );
    }
    if (warningThreshold != null && warningThreshold! > 0) {
      _drawDashedLine(
        canvas,
        Offset(leftPad, yFor(warningThreshold!)),
        Offset(leftPad + chartWidth, yFor(warningThreshold!)),
        EsgTrafficLight.orange.color.withValues(alpha: 0.75),
      );
    }

    // Plot continuous line segments skipping missing months
    final linePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    Path? currentPath;
    for (int i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == null) {
        if (currentPath != null) {
          canvas.drawPath(currentPath, linePaint);
          currentPath = null;
        }
        continue;
      }
      final pt = Offset(xFor(i), yFor(v));
      if (currentPath == null) {
        currentPath = Path()..moveTo(pt.dx, pt.dy);
      } else {
        currentPath.lineTo(pt.dx, pt.dy);
      }
    }
    if (currentPath != null) {
      canvas.drawPath(currentPath, linePaint);
    }

    // Draw data points & X-axis labels
    final dotFill = Paint()..color = AppColors.primary;
    final dotStroke = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < trends.length; i++) {
      final x = xFor(i);
      final v = values[i];
      if (v != null) {
        final y = yFor(v);
        canvas.drawCircle(Offset(x, y), 4.2, dotFill);
        canvas.drawCircle(Offset(x, y), 4.2, dotStroke);
      }

      if (i % 2 == 0 || i == trends.length - 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${trends[i].month}月',
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, topPad + chartHeight + 6));
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    const dashLen = 6.0;
    const gapLen = 4.0;
    double x = start.dx;
    while (x < end.dx) {
      final nextX = math.min(x + dashLen, end.dx);
      canvas.drawLine(Offset(x, start.dy), Offset(nextX, start.dy), paint);
      x += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant _EsgTrendLineChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.target2026 != target2026 ||
        oldDelegate.warningThreshold != warningThreshold;
  }
}
