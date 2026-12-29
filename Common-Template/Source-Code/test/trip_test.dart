import 'package:flutter_test/flutter_test.dart';
import 'package:packwise/models/trip.dart';

void main() {
  test('accepts existing trips without travel dates', () {
    final trip = Trip.fromJson({
      'id': 'trip-1',
      'destination': 'Kyoto, Japan',
      'trip_type': 'other',
      'starts_on': null,
      'ends_on': null,
    });

    expect(trip.startsOn, isNull);
    expect(trip.endsOn, isNull);
    expect(trip.type, TripType.other);
  });
}
