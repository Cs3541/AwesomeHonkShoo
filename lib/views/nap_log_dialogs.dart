import 'package:flutter/material.dart';

import '../models/nap_log_model.dart';

class NapLogListDialog extends StatelessWidget {
  const NapLogListDialog({super.key, required this.logs});

  final List<NapLog> logs;

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m';
    return '<1m';
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return AlertDialog(
      title: const Text('Naps for this day'),
      content: SizedBox(
        width: 360,
        height: (logs.length * 72.0).clamp(72.0, 360.0),
        child: ListView.separated(
          itemCount: logs.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final log = logs[index];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_formatDuration(log.end.difference(log.start))),
              subtitle: Text(
                '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(log.start))} – ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(log.end))}',
              ),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => Navigator.of(context).pop(log),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class NapLogEdit {
  const NapLogEdit({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

class NapLogEditDialog extends StatefulWidget {
  const NapLogEditDialog({super.key, required this.log});

  final NapLog log;

  @override
  State<NapLogEditDialog> createState() => _NapLogEditDialogState();
}

class _NapLogEditDialogState extends State<NapLogEditDialog> {
  late DateTime _start;
  late DateTime _end;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start = widget.log.start;
    _end = widget.log.end;
  }

  Future<DateTime?> _pickDateTime(DateTime value) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime(2000),
      lastDate: now.isAfter(value) ? now : value,
    );
    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value),
    );
    if (time == null || !mounted) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _editStart() async {
    final value = await _pickDateTime(_start);
    if (value == null) return;
    setState(() {
      _start = value;
      _error = null;
    });
  }

  Future<void> _editEnd() async {
    final value = await _pickDateTime(_end);
    if (value == null) return;
    setState(() {
      _end = value;
      _error = null;
    });
  }

  void _save() {
    if (!_end.isAfter(_start)) {
      setState(() => _error = 'End time must be after start time.');
      return;
    }
    Navigator.of(context).pop(NapLogEdit(start: _start, end: _end));
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m';
    return '<1m';
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final duration = _end.difference(_start);
    return AlertDialog(
      title: const Text('Edit nap'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: _editStart,
            icon: const Icon(Icons.play_arrow),
            label: Text(
              'Started: ${localizations.formatMediumDate(_start)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(_start))}',
            ),
          ),
          OutlinedButton.icon(
            onPressed: _editEnd,
            icon: const Icon(Icons.stop),
            label: Text(
              'Ended: ${localizations.formatMediumDate(_end)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(_end))}',
            ),
          ),
          const SizedBox(height: 8),
          Text('Duration: ${_formatDuration(duration)}'),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save changes')),
      ],
    );
  }
}
