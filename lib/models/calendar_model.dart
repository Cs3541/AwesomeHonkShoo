// Reads persisted sleep logs while keeping Firebase access out of the view.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'sleep_log.dart';
import 'nap_log_model.dart';
import 'caffeine_log_model.dart';

// Describes duration bands without attaching Flutter colors to the model.
enum SleepDurationBand { noData, underSix, sixToSeven, sevenToNine, overNine }

// Keep the sleep-duration thresholds consistent across the calendar and charts.
SleepDurationBand sleepDurationBandForHours(double? hours) {
  if (hours == null) return SleepDurationBand.noData;
  if (hours < 6) return SleepDurationBand.underSix;
  if (hours < 7) return SleepDurationBand.sixToSeven;
  if (hours <= 9) return SleepDurationBand.sevenToNine;
  return SleepDurationBand.overNine;
}

// Stores the selected date and displayed month without depending on Flutter.
class CalendarModel {
  // Open the calendar at today's date unless an initial date is supplied.
  CalendarModel({DateTime? initialDate}) {
    final day = initialDate ?? DateTime.now();
    selectedDate = DateTime(day.year, day.month, day.day);
    displayedMonth = DateTime(day.year, day.month);
  }

  late DateTime selectedDate;
  late DateTime displayedMonth;

  // Hold draft search controls until journal and rating data are connected.
  String journalQuery = '';
  // Null means Any; zero is a distinct selectable rating for future data.
  int? selectedRating;

  // Keep result dates separate from sleep totals so clearing results restores sleep colors.
  final Set<DateTime> _matchedDays = {};

  // Future search/filter code supplies its final matching dates here, across any months.
  void replaceMatchedDays(Iterable<DateTime> days) {
    _matchedDays
      ..clear()
      ..addAll(days.map((day) => DateTime(day.year, day.month, day.day)));
  }

  // Compare calendar dates only so timestamps with a time component still match.
  bool isMatchedDay(DateTime day) =>
      _matchedDays.contains(DateTime(day.year, day.month, day.day));

  // Remove result markers without changing selection or recorded sleep data.
  void clearMatchedDays() => _matchedDays.clear();

  // Store totals by wake-up date; missing dates remain distinct from zero hours.
  final Map<DateTime, double> dailyHours = {};
  final Set<DateTime> napDays = {};
  final Map<int, List<NapLog>> dailyNapLogs = {};
  int napCount = 0;
  int napDurationSeconds = 0;
  int caffeineMilligrams = 0;
  final Map<int, int> dailyCaffeineMilligrams = {};
  final Map<int, List<CaffeineLog>> dailyCaffeineLogs = {};
  List<SleepLog> _monthLogs = const [];

  // Query sleep sessions by bedtime date so journal entries are included even
  // before a tiedDate field is written.
  Stream<List<SleepLog>> watchMonth(DateTime month) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(const <SleepLog>[]);
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('newSleepLog')
        .where('start', isGreaterThanOrEqualTo: Timestamp.fromDate(month))
        .where(
          'start',
          isLessThan: Timestamp.fromDate(DateTime(month.year, month.month + 1)),
        )
        .orderBy('start')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(SleepLog.fromDocument).toList());
  }

  // Load naps by the day they ended, matching the nap calendar marker date.
  Stream<List<NapLog>> watchNapsMonth(DateTime month) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(const <NapLog>[]);
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('napLogs')
        .where('end', isGreaterThanOrEqualTo: Timestamp.fromDate(month))
        .where(
          'end',
          isLessThan: Timestamp.fromDate(DateTime(month.year, month.month + 1)),
        )
        .orderBy('end')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(NapLog.fromDocument).toList());
  }

  // Load caffeine totals by the recorded intake date.
  Stream<List<CaffeineLog>> watchCaffeineMonth(DateTime month) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(const <CaffeineLog>[]);
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('caffeineLogs')
        .where('intakeTime', isGreaterThanOrEqualTo: Timestamp.fromDate(month))
        .where(
          'intakeTime',
          isLessThan: Timestamp.fromDate(DateTime(month.year, month.month + 1)),
        )
        .orderBy('intakeTime')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(CaffeineLog.fromDocument).toList(),
        );
  }

  // Sum multiple sleep sessions attributed to the same wake-up date.
  void replaceLogs(List<SleepLog> logs) {
    _monthLogs = List.unmodifiable(logs);
    dailyHours.clear();
    for (final log in logs) {
      if (!log.hasEndTime) continue;
      if (!log.hours.isFinite || log.hours < 0) continue;
      dailyHours.update(
        log.day,
        (hours) => hours + log.hours,
        ifAbsent: () => log.hours,
      );
    }
  }

  // Return calendar dates matching the active note text and/or star rating.
  Iterable<DateTime> matchingSleepDays({
    required String query,
    required int? rating,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty && rating == null) return const [];

    return _monthLogs
        .where((log) {
          final matchesNotes =
              normalizedQuery.isEmpty ||
              log.notes.toLowerCase().contains(normalizedQuery);
          final matchesRating = rating == null || log.stars == rating;
          return matchesNotes && matchesRating;
        })
        .map((log) => log.calendarDay);
  }

  void replaceNaps(List<NapLog> logs) {
    napDays.clear();
    dailyNapLogs.clear();
    napCount = logs.length;
    napDurationSeconds = 0;
    for (final log in logs) {
      napDays.add(log.day);
      dailyNapLogs.putIfAbsent(log.day.day, () => []).add(log);
      final seconds = log.end.difference(log.start).inSeconds;
      if (seconds > 0) napDurationSeconds += seconds;
    }
    for (final dayLogs in dailyNapLogs.values) {
      dayLogs.sort((a, b) => a.start.compareTo(b.start));
    }
  }

  void replaceCaffeineLogs(List<CaffeineLog> logs) {
    dailyCaffeineMilligrams.clear();
    dailyCaffeineLogs.clear();
    caffeineMilligrams = 0;
    for (final log in logs) {
      dailyCaffeineMilligrams.update(
        log.intakeTime.day,
        (total) => total + log.quantityMg,
        ifAbsent: () => log.quantityMg,
      );
      dailyCaffeineLogs.putIfAbsent(log.intakeTime.day, () => []).add(log);
      caffeineMilligrams += log.quantityMg;
    }
    for (final dayLogs in dailyCaffeineLogs.values) {
      dayLogs.sort((a, b) => a.intakeTime.compareTo(b.intakeTime));
    }
  }

  bool hasNap(DateTime day) =>
      napDays.contains(DateTime(day.year, day.month, day.day));

  // Classify recorded hours using the same boundaries displayed in the legend.
  SleepDurationBand bandForDay(DateTime day) {
    final hours = dailyHours[DateTime(day.year, day.month, day.day)];
    return sleepDurationBandForHours(hours);
  }
}
