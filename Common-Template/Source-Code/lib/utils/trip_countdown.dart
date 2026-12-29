import 'dart:async';

import 'package:flutter/foundation.dart';

class TripCountdown {
  TripCountdown._();

  static final ValueNotifier<DateTime> ticker = ValueNotifier(DateTime.now());
  static DateTime Function() now = DateTime.now;
  static Timer? _timer;
  static int _listeners = 0;

  static void attach() {
    _listeners++;
    if (_timer == null) {
      refresh();
      _timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    }
  }

  static void detach() {
    if (_listeners > 0) _listeners--;
    if (_listeners == 0) {
      _timer?.cancel();
      _timer = null;
    }
  }

  static void refresh() {
    ticker.value = TripCountdown.now();
  }

  static int? daysRemaining(DateTime? startsOn, {DateTime? now}) {
    if (startsOn == null) return null;
    final current = now ?? TripCountdown.now();
    final departure = DateTime(startsOn.year, startsOn.month, startsOn.day);
    final today = DateTime(current.year, current.month, current.day);
    return departure.difference(today).inDays;
  }

  static String label(DateTime? startsOn, {DateTime? now}) {
    final days = daysRemaining(startsOn, now: now);
    if (days == null) return 'Departure date not set';
    if (days <= 0) return 'Trip Started';
    if (days == 1) return '1 day left';
    return '$days days left';
  }
}
