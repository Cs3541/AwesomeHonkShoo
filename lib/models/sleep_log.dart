import 'package:cloud_firestore/cloud_firestore.dart';

class SleepLog {
  const SleepLog({
    required this.id,
    required this.start,
    required this.end,
    this.notes = '',
    this.stars = 3,
    this.tiedDate,
    this.hasEndTime = true,
  });

  final String id;
  final DateTime start;
  final DateTime end;
  final String notes;
  final int stars;
  final DateTime? tiedDate;
  final bool hasEndTime;

  // Attribute an overnight sleep to the day the user woke up.
  DateTime get day => DateTime(end.year, end.month, end.day);
  DateTime get calendarDay {
    final date = tiedDate ?? start;
    return DateTime(date.year, date.month, date.day);
  }

  double get hours => end.difference(start).inMinutes / 60;

  factory SleepLog.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final start = (data['start'] as Timestamp).toDate();
    final endValue = data['end'];
    return SleepLog(
      id: doc.id,
      start: start,
      end: endValue is Timestamp ? endValue.toDate() : start,
      notes: data['notes'] as String? ?? '',
      stars: (data['stars'] as num?)?.toInt() ?? 3,
      tiedDate: (data['tiedDate'] as Timestamp?)?.toDate(),
      hasEndTime: endValue is Timestamp,
    );
  }

  Map<String, dynamic> toMap() => {
    'start': Timestamp.fromDate(start),
    'end': Timestamp.fromDate(end),
    'notes': notes,
  };
}
