// Prepares monthly caffeine totals for the caffeine chart view.
import '../models/caffeine_chart_model.dart';

class CaffeineChartPresenter {
  CaffeineChartPresenter(this._model);

  final CaffeineChartModel _model;

  int get daysInMonth => _model.daysInMonth;
  DateTime get month => _model.month;
  int get maximumMilligrams {
    final peak = _model.daily.values.fold<int>(0, (a, b) => a > b ? a : b);
    if (peak == 0) return 100;
    return ((peak ~/ 100) + 1) * 100;
  }

  int milligramsForDay(int day) => _model.daily[day] ?? 0;
}
