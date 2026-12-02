// Displays daily caffeine intake using its own model and presenter.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/caffeine_chart_model.dart';
import '../presenters/caffeine_chart_presenter.dart';

class CaffeineChart extends StatelessWidget {
  const CaffeineChart({super.key, required this.model});

  final CaffeineChartModel model;

  @override
  Widget build(BuildContext context) {
    final presenter = CaffeineChartPresenter(model);
    final bars = [
      for (var day = 1; day <= presenter.daysInMonth; day++)
        BarChartGroupData(
          x: day,
          barRods: [
            BarChartRodData(
              toY: presenter.milligramsForDay(day).toDouble(),
              color: Theme.of(context).colorScheme.tertiary,
              width: 6,
            ),
          ],
        ),
    ];

    return BarChart(
      BarChartData(
        minY: 0,
        maxY: presenter.maximumMilligrams.toDouble(),
        alignment: BarChartAlignment.spaceAround,
        barGroups: bars,
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            axisNameWidget: const Text('mg'),
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: presenter.maximumMilligrams / 4,
              getTitlesWidget: (value, meta) => Text(value.toInt().toString()),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) =>
                  value == 1 || value.toInt() % 5 == 0
                  ? Text(value.toInt().toString())
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(enabled: false),
      ),
    );
  }
}
