// Holds daily caffeine totals for one month, separate from sleep chart data.
class CaffeineChartModel {
  const CaffeineChartModel({required this.month, required this.daily});

  final DateTime month;
  final Map<int, int> daily;

  int get daysInMonth => DateTime(month.year, month.month + 1, 0).day;
}
