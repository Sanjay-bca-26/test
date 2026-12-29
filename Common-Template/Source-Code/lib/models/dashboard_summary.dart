class DashboardSummary {
  const DashboardSummary({
    required this.totalTrips,
    required this.totalItems,
    required this.packedItems,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final totalTrips = _count(json, 'total_trips');
    final totalItems = _count(json, 'total_items');
    final packedItems = _count(json, 'packed_items');
    if (packedItems > totalItems) {
      throw const FormatException(
        'Dashboard packed item count exceeds the total item count.',
      );
    }

    return DashboardSummary(
      totalTrips: totalTrips,
      totalItems: totalItems,
      packedItems: packedItems,
    );
  }

  final int totalTrips;
  final int totalItems;
  final int packedItems;

  int get itemsToPack => totalItems - packedItems;
  int get progressPercent =>
      totalItems == 0 ? 0 : (packedItems / totalItems * 100).round();
  double get progress => totalItems == 0 ? 0 : packedItems / totalItems;

  static int _count(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! int || value < 0) {
      throw FormatException(
        'Dashboard summary field "$key" must be a non-negative integer.',
      );
    }
    return value;
  }
}
