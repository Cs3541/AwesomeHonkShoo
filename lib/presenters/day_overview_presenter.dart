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

    // 1. PRIORITIZE: Check the top-level newSleepLog collection first
    Map<String, dynamic>? legacy;
    try {
      legacy = await _legacyDayFor(userId, day);
    } catch (_) {
      // Handle potential permission or network issues gracefully
    }

    // 2. FALLBACK: If no newSleepLog entry exists, query the user-scoped sleepLogs subcollection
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
      // very suspicious code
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

    // If we found a record in newSleepLog, use it as the primary data source
    if (legacy != null) {
      final legacyStart = _dateValue(legacy['start']);
      final legacyEnd = _dateValue(legacy['end']);
      final start = legacyStart ?? day;
      final end = legacyEnd ?? start;

      return DayOfSleep(
        id: (legacy['id'] as String?) ?? day.toIso8601String().substring(0, 10),
        start: start,
        end: end,
        tiedDate: day,
        screenTime: _intValue(legacy['screenTime']) ?? 0,
        stars: _intValue(legacy['stars']) ?? 3,
        sleepDurationMinutes: (legacyStart != null && legacyEnd != null)
            ? legacyEnd.difference(legacyStart).inMinutes
            : 0,
        hasRecordedBedtime: legacyStart != null,
        notes: (legacy['notes'] as String?)?.trim().isNotEmpty == true
            ? legacy['notes'] as String
            : sleepNotes.join('\n'),
      );
    }

    final start = earliestStart ?? day;
    final end = latestEnd ?? start.add(Duration(minutes: sleepMinutes));

    return DayOfSleep(
      id: day.toIso8601String().substring(0, 10),
      start: start,
      end: end,
      tiedDate: day,
      screenTime: 0, // Default since fallback has no screenTime
      stars: 3, // Default rating
      sleepDurationMinutes: sleepMinutes,
      hasRecordedBedtime: earliestStart != null,
      notes: sleepNotes.join('\n'),
    );
  }

  static Future<Map<String, dynamic>?> _legacyDayFor(
    String userId,
    DateTime day,
  ) async {
    final docId = day.toIso8601String().substring(0, 10);

    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('newSleepLog')
        .doc(docId)
        .get();

    if (!snapshot.exists) return null;

    return {...snapshot.data()!, 'id': snapshot.id};
  }

  static DayOfSleep _emptyDay(DateTime day) => DayOfSleep(
    id: day.toIso8601String().substring(0, 10),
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

  static Future<void> saveData({
    required DateTime start,
    required DateTime end,
    required int screenTime,
    required int stars,
    required String notes,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('No user logged in');

    final docId = start.toIso8601String().substring(0, 10);

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('newSleepLog')
        .doc(docId)
        .set({
          'start': Timestamp.fromDate(start),
          'end': Timestamp.fromDate(end),
          'tiedDate': Timestamp.fromDate(start),
          'notes': notes,
          'id': docId,
          'stars': stars,
          'screenTime': screenTime,
        });
    /*static Future<void> saveNotes(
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
    */
  }
}
