import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';

/// A smooth line/area chart of a company's price history with an optional live
/// last point. Colours green/red depending on net change across the window.
class PriceChart extends StatelessWidget {
  final List<PricePoint> points;
  final int? livePriceCents;

  const PriceChart({super.key, required this.points, this.livePriceCents});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(
        height: 240,
        child: Center(child: Text('No price history yet', style: TextStyle(color: AppColors.textFaint))),
      );
    }

    // Build spots; x is the time offset (seconds) from the first point.
    final t0 = points.first.timeSeconds;
    final spots = <FlSpot>[
      for (final p in points)
        FlSpot((p.timeSeconds - t0).toDouble(), p.priceCents / 100.0),
    ];

    // Append/override the final point with the live price.
    if (livePriceCents != null) {
      final lastX = spots.last.x;
      spots.add(FlSpot(lastX + 1, livePriceCents! / 100.0));
    }

    final up = spots.last.y >= spots.first.y;
    final color = up ? AppColors.up : AppColors.down;

    final ys = spots.map((s) => s.y);
    final minY = ys.reduce((a, b) => a < b ? a : b);
    final maxY = ys.reduce((a, b) => a > b ? a : b);
    final pad = ((maxY - minY) * 0.08).clamp(0.5, double.infinity);

    return SizedBox(
      height: 240,
      child: LineChart(
        LineChartData(
          minY: minY - pad,
          maxY: maxY + pad,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: ((maxY - minY) / 4).clamp(0.01, double.infinity),
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.border, strokeWidth: 0.5),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 46,
                getTitlesWidget: (value, meta) => Text(
                  '\$${value.toStringAsFixed(0)}',
                  style: const TextStyle(color: AppColors.textFaint, fontSize: 10),
                ),
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.elevated2,
              getTooltipItems: (spots) => spots
                  .map((s) => LineTooltipItem(
                        '\$${s.y.toStringAsFixed(2)}',
                        const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
                      ))
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.2,
              color: color,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.0)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
