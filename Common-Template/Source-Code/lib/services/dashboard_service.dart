import '../models/dashboard_summary.dart';
import 'checklist_service.dart';
import 'trip_service.dart';

abstract interface class DashboardService {
  Future<DashboardSummary> loadSummary();
}

class LocalDashboardService implements DashboardService {
  const LocalDashboardService({
    required this.tripService,
    required this.checklistService,
  });

  final TripService tripService;
  final ChecklistService checklistService;

  @override
  Future<DashboardSummary> loadSummary() async {
    final trips = await tripService.loadTrips();
    final itemsByTrip = await Future.wait(
      trips.map((trip) => checklistService.loadItems(trip.id)),
    );
    final totalItems = itemsByTrip.fold<int>(
      0,
      (total, items) => total + items.length,
    );
    final packedItems = itemsByTrip.fold<int>(
      0,
      (total, items) => total + items.where((item) => item.isPacked).length,
    );
    return DashboardSummary(
      totalTrips: trips.length,
      totalItems: totalItems,
      packedItems: packedItems,
    );
  }
}
