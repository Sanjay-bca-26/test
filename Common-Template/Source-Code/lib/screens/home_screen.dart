import 'package:material_ui/material_ui.dart';

import '../utils/trip_countdown.dart';
import '../models/dashboard_summary.dart';
import '../models/gear_item.dart';
import '../models/trip.dart';
import '../services/checklist_service.dart';
import '../services/checklist_share_service.dart';
import '../services/checklist_template_service.dart';
import '../services/dashboard_service.dart';
import '../services/gear_category_service.dart';
import '../services/gear_library_service.dart';
import '../services/trip_service.dart';
import 'dashboard_screen.dart';
import 'packing_screen.dart';
import 'profile_screen.dart';
import 'trips_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.checklistService,
    required this.checklistShareService,
    required this.checklistTemplateService,
    required this.dashboardService,
    required this.gearCategoryService,
    required this.gearLibraryService,
    required this.tripService,
    required this.displayName,
    required this.email,
    required this.onSignOut,
  });

  final ChecklistService checklistService;
  final ChecklistShareService checklistShareService;
  final ChecklistTemplateService checklistTemplateService;
  final DashboardService dashboardService;
  final GearCategoryService gearCategoryService;
  final GearLibraryService gearLibraryService;
  final TripService tripService;
  final String displayName;
  final String email;
  final Future<void> Function() onSignOut;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  late Future<DashboardSummary> _summaryFuture;
  DashboardAlerts _alerts = const DashboardAlerts();
  List<Trip> _trips = const [];
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _summaryFuture = widget.dashboardService.loadSummary();
    _loadAlerts();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      TripCountdown.refresh();
    }
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dashboardService != widget.dashboardService) {
      _loadSummary();
    }
  }

  void _loadSummary() {
    setState(() {
      _summaryFuture = widget.dashboardService.loadSummary();
    });
    _loadAlerts();
  }

  Future<void> _loadAlerts() async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final initial = await Future.wait([
        widget.tripService.loadTrips(),
        widget.gearLibraryService.loadItems(),
      ]);
      final trips = initial[0] as List<Trip>;
      final gearItems = initial[1] as List<GearItem>;

      final upcomingTrips = trips.where((trip) {
        final start = trip.startsOn;
        if (start == null) return false;
        final startDate = DateTime(start.year, start.month, start.day);
        final daysAway = startDate.difference(today).inDays;
        return daysAway >= 0 && daysAway <= 14;
      }).toList()
        ..sort((a, b) => a.startsOn!.compareTo(b.startsOn!));

      final checklists = await Future.wait(
        trips.map((trip) => widget.checklistService.loadItems(trip.id)),
      );
      final incompleteChecklists = <IncompleteChecklistAlert>[];
      final packedNames = <String>{};
      for (var i = 0; i < trips.length; i++) {
        final trip = trips[i];
        final items = checklists[i];
        final remaining = items.where((item) => !item.isPacked).length;
        if (remaining > 0) {
          incompleteChecklists.add(
            IncompleteChecklistAlert(
              destination: trip.destination,
              remainingCount: remaining,
            ),
          );
        }
        for (final item in items) {
          if (item.isPacked) {
            packedNames.add(item.itemName.trim().toLowerCase());
          }
        }
      }

      final unpackedEssentials = gearItems
          .where(
            (item) =>
                item.isEssential &&
                !packedNames.contains(item.name.trim().toLowerCase()),
          )
          .map((item) => item.name)
          .toList();

      if (!mounted) return;
      setState(() {
        _trips = trips;
        _alerts = DashboardAlerts(
          upcomingTrips: upcomingTrips,
          incompleteChecklists: incompleteChecklists,
          unpackedEssentials: unpackedEssentials,
        );
      });
    } catch (_) {
      // Non-blocking: keep existing alerts/summary if details fail to load.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<DashboardSummary>(
        future: _summaryFuture,
        builder: (context, snapshot) {
          final summary = snapshot.data;
          final loading =
              snapshot.connectionState == ConnectionState.waiting &&
              summary == null;
          final error = snapshot.hasError ? snapshot.error : null;

          return IndexedStack(
            index: _selectedIndex,
            children: [
                DashboardScreen(
                  displayName: widget.displayName,
                  summary: summary,
                  alerts: _alerts,
                  trips: _trips,
                isLoading: loading,
                error: error,
                onRetry: _loadSummary,
                onOpenTrips: () => _selectTab(1),
                onOpenPacking: () => _selectTab(2),
                onOpenProfile: () => _selectTab(3),
              ),
              TripsScreen(
                tripService: widget.tripService,
                checklistService: widget.checklistService,
                checklistShareService: widget.checklistShareService,
                checklistTemplateService: widget.checklistTemplateService,
                categoryService: widget.gearCategoryService,
                totalTrips: summary?.totalTrips,
                onTripsChanged: _loadSummary,
              ),
              PackingScreen(
                summary: summary,
                tripService: widget.tripService,
                checklistService: widget.checklistService,
                checklistShareService: widget.checklistShareService,
                categoryService: widget.gearCategoryService,
                gearService: widget.gearLibraryService,
                templateService: widget.checklistTemplateService,
                onChecklistChanged: _loadSummary,
                isLoading: loading,
                error: error,
                onRetry: _loadSummary,
              ),
              ProfileScreen(
                displayName: widget.displayName,
                email: widget.email,
                onSignOut: widget.onSignOut,
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.luggage_outlined),
            selectedIcon: Icon(Icons.luggage_rounded),
            label: 'Trips',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist_rounded),
            label: 'Packing',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }
}
