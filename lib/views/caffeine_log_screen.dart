import 'package:flutter/material.dart';

import '../models/caffeine_log_model.dart';
import '../presenters/caffeine_log_presenter.dart';

class CaffeineLogScreen extends StatefulWidget {
  const CaffeineLogScreen({super.key});

  @override
  State<CaffeineLogScreen> createState() => _CaffeineLogScreenState();
}

class _CaffeineLogScreenState extends State<CaffeineLogScreen> {
  TimeOfDay? _intakeTime;
  late final CaffeineLogPresenter _presenter;
  final TextEditingController _quantityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _presenter = CaffeineLogPresenter()..loadLogs();
  }

  Future<void> _selectTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _intakeTime ?? TimeOfDay.now(),
    );

    if (selectedTime != null && mounted) {
      setState(() => _intakeTime = selectedTime);
    }
  }

  Future<void> _saveCaffeineLog() async {
    final quantityMg = int.tryParse(_quantityController.text.trim());
    if (_intakeTime == null || quantityMg == null || quantityMg <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter the intake time and a positive quantity in mg.',
          ),
        ),
      );
      return;
    }

    final now = DateTime.now();
    final intakeDate = DateTime(
      now.year,
      now.month,
      now.day,
      _intakeTime!.hour,
      _intakeTime!.minute,
    );
    try {
      await _presenter.saveLog(intakeTime: intakeDate, quantityMg: quantityMg);
      if (!mounted) return;
      _quantityController.clear();
      setState(() => _intakeTime = null);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Caffeine log recorded.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save caffeine log: $error')),
      );
    }
  }

  Future<void> _editCaffeineLog(CaffeineLog log) async {
    final edit = await showDialog<_CaffeineLogEdit>(
      context: context,
      builder: (_) => _EditCaffeineLogDialog(log: log),
    );

    if (edit == null || !mounted) return;
    try {
      await _presenter.updateLog(
        id: log.id,
        intakeTime: edit.intakeTime,
        quantityMg: edit.quantityMg,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Caffeine log updated.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update caffeine log: $error')),
      );
    }
  }

  @override
  void dispose() {
    _presenter.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Caffeine Log')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ElevatedButton.icon(
                  onPressed: _selectTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    _intakeTime == null
                        ? 'Select Intake Time'
                        : 'Time: ${_intakeTime!.format(context)} today',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Caffeine Quantity',
                    hintText: 'Example: 100 mg',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saveCaffeineLog,
                    child: const Text('Save Log'),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Past caffeine logs',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: _presenter,
              builder: (context, _) {
                if (_presenter.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_presenter.error != null) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_presenter.error!),
                        TextButton(
                          onPressed: _presenter.loadLogs,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                if (_presenter.logs.isEmpty) {
                  return const Center(child: Text('No caffeine logs yet.'));
                }
                return ListView.builder(
                  itemCount: _presenter.logs.length,
                  itemBuilder: (context, index) {
                    final log = _presenter.logs[index];
                    return ListTile(
                      leading: const Icon(Icons.local_cafe),
                      title: Text('${log.quantityMg} mg'),
                      subtitle: Text(
                        '${localizations.formatMediumDate(log.intakeTime)} · ${TimeOfDay.fromDateTime(log.intakeTime).format(context)}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Edit caffeine log',
                        onPressed: () => _editCaffeineLog(log),
                        icon: const Icon(Icons.edit),
                      ),
                      onTap: () => _editCaffeineLog(log),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CaffeineLogEdit {
  const _CaffeineLogEdit({required this.intakeTime, required this.quantityMg});

  final DateTime intakeTime;
  final int quantityMg;
}

class _EditCaffeineLogDialog extends StatefulWidget {
  const _EditCaffeineLogDialog({required this.log});

  final CaffeineLog log;

  @override
  State<_EditCaffeineLogDialog> createState() => _EditCaffeineLogDialogState();
}

class _EditCaffeineLogDialogState extends State<_EditCaffeineLogDialog> {
  late final TextEditingController _quantityController;
  late DateTime _intakeTime;
  String? _quantityError;

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(
      text: widget.log.quantityMg.toString(),
    );
    _intakeTime = widget.log.intakeTime;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _intakeTime,
      firstDate: DateTime(2000),
      lastDate: now.isAfter(_intakeTime) ? now : _intakeTime,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _intakeTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _intakeTime.hour,
        _intakeTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_intakeTime),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _intakeTime = DateTime(
        _intakeTime.year,
        _intakeTime.month,
        _intakeTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _save() {
    final quantityMg = int.tryParse(_quantityController.text.trim());
    if (quantityMg == null || quantityMg <= 0) {
      setState(() => _quantityError = 'Enter a positive amount in mg.');
      return;
    }
    Navigator.of(context)
        .pop(_CaffeineLogEdit(intakeTime: _intakeTime, quantityMg: quantityMg));
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return AlertDialog(
      title: const Text('Edit caffeine log'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _quantityController,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Caffeine quantity (mg)',
              errorText: _quantityError,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today),
            label: Text(localizations.formatMediumDate(_intakeTime)),
          ),
          OutlinedButton.icon(
            onPressed: _pickTime,
            icon: const Icon(Icons.schedule),
            label: Text(TimeOfDay.fromDateTime(_intakeTime).format(context)),
          ),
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
