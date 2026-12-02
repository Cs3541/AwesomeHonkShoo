import 'package:flutter/material.dart';

import '../models/caffeine_estimate_model.dart';
import '../models/caffeine_log_model.dart';
import '../presenters/caffeine_estimate_presenter.dart';

// Shows the selected day's caffeine records and estimated amount at bedtime.
class DayCaffeineSummary extends StatelessWidget {
  const DayCaffeineSummary({
    super.key,
    required this.logs,
    required this.bedtime,
    required this.loading,
  });

  final List<CaffeineLog> logs;
  final DateTime? bedtime;
  final bool loading;

  String _formatEstimate(double milligrams) =>
      milligrams < 1 ? '<1 mg' : '~${milligrams.round()} mg';

  @override
  Widget build(BuildContext context) {
    final presenter = CaffeineEstimatePresenter(
      CaffeineEstimateModel(logs: logs, bedtime: bedtime),
    );
    final localizations = MaterialLocalizations.of(context);
    final intakeDetails = logs.isEmpty
        ? 'No caffeine logged for this day.'
        : logs
              .map(
                (log) =>
                    '${log.quantityMg} mg at ${TimeOfDay.fromDateTime(log.intakeTime).format(context)}${bedtime != null && !log.intakeTime.isBefore(bedtime!) ? ' (after bedtime)' : ''}',
              )
              .join(' · ');
    final estimate = presenter.estimatedRemainingMilligrams;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              loading
                  ? 'Caffeine: loading…'
                  : 'Caffeine: ${presenter.totalIntakeMilligrams} mg',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (!loading)
              Text(
                intakeDetails,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (loading)
              const SizedBox.shrink()
            else if (estimate == null)
              Text(
                'Record a bedtime to estimate the amount remaining then.',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              Text(
                'Estimated at bedtime (${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(bedtime!))}): ${_formatEstimate(estimate)} · ${presenter.halfLifeHours.toInt()}h half-life',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
