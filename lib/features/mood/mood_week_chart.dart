import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/mood_visuals.dart';
import '../../domain/entities/mood_entry.dart';
import '../../l10n/generated/app_localizations.dart';

class MoodWeekChart extends StatelessWidget {
  const MoodWeekChart({super.key, required this.entries, this.today});

  final List<MoodEntry> entries;

  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppL10n l10n = AppL10n.of(context);
    final DateTime today =
        MoodEntry.dayOf(this.today ?? DateTime.now());

    final List<DateTime> days = List<DateTime>.generate(
      7,
      (int i) => today.subtract(Duration(days: 6 - i)),
    );

    final Map<String, MoodEntry> byDay = <String, MoodEntry>{
      for (final MoodEntry e in entries)
        MoodEntry.dateKey(MoodEntry.dayOf(e.entryDate)): e,
    };

    final List<FlSpot> spots = <FlSpot>[];
    final List<Color> dotColors = <Color>[];

    for (int i = 0; i < days.length; i++) {
      final MoodEntry? entry = byDay[MoodEntry.dateKey(days[i])];
      if (entry == null) continue;
      spots.add(FlSpot(i.toDouble(), entry.mood.score.toDouble()));
      dotColors.add(MoodVisuals.color(entry.mood));
    }

    if (spots.isEmpty) {
      return SizedBox(
        height: 160,
        child: Center(
          child: Text(
            '—',
            style: theme.textTheme.headlineSmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
        ),
      );
    }

    return SizedBox(
      height: 170,
      child: LineChart(
        LineChartData(
          minY: 0.5,
          maxY: 5.5,
          minX: 0,
          maxX: 6,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 1,
            getDrawingHorizontalLine: (double v) => FlLine(
              color: theme.colorScheme.outline.withValues(alpha: 0.4),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: 1,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int i = value.round();
                  if (i < 0 || i >= days.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      days[i].day.toString(),
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (List<LineBarSpot> touched) =>
                  touched.map((LineBarSpot s) {
                final MoodEntry? e =
                    byDay[MoodEntry.dateKey(days[s.x.toInt()])];
                return LineTooltipItem(
                  e == null ? '—' : MoodVisuals.label(l10n, e.mood),
                  TextStyle(
                    color: theme.colorScheme.onInverseSurface,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList(),
            ),
          ),
          lineBarsData: <LineChartBarData>[
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.25,
              preventCurveOverShooting: true,
              color: theme.colorScheme.primary,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (FlSpot spot, double percent,
                        LineChartBarData bar, int index) =>
                    FlDotCirclePainter(
                  radius: 5,
                  color: dotColors[index],
                  strokeWidth: 2,
                  strokeColor: theme.colorScheme.surface,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: theme.colorScheme.primary.withValues(alpha: 0.10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
