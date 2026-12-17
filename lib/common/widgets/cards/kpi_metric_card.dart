import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/constant/app_colors.dart';
import '../../../core/constant/app_sizes.dart';
import '../../../core/helper/helper_fun.dart';

/// Minimalist, calm KPI Metric Card without decorative icons or loud colors.
class KpiMetricCard extends StatefulWidget {
  final String title;
  final String value;
  final String delta;
  final bool isPositive;
  final IconData? icon;
  final Color? accentColor;
  final List<double>? sparklineData;

  const KpiMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.delta,
    this.isPositive = true,
    this.icon,
    this.accentColor,
    this.sparklineData,
  });

  @override
  State<KpiMetricCard> createState() => _KpiMetricCardState();
}

class _KpiMetricCardState extends State<KpiMetricCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = HelperFun.isDarkMode(context);
    final sparkline = widget.sparklineData;
    final hasSparkline = sparkline != null && sparkline.length >= 2;

    double minVal = 0;
    double maxVal = 10;
    if (hasSparkline) {
      minVal = sparkline.reduce((a, b) => a < b ? a : b);
      maxVal = sparkline.reduce((a, b) => a > b ? a : b);
      if (minVal == maxVal) {
        minVal = minVal > 0 ? minVal * 0.5 : 0;
        maxVal = maxVal > 0 ? maxVal * 1.5 : 10;
      } else {
        minVal = minVal * 0.8;
        maxVal = maxVal * 1.2;
      }
    }

    final borderColor = _isHovered
        ? (isDark
            ? Colors.white.withValues(alpha: 0.18)
            : Colors.black.withValues(alpha: 0.15))
        : (isDark ? AppColor.darkBorder : AppColor.lightBorder);

    final mutedColor =
        isDark ? AppColor.textSecondaryDark : AppColor.textSecondaryLight;
    final lineColor = isDark
        ? Colors.white.withValues(alpha: 0.35)
        : Colors.black.withValues(alpha: 0.28);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.md,
          vertical: AppSizes.md,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColor.darkCard : AppColor.lightCard,
          borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
          border: Border.all(color: borderColor),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: _isHovered ? 0.035 : 0.015,
                    ),
                    blurRadius: _isHovered ? 8 : 3,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Title
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: mutedColor,
              ),
            ),
            const SizedBox(height: AppSizes.sm),

            // Value
            Text(
              widget.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColor.textPrimaryDark
                    : AppColor.textPrimaryLight,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),

            // Calm neutral delta label (no icon, no loud red/green)
            Text(
              widget.delta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: mutedColor,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSizes.sm),

            // Subtle monochrome sparkline
            SizedBox(
              height: 24,
              child: hasSparkline
                  ? LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        minX: 0,
                        maxX: (sparkline.length - 1).toDouble(),
                        minY: minVal,
                        maxY: maxVal,
                        lineTouchData: const LineTouchData(enabled: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: sparkline
                                .asMap()
                                .entries
                                .map((e) => FlSpot(e.key.toDouble(), e.value))
                                .toList(),
                            isCurved: true,
                            curveSmoothness: 0.35,
                            color: lineColor,
                            barWidth: 1.4,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: lineColor.withValues(alpha: 0.08),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
