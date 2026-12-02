// Connects calendar navigation actions to the calendar model.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/calendar_model.dart';
import '../models/bar_chart_model.dart';
import '../models/sleep_log.dart';
import '../models/nap_log_model.dart';
import '../models/caffeine_log_model.dart';

// Notifies the calendar view when its date or month changes.
class CalendarPresenter extends ChangeNotifier {
  CalendarPresenter({CalendarModel? model}) : _model = model ?? CalendarModel();

  final CalendarModel _model;
  StreamSubscription<List<SleepLog>>? _sleepSubscription;
  StreamSubscription<List<NapLog>>? _napSubscription;
  StreamSubscription<List<CaffeineLog>>? _caffeineSubscription;
  int _loadVersion = 0;
  final Set<String> _loadedSections = {};
  bool _searchSubmitted = false;
  bool loading = false;
  String? error;
  bool napsOnly = false;

  // Expose the current search and rating criteria to the controls.
  String get journalQuery => _model.journalQuery;
  int? get selectedRating => _model.selectedRating;
  bool get canSearch =>
      journalQuery.trim().isNotEmpty || selectedRating != null;

  // Store the current note query and invalidate previously submitted results.
  void updateJournalQuery(String query) {
    _model.journalQuery = query;
    _searchSubmitted = false;
    _model.clearMatchedDays();
    notifyListeners();
  }

  // Store an exact 0–5 rating, or null for Any, and wait for Search to apply it.
  void setSelectedRating(int? rating) {
    if (rating != null && (rating < 0 || rating > 5)) {
      throw ArgumentError.value(
        rating,
        'rating',
        'Must be 0–5 or null for Any',
      );
    }
    _model.selectedRating = rating;
    _searchSubmitted = false;
    _model.clearMatchedDays();
    notifyListeners();
  }

  // Search current-month journal notes and apply the selected rating as well.
  void search() {
    if (!canSearch) {
      clearMatchingDays();
      return;
    }
    _searchSubmitted = true;
    _applySearch();
    notifyListeners();
  }

  void _applySearch() {
    if (!_searchSubmitted || !canSearch) {
      _model.clearMatchedDays();
      return;
    }
    _model.replaceMatchedDays(
      _model.matchingSleepDays(query: journalQuery, rating: selectedRating),
    );
  }

  // The view asks only whether a date matches; it does not perform searches.
  bool isMatchedDay(DateTime day) => _model.isMatchedDay(day);

  // INTEGRATION: after journal search and rating filtering, pass the final matching
  // dates here. If both controls are active, pass dates satisfying both criteria.
  // This updates highlights only; it never queries or edits Day Overview data.
  void showMatchingDays(Iterable<DateTime> days) {
    _model.replaceMatchedDays(days);
    notifyListeners();
  }

  // Restore ordinary sleep colors when results are dismissed or criteria cleared.
  void clearMatchingDays() {
    _searchSubmitted = false;
    _model.clearMatchedDays();
    notifyListeners();
  }

  // Pass the displayed month's totals to the separate chart model without
  // mixing chart calculations into calendar navigation or search highlights.
  BarChartModel get monthlyChart => BarChartModel(
    month: displayedMonth,
    daily: {
      for (final entry in _model.dailyHours.entries)
        if (entry.key.year == displayedMonth.year &&
            entry.key.month == displayedMonth.month)
          entry.key.day: entry.value,
    },
  );

  // Provide duration categories while keeping color choices in the view.
  SleepDurationBand bandForDay(DateTime day) => _model.bandForDay(day);
  bool hasNap(DateTime day) => _model.hasNap(day);
  List<NapLog> napLogsForDay(DateTime day) =>
      List.unmodifiable(_model.dailyNapLogs[day.day] ?? const <NapLog>[]);
  int get napCount => _model.napCount;
  int get napDurationSeconds => _model.napDurationSeconds;
  int get caffeineMilligrams => _model.caffeineMilligrams;
  Map<int, int> get dailyCaffeineMilligrams =>
      Map.unmodifiable(_model.dailyCaffeineMilligrams);
  List<CaffeineLog> caffeineLogsForDay(DateTime day) => List.unmodifiable(
    _model.dailyCaffeineLogs[day.day] ?? const <CaffeineLog>[],
  );

  void setNapsOnly(bool value) {
    napsOnly = value;
    notifyListeners();
  }

  // Replace the old month subscription and discard any late results from it.
  void loadMonth() {
    final version = ++_loadVersion;
    _sleepSubscription?.cancel();
    _napSubscription?.cancel();
    _caffeineSubscription?.cancel();
    _model.replaceLogs(const []);
    _model.clearMatchedDays();
    _model.napDays.clear();
    _model.dailyNapLogs.clear();
    _model.napCount = 0;
    _model.napDurationSeconds = 0;
    _model.caffeineMilligrams = 0;
    _model.dailyCaffeineMilligrams.clear();
    _model.dailyCaffeineLogs.clear();
    _loadedSections.clear();
    loading = true;
    error = null;
    notifyListeners();
    try {
      _sleepSubscription = _model
          .watchMonth(displayedMonth)
          .listen(
            (logs) {
              if (version != _loadVersion) return;
              _model.replaceLogs(logs);
              _applySearch();
              _finishLoad(version, 'sleep');
            },
            onError: (Object failure) {
              if (version != _loadVersion) return;
              _model.dailyHours.clear();
              _failLoad(version, 'sleep');
            },
          );
      _napSubscription = _model
          .watchNapsMonth(displayedMonth)
          .listen(
            (logs) {
              if (version != _loadVersion) return;
              _model.replaceNaps(logs);
              _finishLoad(version, 'naps');
            },
            onError: (Object failure) {
              if (version != _loadVersion) return;
              _model.napDays.clear();
              _model.dailyNapLogs.clear();
              _model.napCount = 0;
              _model.napDurationSeconds = 0;
              _failLoad(version, 'naps');
            },
          );
      _caffeineSubscription = _model
          .watchCaffeineMonth(displayedMonth)
          .listen(
            (logs) {
              if (version != _loadVersion) return;
              _model.replaceCaffeineLogs(logs);
              _finishLoad(version, 'caffeine');
            },
            onError: (Object failure) {
              if (version != _loadVersion) return;
              _model.caffeineMilligrams = 0;
              _model.dailyCaffeineMilligrams.clear();
              _model.dailyCaffeineLogs.clear();
              _failLoad(version, 'caffeine');
            },
          );
    } catch (_) {
      loading = false;
      error = 'Could not load this month. Please try again.';
      notifyListeners();
    }
  }

  void _finishLoad(int version, String section) {
    if (version != _loadVersion) return;
    _loadedSections.add(section);
    if (_loadedSections.length == 3) loading = false;
    notifyListeners();
  }

  void _failLoad(int version, String section) {
    if (version != _loadVersion) return;
    error = 'Could not load this month. Please try again.';
    _finishLoad(version, section);
  }

  // Cancel database updates when this presenter leaves the widget tree.
  @override
  void dispose() {
    _loadVersion++;
    _sleepSubscription?.cancel();
    _napSubscription?.cancel();
    _caffeineSubscription?.cancel();
    super.dispose();
  }

  // Expose the dates needed to render the calendar.
  DateTime get selectedDate => _model.selectedDate;
  DateTime get displayedMonth => _model.displayedMonth;

  // Record the chosen day and keep its month in sync.
  void selectDay(DateTime day) {
    final monthChanged =
        day.year != displayedMonth.year || day.month != displayedMonth.month;
    _model.selectedDate = DateTime(day.year, day.month, day.day);
    _model.displayedMonth = DateTime(day.year, day.month);
    if (monthChanged) loadMonth();
    notifyListeners();
  }

  // Browse months without changing the day the user selected.
  void showMonth(DateTime month) {
    _model.displayedMonth = DateTime(month.year, month.month);
    loadMonth();
  }

  // Move through months while staying inside the date picker's supported range.
  void moveMonth(int offset) {
    final month = DateTime(displayedMonth.year, displayedMonth.month + offset);
    if (month.isBefore(DateTime(1900)) || month.isAfter(DateTime(2200, 12))) {
      return;
    }
    showMonth(month);
  }

  // Reset both the selected date and displayed month to today.
  void selectToday() => selectDay(DateTime.now());
}
