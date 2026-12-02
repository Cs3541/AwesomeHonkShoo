import 'package:flutter/material.dart';

import '../models/nap_log_model.dart';

// Shows total nap time for the selected day and opens the nap editor.
class DayNapSummary extends StatelessWidget {
  const DayNapSummary({
    super.key,
    required this.logs,
    required this.loading,
    required this.onEdit,
  });

  final List<NapLog> logs;
  final bool loading;
  final VoidCallback onEdit;

  String _formatDuration(int seconds) {
    if (seconds <= 0) return '0 minutes';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m';
    return '<1m';
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = logs.fold<int>(
      0,
      (total, log) => total + log.end.difference(log.start).inSeconds,
    );
    final napCount = logs.length;

    return SizedBox(
      height: 40,
      child: Row(
        children: [
          const Icon(Icons.bedtime_outlined, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              loading
                  ? 'Naps: loading…'
                  : napCount == 0
                  ? 'Naps: none recorded'
                  : 'Naps: ${_formatDuration(totalSeconds)} total · $napCount ${napCount == 1 ? 'nap' : 'naps'}',
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!loading && napCount > 0)
            IconButton(
              tooltip: 'View and edit naps',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}
