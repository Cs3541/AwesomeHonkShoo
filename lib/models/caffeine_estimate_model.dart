import 'dart:math' as math;

import 'caffeine_log_model.dart';

// Estimates caffeine still present at bedtime with a simple half-life model.
class CaffeineEstimateModel {
  const CaffeineEstimateModel({required this.logs, required this.bedtime});

  static const double averageAdultHalfLifeHours = 5;

  final List<CaffeineLog> logs;
  final DateTime? bedtime;

  double? get estimatedRemainingMilligrams {
    final bed = bedtime;
    if (bed == null) return null;

    var remaining = 0.0;
    for (final log in logs) {
      if (!log.intakeTime.isBefore(bed)) continue;
      final hoursElapsed = bed.difference(log.intakeTime).inMinutes / 60;
      remaining +=
          log.quantityMg *
          math.pow(0.5, hoursElapsed / averageAdultHalfLifeHours);
    }
    return remaining;
  }
}
