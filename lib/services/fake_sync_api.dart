import 'dart:math';

import '../models/visit.dart';

class FakeSyncApi {
  final _random = Random();

  Future<void> uploadVisit(Visit visit) async {
    await Future<void>.delayed(const Duration(seconds: 1));
    if (_random.nextDouble() >= 0.7) {
      throw StateError('Simulated upload failure');
    }
  }
}
