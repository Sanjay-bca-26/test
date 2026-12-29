enum TripType {
  trekking('trekking', 'Trekking'),
  beach('beach', 'Beach'),
  business('business', 'Business'),
  camping('camping', 'Camping'),
  familyVacation('family_vacation', 'Family Vacation'),
  roadTrip('road_trip', 'Road Trip'),
  other('other', 'Other');

  const TripType(this.databaseValue, this.label);

  final String databaseValue;
  final String label;

  static TripType fromDatabase(String value) {
    return TripType.values.firstWhere(
      (type) => type.databaseValue == value,
      orElse: () => throw FormatException('Unknown trip type "$value".'),
    );
  }
}

class Trip {
  const Trip({
    required this.id,
    required this.destination,
    required this.type,
    required this.startsOn,
    required this.endsOn,
  });

  factory Trip.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final destination = json['destination'];
    final type = json['trip_type'];
    final startValue = json['starts_on'];
    final endValue = json['ends_on'];
    if (id is! String ||
        destination is! String ||
        type is! String ||
        (startValue != null && startValue is! String) ||
        (endValue != null && endValue is! String)) {
      throw const FormatException('Saved trip data is invalid.');
    }

    return Trip(
      id: id,
      destination: destination,
      type: TripType.fromDatabase(type),
      startsOn: startValue == null ? null : DateTime.parse(startValue),
      endsOn: endValue == null ? null : DateTime.parse(endValue),
    );
  }

  final String id;
  final String destination;
  final TripType type;
  final DateTime? startsOn;
  final DateTime? endsOn;
}
