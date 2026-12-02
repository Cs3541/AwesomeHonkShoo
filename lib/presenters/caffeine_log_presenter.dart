import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/caffeine_log_model.dart';

class CaffeineLogPresenter extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  List<CaffeineLog> logs = const [];
  bool loading = true;
  String? error;

  void loadLogs() {
    final user = _auth.currentUser;
    if (user == null) {
      loading = false;
      error = 'Sign in to view caffeine logs.';
      notifyListeners();
      return;
    }

    _subscription?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    _subscription = _db
        .collection('users')
        .doc(user.uid)
        .collection('caffeineLogs')
        .orderBy('intakeTime', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            logs = snapshot.docs.map(CaffeineLog.fromDocument).toList();
            loading = false;
            error = null;
            notifyListeners();
          },
          onError: (Object failure) {
            loading = false;
            error = 'Could not load caffeine logs.';
            notifyListeners();
          },
        );
  }

  Future<void> saveLog({
    required DateTime intakeTime,
    required int quantityMg,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await _db.collection('users').doc(user.uid).collection('caffeineLogs').add({
      'intakeTime': Timestamp.fromDate(intakeTime),
      'quantityMg': quantityMg,
    });
  }

  Future<void> updateLog({
    required String id,
    required DateTime intakeTime,
    required int quantityMg,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('caffeineLogs')
        .doc(id)
        .update({
          'intakeTime': Timestamp.fromDate(intakeTime),
          'quantityMg': quantityMg,
        });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
