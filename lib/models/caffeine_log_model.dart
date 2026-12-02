import 'package:cloud_firestore/cloud_firestore.dart';

class CaffeineLog {
  const CaffeineLog({
    required this.id,
    required this.intakeTime,
    required this.quantityMg,
  });

  final String id;
  final DateTime intakeTime;
  final int quantityMg;

  factory CaffeineLog.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return CaffeineLog(
      id: doc.id,
      intakeTime: (data['intakeTime'] as Timestamp).toDate(),
      quantityMg: (data['quantityMg'] as num).toInt(),
    );
  }
}
