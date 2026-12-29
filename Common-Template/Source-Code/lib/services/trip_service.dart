import '../models/trip.dart';
import 'local_data_store.dart';

abstract interface class TripService {
  Future<List<Trip>> loadTrips();
  Future<Trip> createTrip({
    required String destination,
    required TripType type,
    required DateTime startsOn,
    required DateTime endsOn,
  });
  Future<void> updateTrip({
    required String id,
    required String destination,
    required TripType type,
    required DateTime startsOn,
    required DateTime endsOn,
  });
  Future<void> deleteTrip(String id);
}

class LocalTripService implements TripService {
  const LocalTripService(this._store);

  final LocalDataStore _store;

  @override
  Future<List<Trip>> loadTrips() async {
    final trips = _store.readRows('trips').map(Trip.fromJson).toList()
      ..sort((a, b) {
        final aStart = a.startsOn;
        final bStart = b.startsOn;
        if (aStart == null) return bStart == null ? 0 : 1;
        if (bStart == null) return -1;
        return aStart.compareTo(bStart);
      });
    return trips;
  }

  @override
  Future<Trip> createTrip({
    required String destination,
    required TripType type,
    required DateTime startsOn,
    required DateTime endsOn,
  }) async {
    final trip = Trip(
      id: _store.newId(),
      destination: destination.trim(),
      type: type,
      startsOn: startsOn,
      endsOn: endsOn,
    );
    final trips = _store.readRows('trips')..add(_toRow(trip));
    await _store.writeRows('trips', trips);
    return trip;
  }

  @override
  Future<void> updateTrip({
    required String id,
    required String destination,
    required TripType type,
    required DateTime startsOn,
    required DateTime endsOn,
  }) async {
    final trips = _store.readRows('trips');
    final index = trips.indexWhere((row) => row['id'] == id);
    if (index < 0) throw StateError('The selected trip no longer exists.');
    trips[index] = _toRow(
      Trip(
        id: id,
        destination: destination.trim(),
        type: type,
        startsOn: startsOn,
        endsOn: endsOn,
      ),
    );
    await _store.writeRows('trips', trips);
  }

  @override
  Future<void> deleteTrip(String id) async {
    final trips = _store.readRows('trips')
      ..removeWhere((row) => row['id'] == id);
    await _store.writeRows('trips', trips);

    final checklists = _store.readRows('checklist_items')
      ..removeWhere((row) => row['trip_id'] == id);
    await _store.writeRows('checklist_items', checklists);
  }

  Map<String, dynamic> _toRow(Trip trip) => {
    'id': trip.id,
    'destination': trip.destination,
    'trip_type': trip.type.databaseValue,
    'starts_on': _dateOnly(trip.startsOn),
    'ends_on': _dateOnly(trip.endsOn),
  };

  String? _dateOnly(DateTime? date) {
    if (date == null) return null;
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
