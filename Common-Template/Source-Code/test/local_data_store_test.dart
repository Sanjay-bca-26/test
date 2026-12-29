import 'package:flutter_test/flutter_test.dart';
import 'package:packwise/models/checklist_template.dart';
import 'package:packwise/models/trip.dart';
import 'package:packwise/services/checklist_service.dart';
import 'package:packwise/services/checklist_template_service.dart';
import 'package:packwise/services/dashboard_service.dart';
import 'package:packwise/services/gear_category_service.dart';
import 'package:packwise/services/gear_library_service.dart';
import 'package:packwise/services/local_auth_service.dart';
import 'package:packwise/services/local_data_store.dart';
import 'package:packwise/services/trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'local trip, checklist, category, and gear data persist across restarts',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final auth = LocalAuthService(prefs);
      await auth.signIn(
        name: 'Avery Traveler',
        email: 'avery@example.com',
      );

      final store = LocalDataStore(prefs, auth);
      final trips = LocalTripService(store);
      final checklists = LocalChecklistService(store);
      final templates = LocalChecklistTemplateService(store);
      final categories = LocalGearCategoryService(store);
      final gear = LocalGearLibraryService(store);
      final dashboard = LocalDashboardService(
        tripService: trips,
        checklistService: checklists,
      );

      final trip = await trips.createTrip(
        destination: 'Kyoto, Japan',
        type: TripType.trekking,
        startsOn: DateTime(2030, 4, 10),
        endsOn: DateTime(2030, 4, 15),
      );
      await categories.createCustomCategory(
        name: 'Camera gear',
        iconKey: 'electronics',
      );
      final cameraCategory = (await categories.loadCategories()).last;
      await gear.createItem(
        name: 'Mirrorless camera',
        notes: 'Bring spare battery',
        isEssential: true,
        category: cameraCategory,
      );
      await checklists.createItem(
        tripId: trip.id,
        itemName: 'Passport',
        quantity: 1,
        notes: '',
        category: null,
      );
      await templates.createTemplate(
        name: 'Weekend basics',
        description: 'A short-trip checklist',
        items: const [
          ChecklistTemplateItemDraft(itemName: 'Socks', quantity: 2),
        ],
      );

      final initialSummary = await dashboard.loadSummary();
      expect(initialSummary.totalTrips, 1);
      expect(initialSummary.totalItems, 1);
      expect(initialSummary.packedItems, 0);

      final reloadedAuth = LocalAuthService(prefs);
      final reloadedStore = LocalDataStore(prefs, reloadedAuth);
      expect(
        (await LocalTripService(reloadedStore).loadTrips()).single.destination,
        'Kyoto, Japan',
      );
      expect(
        (await LocalGearCategoryService(
          reloadedStore,
        ).loadCategories()).any((category) => category.name == 'Camera gear'),
        isTrue,
      );
      expect(
        (await LocalGearLibraryService(reloadedStore).loadItems()).single.name,
        'Mirrorless camera',
      );
      expect(
        (await LocalChecklistService(reloadedStore).loadItems(trip.id))
            .single
            .itemName,
        'Passport',
      );
      expect(
        (await LocalChecklistTemplateService(
          reloadedStore,
        ).loadTemplates()).single.items.single.itemName,
        'Socks',
      );

      await reloadedAuth.signOut();
      expect(reloadedAuth.isLoggedIn, isFalse);
      await reloadedAuth.signIn(
        name: 'Avery Traveler',
        email: 'avery@example.com',
      );
      expect(reloadedAuth.isLoggedIn, isTrue);
      final resumedStore = LocalDataStore(prefs, reloadedAuth);
      expect(
        (await LocalTripService(resumedStore).loadTrips()).single.destination,
        'Kyoto, Japan',
      );
      expect(
        (await LocalGearLibraryService(resumedStore).loadItems()).single.name,
        'Mirrorless camera',
      );

      await auth.dispose();
      await reloadedAuth.dispose();
    },
  );
}
