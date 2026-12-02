import 'package:awesome_honk_shoo_app/models/calendar_model.dart';
import 'package:awesome_honk_shoo_app/models/caffeine_chart_model.dart';
import 'package:awesome_honk_shoo_app/models/day_overview_model.dart';
import 'package:awesome_honk_shoo_app/models/nap_log_model.dart';
import 'package:awesome_honk_shoo_app/presenters/bar_chart_presenter.dart';
import 'package:awesome_honk_shoo_app/presenters/calendar_presenter.dart';
import 'package:awesome_honk_shoo_app/presenters/day_overview_presenter.dart';
import 'package:awesome_honk_shoo_app/presenters/nap_log_presenter.dart';
import 'package:awesome_honk_shoo_app/views/calendar_screen.dart';
import 'package:awesome_honk_shoo_app/views/caffeine_chart.dart';
import 'package:awesome_honk_shoo_app/views/day_caffeine_summary.dart';
import 'package:awesome_honk_shoo_app/views/day_nap_summary.dart';
import 'package:awesome_honk_shoo_app/views/nap_log_dialogs.dart';
import 'package:awesome_honk_shoo_app/views/sleep_chart.dart';
import 'package:awesome_honk_shoo_app/views/star_widget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:fl_chart/fl_chart.dart';

class DayOverviewScreen extends StatefulWidget {
  const DayOverviewScreen({super.key, this.isActive = true});

  final bool isActive;

  @override
  State<StatefulWidget> createState() => _DayOverviewScreenState();
}

class _DayOverviewScreenState extends State<DayOverviewScreen> {
  bool _isLoading = true;
  bool _showMonthOverview = false;
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  String? _dataError;
  late final CalendarPresenter _monthPresenter;
  final NapLogPresenter _napPresenter = NapLogPresenter();

  DayOfSleep? _dayOfSleep;

  // pie chart data itself
  final List<Map<String, dynamic>> pieChartData = [
    {'label': 'On screens', 'value': 10},
    {'label': 'Asleep', 'value': 10},
    {'label': 'Awake and off screens', 'value': 10},
  ];

  // determines what value to display in the text box below the pie chart
  int pieChartTouchedIndex = -1;

  // should be fetched from database; in minutes
  int screenTime = 0;
  // should be fetched from database; in minutes
  int sleepTime = 0;
  // starts at 24 hours, reduced by screenTime and sleepTime in the actual chart build. In minutes.
  int otherTime = DayOfSleep.minutesInADay;

  @override
  void initState() {
    super.initState();
    _monthPresenter = CalendarPresenter(
      model: CalendarModel(initialDate: _selectedDate),
    )..loadMonth();
    _loadData(_selectedDate);
  }

  @override
  void didUpdateWidget(covariant DayOverviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _monthPresenter.loadMonth();
      _loadData(_selectedDate);
    }
  }

  void changeStarRating(int stars) {
    _dayOfSleep?.stars = stars;
    saveData();
  }

  // Open the calendar as a temporary page and use its selection as this day's date.
  Future<void> _openCalendar() async {
    final selectedDate = await Navigator.of(context).push<DateTime>(
      MaterialPageRoute(
        builder: (routeContext) => CalendarScreen(
          model: CalendarModel(initialDate: _selectedDate),
          onDateSelected: (date) => Navigator.of(routeContext).pop(date),
        ),
      ),
    );

    if (selectedDate != null && mounted) {
      final day = DateUtils.dateOnly(selectedDate);
      setState(() {
        _selectedDate = day;
        _isLoading = true;
        pieChartTouchedIndex = -1;
      });
      await _loadData(day);
    }
  }

  // Fetch the selected day's sleep data before updating the pie chart.
  Future<void> _loadData(DateTime day) async {
    _monthPresenter.selectDay(day);
    try {
      _dayOfSleep = await DayOverviewPresenter.fetchSleepDay(day);
      notesController.text = _dayOfSleep?.notes ?? '';
      _dataError = null;
    } catch (_) {
      _dayOfSleep = null;
      _dataError = 'Could not load sleep data for this date.';
    } finally {
      if (!mounted) return;
      setState(() {
        reloadDayOfSleepData();
        _isLoading = false;
      });
    }
  }

  // Save edited journal notes.
  /*Future<void> _saveNotes() async {
    try {
      await DayOverviewPresenter.saveNotes(
        _selectedDate,
        _notesController.text,
      );

      if (!mounted) return;

      if (_dayOfSleep != null) {
        _dayOfSleep!.notes = _notesController.text.trim();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Journal notes saved'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save notes: $e'),
        ),
      );
    }
  }
  */

  // run whenever properties in the DayOfSleep change, or the day itself changes.
  void reloadDayOfSleepData() {
    sleepTime = _dayOfSleep?.getMinutesOfSleep() ?? 0;
    screenTime = _dayOfSleep?.getMinutesOfScreenTime() ?? 0;
    otherTime = _dayOfSleep?.getMinutesOfWakeTime() ?? DayOfSleep.minutesInADay;
    notesController.text = _dayOfSleep?.notes ?? "";
    readyPieChartData();
  }

  // matches pie chart data to the ACTUAL data yippe wahoo
  void readyPieChartData() {
    pieChartData.elementAt(0)["value"] = screenTime;
    pieChartData.elementAt(1)["value"] = sleepTime;
    pieChartData.elementAt(2)["value"] = otherTime;
  }

  // sends data to the database
  void saveData() {
    if (_dayOfSleep == null) return;
    DayOverviewPresenter.saveData(
      start: _dayOfSleep!.start,
      end: _dayOfSleep!.end,
      screenTime: screenTime,
      stars: _dayOfSleep!.stars,
      notes: _dayOfSleep!.notes,
    ); //_noteController.text,);
  }

  // if isBedtime is true, it'll set the bedtime instead of waketime.
  Future<void> modifyDateTime(bool isBedtime) async {
    DateTime initialDateTime;
    if (isBedtime) {
      initialDateTime = _dayOfSleep?.start ?? DateTime.now();
    } else {
      initialDateTime = _dayOfSleep?.end ?? DateTime.now();
    }

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2200),
    );

    // give up if the user wimped out
    if (pickedDate == null || !mounted) return;

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDateTime),
    );

    // give up if the user wimped out AGAIN
    if (pickedTime == null || !mounted) return;

    DateTime result;
    // when day and time are selected, set it to either bedtime or waketime, then update all that stuff
    setState(() {
      result = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      if (isBedtime) {
        _dayOfSleep?.setStart(result);
      } else {
        _dayOfSleep?.setEnd(result);
      }
      reloadDayOfSleepData();
    });
    saveData();
  }

  void saveNotes(String value) {
    _dayOfSleep?.notes = value;
    saveData();
  }

  Future<void> _manageNaps() async {
    final logs = _monthPresenter.napLogsForDay(_selectedDate);
    if (logs.isEmpty) return;

    final log = await showDialog<NapLog>(
      context: context,
      builder: (context) => NapLogListDialog(logs: logs),
    );
    if (log == null || !mounted) return;

    final edit = await showDialog<NapLogEdit>(
      context: context,
      builder: (context) => NapLogEditDialog(log: log),
    );
    if (edit == null || !mounted) return;

    try {
      await _napPresenter.updateNapLog(
        id: log.id,
        start: edit.start,
        end: edit.end,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nap updated.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update nap: $error')));
    }
  }

  String _formatDuration(int totalSeconds) {
    if (totalSeconds <= 0) return '0 seconds';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) {
      return seconds == 0 ? '${minutes}m' : '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }

  final TextEditingController notesController = TextEditingController(text: "");

  @override
  void dispose() {
    _monthPresenter.dispose();
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Scale the pie to the phone width so it uses the open space without
    // crowding the controls on smaller devices.
    final chartRadius = (MediaQuery.sizeOf(context).width * 0.36)
        .clamp(80.0, 150.0)
        .toDouble();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Open calendar',
          onPressed: _openCalendar,
          icon: const Icon(Icons.calendar_month),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _showMonthOverview
                  ? MaterialLocalizations.of(context)
                        .formatMonthYear(_selectedDate)
                  : MaterialLocalizations.of(context)
                        .formatMediumDate(_selectedDate),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              _showMonthOverview ? 'Month Overview' : 'Day Overview',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _showMonthOverview = !_showMonthOverview;
            }),
            child: Text(_showMonthOverview ? 'Day Overview' : 'Month Overview'),
          ),
        ],
      ),
      body: _showMonthOverview
          ? SafeArea(
              top: false,
              child: AnimatedBuilder(
                animation: _monthPresenter,
                builder: (context, _) {
                  final chart = _monthPresenter.monthlyChart;
                  final chartPresenter = BarChartPresenter(chart);
                  final caffeineChart = CaffeineChartModel(
                    month: chart.month,
                    daily: _monthPresenter.dailyCaffeineMilligrams,
                  );
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _monthPresenter.loading
                              ? 'Loading this month…'
                              : chartPresenter.averageHours == null
                              ? 'No sleep logged this month.'
                              : 'Average: ${chartPresenter.averageHours!.toStringAsFixed(1)} hours',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _monthPresenter.loading
                              ? 'Sleep totals are being loaded.'
                              : chartPresenter.averageHours == null
                              ? 'An average will appear once sleep is recorded.'
                              : 'Based on ${chartPresenter.loggedDays} logged days. Days without logs are excluded.',
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _monthPresenter.loading
                              ? 'Naps: loading…'
                              : _monthPresenter.napCount == 0
                              ? 'Naps: none logged this month.'
                              : 'Naps: ${_monthPresenter.napCount} · total duration ${_formatDuration(_monthPresenter.napDurationSeconds)}',
                        ),
                        Text(
                          _monthPresenter.loading
                              ? 'Caffeine: loading…'
                              : _monthPresenter.caffeineMilligrams == 0
                              ? 'Caffeine: none logged this month.'
                              : 'Caffeine: ${_monthPresenter.caffeineMilligrams} mg this month.',
                        ),
                        const SizedBox(height: 8),
                        if (_monthPresenter.loading)
                          const LinearProgressIndicator()
                        else if (_monthPresenter.error != null) ...[
                          Text(_monthPresenter.error!),
                          TextButton(
                            onPressed: _monthPresenter.loadMonth,
                            child: const Text('Retry'),
                          ),
                        ] else ...[
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(
                                  child: SleepChart(
                                    month: chart.month,
                                    daily: chart.daily,
                                  ),
                                ),
                                const Text('Sleep hours by wake-up day.'),
                                const SizedBox(height: 4),
                                Expanded(
                                  child: CaffeineChart(model: caffeineChart),
                                ),
                                const Text('Caffeine intake (mg) by day.'),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            )
          : _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Column(
                  children: [
                    SizedBox(
                      height: 24,
                      child: Center(
                        child: Text(
                          _dataError ??
                              (pieChartTouchedIndex != -1
                                  ? '${pieChartData[pieChartTouchedIndex]['label']} for ${(pieChartData[pieChartTouchedIndex]['value'] / 60.0).toStringAsFixed(2)} hours'
                                  : ''),
                          style: Theme.of(context).textTheme.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            enabled: true,
                            touchCallback:
                                (
                                  FlTouchEvent event,
                                  PieTouchResponse? pieTouchResponse,
                                ) {
                                  setState(() {
                                    if (!event.isInterestedForInteractions ||
                                        pieTouchResponse == null ||
                                        pieTouchResponse.touchedSection ==
                                            null) {
                                      pieChartTouchedIndex = -1;
                                      return;
                                    }
                                    pieChartTouchedIndex = pieTouchResponse
                                        .touchedSection!
                                        .touchedSectionIndex;
                                  });
                                },
                          ),
                          sectionsSpace: 4,
                          centerSpaceRadius: 0,
                          sections: [
                            PieChartSectionData(
                              // Screen time
                              value: pieChartData[0]["value"].toDouble(),
                              title: '',
                              badgeWidget: Icon(
                                color: Colors.white,
                                Icons.phone_android,
                                size: 36,
                              ),
                              color: Colors.blue,
                              radius: chartRadius,
                            ),
                            PieChartSectionData(
                              // Sleep
                              value: pieChartData[1]["value"].toDouble(),
                              title: '',
                              badgeWidget: Icon(
                                color: Colors.white,
                                Icons.nightlight_round_outlined,
                                size: 36,
                              ),
                              color: Colors.purple,
                              radius: chartRadius,
                            ),
                            PieChartSectionData(
                              // "Other"
                              value: pieChartData[2]["value"].toDouble(),
                              title: '',
                              badgeWidget: Icon(
                                color: Colors.white,
                                Icons.sunny,
                                size: 36,
                              ),
                              color: Colors.orange,
                              radius: chartRadius,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => modifyDateTime(true),
                            icon: const Icon(Icons.edit_calendar),
                            label: const Text('Bedtime'),
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => modifyDateTime(false),
                            icon: const Icon(Icons.edit_calendar),
                            label: const Text('Wake time'),
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Screen Time',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 88,
                      child: CupertinoTimerPicker(
                        mode: CupertinoTimerPickerMode.hm,
                        initialTimerDuration: Duration(
                          hours: (screenTime / 60).toInt(),
                          minutes: screenTime % 60,
                        ),
                        onTimerDurationChanged: (newDuration) {
                          setState(() {
                            _dayOfSleep?.screenTime = newDuration.inMinutes;
                            reloadDayOfSleepData();
                            saveData();
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      height: 48,
                      child: Center(
                        child: StarRatingWidget(
                          initialRating: _dayOfSleep?.stars ?? 3,
                          onRatingChanged: changeStarRating,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 72,
                      child: TextField(
                        controller: notesController,
                        onChanged: (value) {
                          saveNotes(value);
                        },
                        //controller: _notesController,
                        maxLines: 2,
                        keyboardType: TextInputType.multiline,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Notes...',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedBuilder(
                      animation: _monthPresenter,
                      builder: (context, _) => DayNapSummary(
                        logs: _monthPresenter.napLogsForDay(_selectedDate),
                        loading: _monthPresenter.loading,
                        onEdit: _manageNaps,
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _monthPresenter,
                      builder: (context, _) => DayCaffeineSummary(
                        logs: _monthPresenter.caffeineLogsForDay(_selectedDate),
                        bedtime: _dayOfSleep?.hasRecordedBedtime == true
                            ? _dayOfSleep!.start
                            : null,
                        loading: _monthPresenter.loading,
                      ),
                    ),
                    /*
                    const SizedBox(height: 4),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: saveNotes(value),//_saveNotes,
                        icon: const Icon(Icons.save),
                        label: const Text('Save Notes'),
                      ),
                    ),
                    */
                  ],
                ),
              ),
            ),
    );
  }
}
