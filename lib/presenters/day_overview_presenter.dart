import 'package:awesome_honk_shoo_app/models/day_overview_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DayOverviewPresenter {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  // Load sleep duration from the same user-scoped collection used by Calendar.
  // The older top-level collection is consulted only for fields it still owns
  // (screen time, rating, and notes).
  static Future<DayOfSleep> fetchSleepDay(DateTime selectedDate) async {
    final day = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final userId = _auth.currentUser?.uid;
    if (userId == null) return _emptyDay(day);

    final sleepSnapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('sleepLogs')
        .where('end', isGreaterThanOrEqualTo: Timestamp.fromDate(day))
        .where(
          'end',
          isLessThan: Timestamp.fromDate(
            DateTime(day.year, day.month, day.day + 1),
          ),
        )
        .get();

    var sleepMinutes = 0;
    DateTime? earliestStart;
    DateTime? latestEnd;
    final sleepNotes = <String>[];
    for (final doc in sleepSnapshot.docs) {
      final data = doc.data();
      final start = _dateValue(data['start']);
      final end = _dateValue(data['end']);
      if (start != null && end != null && end.isAfter(start)) {
        sleepMinutes += end.difference(start).inMinutes;
        if (earliestStart == null || start.isBefore(earliestStart)) {
          earliestStart = start;
        }
        if (latestEnd == null || end.isAfter(latestEnd)) latestEnd = end;
      }
      final note = data['notes'] as String?;
      if (note != null && note.trim().isNotEmpty) sleepNotes.add(note.trim());
    }

    Map<String, dynamic>? legacy;
    try {
      legacy = await _legacyDayFor(userId, day);
    } catch (_) {
      // Older entries may be unavailable under the current Firestore rules.
    }
    final legacyStart = _dateValue(legacy?['start']);
    final legacyEnd = _dateValue(legacy?['end']);
    final start = legacyStart ?? earliestStart ?? day;
    final end =
        legacyEnd ?? latestEnd ?? start.add(Duration(minutes: sleepMinutes));
    final hasCurrentLogs = sleepSnapshot.docs.isNotEmpty;

    return DayOfSleep(
      id: (legacy?['id'] as String?) ?? 'day-${day.toIso8601String()}',
      start: start,
      end: end,
      tiedDate: day,
      screenTime: _intValue(legacy?['screenTime']) ?? 0,
      stars: _intValue(legacy?['stars']) ?? 3,
      sleepDurationMinutes: hasCurrentLogs
          ? sleepMinutes
          : (legacyStart != null && legacyEnd != null ? null : 0),
      notes: (legacy?['notes'] as String?) ?? sleepNotes.join('\n'),
    );
  }

  static Future<Map<String, dynamic>?> _legacyDayFor(
    String userId,
    DateTime day,
  ) async {
    final snapshot = await _firestore
        .collection('newSleepLog')
        .where('userId', isEqualTo: userId)
        .get();

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final tiedDate = _dateValue(data['tiedDate']);
      if (tiedDate != null &&
          tiedDate.year == day.year &&
          tiedDate.month == day.month &&
          tiedDate.day == day.day) {
        return {...data, 'id': data['id'] ?? doc.id};
      }
    }
    return null;
  }

  static DayOfSleep _emptyDay(DateTime day) => DayOfSleep(
    id: 'day-${day.toIso8601String()}',
    start: day,
    end: day,
    tiedDate: day,
  );

  static DateTime? _dateValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  static Future<void> saveNotes(
    DateTime selectedDate,
    String notes,
  ) async {
    final userId = _auth.currentUser?.uid;

    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final day = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('sleepLogs')
        .where(
          'end',
          isGreaterThanOrEqualTo: Timestamp.fromDate(day),
        )
        .where(
          'end',
          isLessThan: Timestamp.fromDate(
            DateTime(
              day.year,
              day.month,
              day.day + 1,
            ),
          ),
        )
        .orderBy('end', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      throw Exception('No sleep session found for this day');
    }

    await snapshot.docs.first.reference.update({
      'notes': notes.trim(),
    });
  }
}
