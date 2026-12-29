import 'dart:async' show StreamController;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:packwise/app.dart';
import 'package:packwise/models/checklist_item.dart';
import 'package:packwise/models/checklist_share.dart';
import 'package:packwise/models/checklist_template.dart';
import 'package:packwise/models/dashboard_summary.dart';
import 'package:packwise/models/gear_category.dart';
import 'package:packwise/models/gear_item.dart';
import 'package:packwise/models/trip.dart';
import 'package:packwise/screens/home_screen.dart';
import 'package:packwise/services/checklist_service.dart';
import 'package:packwise/services/checklist_share_service.dart';
import 'package:packwise/services/checklist_template_service.dart';
import 'package:packwise/services/dashboard_service.dart';
import 'package:packwise/services/gear_category_service.dart';
import 'package:packwise/services/gear_library_service.dart';
import 'package:packwise/services/local_auth_service.dart';
import 'package:packwise/services/trip_service.dart';
import 'package:packwise/theme/app_theme.dart';
import 'package:packwise/utils/trip_countdown.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('dashboard displays trip and packing metrics', (tester) async {
    await _pumpHome(tester);

    expect(find.text('PackWise'), findsOneWidget);
    expect(find.text('Welcome back,'), findsOneWidget);
    expect(find.text('Total trips'), findsOneWidget);
    expect(find.text('Packed items'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('total-trips-value'))).data,
      '3',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('packed-items-value'))).data,
      '2',
    );
    expect(find.text('40%'), findsOneWidget);
  });

  testWidgets('notification panel reflects outstanding checklist items', (
    tester,
  ) async {
    await _pumpHome(tester);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Packing reminder'), findsOneWidget);
    expect(find.text('You have 3 items left to pack.'), findsOneWidget);
  });

  testWidgets('bottom navigation opens trips, packing, and profile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpHome(tester);

    await tester.tap(find.text('Trips'));
    await tester.pumpAndSettle();
    expect(find.text('My trips'), findsOneWidget);
    expect(find.text('3 total trips'), findsOneWidget);

    await tester.tap(find.text('Packing'));
    await tester.pumpAndSettle();
    expect(find.text('Packing overview'), findsOneWidget);
    expect(find.text('2 packed · 3 left · 5 total'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('Avery Traveler'), findsOneWidget);
    expect(find.text('avery@example.com'), findsOneWidget);
  });

  testWidgets('profile Settings Logout action signs out the user', (
    tester,
  ) async {
    var signedOut = false;
    await _pumpHome(tester, onSignOut: () async => signedOut = true);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('Logout'));
    await tester.pump();

    expect(signedOut, isTrue);
  });

  testWidgets('dashboard fits a mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpHome(tester);

    expect(find.text('View trips'), findsOneWidget);
    expect(find.text('Packing progress'), findsOneWidget);
  });

  testWidgets('packing categories include defaults and support custom types', (
    tester,
  ) async {
    final categoryService = _FakeGearCategoryService();
    await _pumpHome(tester, categoryService: categoryService);
    await tester.tap(find.text('Packing'));
    await tester.pumpAndSettle();

    expect(find.text('Clothing'), findsOneWidget);
    expect(find.text('Footwear'), findsOneWidget);
    expect(find.text('Electronics'), findsOneWidget);
    expect(find.text('Toiletries'), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('Accessories'), findsOneWidget);
    expect(find.byIcon(Icons.devices_rounded), findsOneWidget);

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Camera gear');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(categoryService.categories.last.name, 'Camera gear');
    expect(find.text('Camera gear'), findsOneWidget);
  });

  testWidgets('Gear Library supports create, edit, delete, and search', (
    tester,
  ) async {
    final gearService = _FakeGearLibraryService()
      ..items.addAll([
        const GearItem(
          id: 'gear-1',
          name: 'Passport',
          notes: 'Keep in day bag',
          isEssential: true,
          categoryId: 'documents',
          hasCustomCategory: false,
        ),
        const GearItem(
          id: 'gear-2',
          name: 'USB charger',
          notes: '',
          isEssential: false,
          categoryId: 'tech',
          hasCustomCategory: false,
        ),
      ]);
    await _pumpHome(tester, gearService: gearService);
    await tester.tap(find.text('Packing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Gear Library'));
    await tester.pumpAndSettle();

    expect(find.text('Passport'), findsOneWidget);
    expect(find.text('USB charger'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'passport');
    await tester.pumpAndSettle();
    expect(find.text('Passport'), findsOneWidget);
    expect(find.text('USB charger'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add gear item'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Travel adapter');
    await tester.enterText(find.byType(TextFormField).last, 'Universal plug');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Electronics').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add item'));
    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();
    expect(gearService.items.last.name, 'Travel adapter');
    expect(gearService.items.last.categoryId, 'tech');

    await tester.tap(find.byTooltip('Actions for Travel adapter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Compact travel adapter',
    );
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(gearService.items.last.name, 'Compact travel adapter');

    await tester.tap(find.byTooltip('Actions for Compact travel adapter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(gearService.items.length, 2);
    expect(find.text('Compact travel adapter'), findsNothing);
  });

  testWidgets('trips can be viewed, added, edited, and deleted', (
    tester,
  ) async {
    final tripService = _FakeTripService()
      ..trips.add(
        Trip(
          id: 'trip-1',
          destination: 'Kyoto, Japan',
          type: TripType.trekking,
          startsOn: DateTime(2030, 4, 10),
          endsOn: DateTime(2030, 4, 15),
        ),
      );
    await _pumpHome(tester, tripService: tripService);
    await tester.tap(find.text('Trips'));
    await tester.pumpAndSettle();

    expect(find.text('Kyoto, Japan'), findsOneWidget);
    expect(find.text('Trekking'), findsOneWidget);
    await tester.tap(find.text('Kyoto, Japan'));
    await tester.pumpAndSettle();
    expect(find.text('Apr 10, 2030 – Apr 15, 2030'), findsNWidgets(2));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit Kyoto, Japan'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kyoto, Japan'),
      'Osaka, Japan',
    );
    await tester.tap(find.byType(DropdownButtonFormField<TripType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beach').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(tripService.trips.single.destination, 'Osaka, Japan');
    expect(tripService.trips.single.type, TripType.beach);

    await tester.tap(find.text('Add trip'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Nara, Japan');
    await tester.tap(find.byType(DropdownButtonFormField<TripType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Road Trip').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add trip').last);
    await tester.tap(find.text('Add trip').last);
    await tester.pumpAndSettle();
    expect(tripService.trips.length, 2);
    expect(find.text('Nara, Japan'), findsOneWidget);
    expect(tripService.trips.last.type, TripType.roadTrip);

    await tester.tap(find.byTooltip('Delete Nara, Japan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(tripService.trips.length, 1);
    expect(find.text('Nara, Japan'), findsNothing);
  });

  testWidgets('trip packing checklist supports add, toggle, edit, and remove', (
    tester,
  ) async {
    final tripService = _FakeTripService()
      ..trips.add(
        Trip(
          id: 'trip-1',
          destination: 'Kyoto, Japan',
          type: TripType.trekking,
          startsOn: DateTime(2030, 4, 10),
          endsOn: DateTime(2030, 4, 15),
        ),
      );
    final checklistService = _FakeChecklistService();

    await _pumpHome(
      tester,
      tripService: tripService,
      checklistService: checklistService,
    );
    await tester.tap(find.text('Trips'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Checklist for Kyoto, Japan'));
    await tester.pumpAndSettle();

    expect(find.text('No items in this checklist yet.'), findsOneWidget);

    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item name'),
      'Hiking socks',
    );
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Notes'),
      'Merino wool',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clothing').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add item').last);
    await tester.tap(find.text('Add item').last);
    await tester.pumpAndSettle();

    expect(checklistService.items.length, 1);
    expect(checklistService.items.single.itemName, 'Hiking socks');
    expect(checklistService.items.single.quantity, 3);
    expect(checklistService.items.single.notes, 'Merino wool');
    expect(checklistService.items.single.categoryId, 'clothing');
    expect(find.text('×3'), findsOneWidget);
    expect(find.text('Merino wool'), findsOneWidget);
    expect(find.text('0 packed · 1 remaining · 1 item'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('checklist-packed-count'))).data,
      '0',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('checklist-remaining-count')))
          .data,
      '1',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('checklist-completion-pct')))
          .data,
      '0%',
    );
    expect(find.text('Not packed'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions for Hiking socks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as packed'));
    await tester.pumpAndSettle();
    expect(checklistService.items.single.isPacked, isTrue);
    expect(find.text('1 packed · 0 remaining · 1 item'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('checklist-completion-pct')))
          .data,
      '100%',
    );
    expect(find.text('Packed'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Actions for Hiking socks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as not packed'));
    await tester.pumpAndSettle();
    expect(checklistService.items.single.isPacked, isFalse);
    expect(find.text('Not packed (1)'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions for Hiking socks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Hiking socks'),
      'Warm hiking socks',
    );
    await tester.tap(find.byTooltip('Decrease quantity'));
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(checklistService.items.single.itemName, 'Warm hiking socks');
    expect(checklistService.items.single.quantity, 2);
    expect(find.text('×2'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions for Warm hiking socks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove').last);
    await tester.pumpAndSettle();

    expect(checklistService.items, isEmpty);
    expect(find.text('No items in this checklist yet.'), findsOneWidget);
  });

  testWidgets(
    'checklist templates support save from trip, create, edit, duplicate, and delete',
    (tester) async {
      final tripService = _FakeTripService()
        ..trips.add(
          Trip(
            id: 'trip-1',
            destination: 'Kyoto, Japan',
            type: TripType.trekking,
            startsOn: DateTime(2030, 4, 10),
            endsOn: DateTime(2030, 4, 15),
          ),
        );
      final checklistService = _FakeChecklistService()
        ..items.add(
          const ChecklistItem(
            id: 'chk-1',
            tripId: 'trip-1',
            itemName: 'Daypack',
            quantity: 1,
            notes: '20L',
            isPacked: false,
            categoryId: 'accessories',
            hasCustomCategory: false,
          ),
        );
      final templateService = _FakeChecklistTemplateService();

      await _pumpHome(
        tester,
        tripService: tripService,
        checklistService: checklistService,
        templateService: templateService,
      );

      // Save trip checklist as a template
      await tester.tap(find.text('Trips'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Checklist for Kyoto, Japan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Save as template'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(templateService.templates.length, 1);
      expect(templateService.templates.single.name, 'Kyoto, Japan Checklist');
      expect(templateService.templates.single.itemCount, 1);

      // Navigate to Packing -> Checklist Templates
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Packing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Checklist Templates'));
      await tester.pumpAndSettle();
      expect(find.text('Kyoto, Japan Checklist'), findsOneWidget);

      // Duplicate template
      await tester.tap(find.byTooltip('Actions for Kyoto, Japan Checklist'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();
      expect(templateService.templates.length, 2);
      expect(find.text('Kyoto, Japan Checklist (Copy)'), findsOneWidget);

      // Edit duplicated template
      await tester.tap(
        find.byTooltip('Actions for Kyoto, Japan Checklist (Copy)'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Template name'),
        'Japan Hiking',
      );
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Japan Hiking'), findsOneWidget);

      // Delete edited template
      await tester.tap(find.byTooltip('Actions for Japan Hiking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(templateService.templates.length, 1);
      expect(find.text('Japan Hiking'), findsNothing);

      // Create new template directly
      await tester.tap(find.text('Create template'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Template name'),
        'Weekend Beach',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(templateService.templates.length, 2);
      expect(find.text('Weekend Beach'), findsOneWidget);
    },
  );

  testWidgets('applying a template to a new trip copies items independently', (
    tester,
  ) async {
    final tripService = _FakeTripService();
    final checklistService = _FakeChecklistService();
    final templateService = _FakeChecklistTemplateService()
      ..templates.add(
        const ChecklistTemplate(
          id: 'tpl-1',
          name: 'Beach Weekend',
          description: 'Sun and sand',
          items: [
            ChecklistTemplateItem(
              id: 'tpl-item-1',
              templateId: 'tpl-1',
              itemName: 'Sunscreen',
              quantity: 2,
              notes: 'SPF 50',
              categoryId: 'toiletries',
              hasCustomCategory: false,
            ),
            ChecklistTemplateItem(
              id: 'tpl-item-2',
              templateId: 'tpl-1',
              itemName: 'Swimsuit',
              quantity: 1,
              notes: '',
              categoryId: 'clothing',
              hasCustomCategory: false,
            ),
          ],
        ),
      );

    await _pumpHome(
      tester,
      tripService: tripService,
      checklistService: checklistService,
      templateService: templateService,
    );

    await tester.tap(find.text('Trips'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add trip'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Destination'),
      'Goa, India',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beach Weekend (2)').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add trip').last);
    await tester.tap(find.text('Add trip').last);
    await tester.pumpAndSettle();

    expect(tripService.trips.length, 1);
    final newTripId = tripService.trips.single.id;
    expect(checklistService.items.length, 2);
    expect(
      checklistService.items.every(
        (item) => item.tripId == newTripId && !item.isPacked,
      ),
      isTrue,
    );

    // Edit the template afterwards; existing trip checklist must stay unchanged
    await templateService.updateTemplate(
      id: 'tpl-1',
      name: 'Beach Weekend',
      description: 'Updated',
      items: const [
        ChecklistTemplateItemDraft(
          itemName: 'Beach towel',
          quantity: 1,
          notes: '',
          categoryId: 'accessories',
        ),
      ],
    );

    await tester.tap(find.byTooltip('Checklist for Goa, India'));
    await tester.pumpAndSettle();
    expect(find.text('Sunscreen'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
    expect(find.text('SPF 50'), findsOneWidget);
    expect(find.text('Swimsuit'), findsOneWidget);
    expect(find.text('Beach towel'), findsNothing);
  });

  testWidgets(
    'packing progress screen shows totals, remaining, essential items, and progress bar',
    (tester) async {
      final tripService = _FakeTripService()
        ..trips.add(
          Trip(
            id: 'trip-1',
            destination: 'Kyoto, Japan',
            type: TripType.trekking,
            startsOn: DateTime(2030, 4, 10),
            endsOn: DateTime(2030, 4, 15),
          ),
        );
      final checklistService = _FakeChecklistService()
        ..items.addAll([
          const ChecklistItem(
            id: 'chk-1',
            tripId: 'trip-1',
            itemName: 'Boots',
            quantity: 1,
            notes: '',
            isPacked: true,
            categoryId: 'footwear',
            hasCustomCategory: false,
          ),
          const ChecklistItem(
            id: 'chk-2',
            tripId: 'trip-1',
            itemName: 'Rain shell',
            quantity: 1,
            notes: '',
            isPacked: false,
            categoryId: 'clothing',
            hasCustomCategory: false,
          ),
          const ChecklistItem(
            id: 'chk-3',
            tripId: 'trip-1',
            itemName: 'Water bottle',
            quantity: 1,
            notes: '',
            isPacked: true,
            categoryId: 'accessories',
            hasCustomCategory: false,
          ),
          const ChecklistItem(
            id: 'chk-4',
            tripId: 'trip-1',
            itemName: 'Headlamp',
            quantity: 1,
            notes: '',
            isPacked: false,
            categoryId: 'tech',
            hasCustomCategory: false,
          ),
        ]);
      final gearService = _FakeGearLibraryService()
        ..items.addAll([
          const GearItem(
            id: 'gear-1',
            name: 'Passport',
            notes: 'Keep in carry-on',
            isEssential: true,
            categoryId: 'documents',
            hasCustomCategory: false,
          ),
          const GearItem(
            id: 'gear-2',
            name: 'First aid kit',
            notes: '',
            isEssential: true,
            categoryId: 'toiletries',
            hasCustomCategory: false,
          ),
          const GearItem(
            id: 'gear-3',
            name: 'Book',
            notes: '',
            isEssential: false,
            categoryId: 'accessories',
            hasCustomCategory: false,
          ),
        ]);

      await _pumpHome(
        tester,
        tripService: tripService,
        checklistService: checklistService,
        gearService: gearService,
      );

      await tester.tap(find.text('Packing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Packing Progress'));
      await tester.pumpAndSettle();

      expect(find.text('Packing Progress'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('progress-screen-percent')))
            .data,
        '50%',
      );
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const Key('progress-screen-bar')),
            )
            .value,
        0.5,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('progress-total-items'))).data,
        '4',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('progress-packed-items')))
            .data,
        '2',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('progress-remaining-items')))
            .data,
        '2',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('progress-essential-items')))
            .data,
        '2',
      );
      expect(find.text('Kyoto, Japan'), findsOneWidget);
      expect(find.text('2 packed · 2 remaining · 4 items'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Passport'), 200);
      expect(find.text('Passport'), findsOneWidget);
      expect(find.text('First aid kit'), findsOneWidget);
      expect(find.text('Book'), findsNothing);
    },
  );

  testWidgets(
    'local-only mode explains that checklist sharing is unavailable',
    (tester) async {
      final tripService = _FakeTripService()
        ..trips.add(
          Trip(
            id: 'trip-1',
            destination: 'Kyoto, Japan',
            type: TripType.trekking,
            startsOn: DateTime(2030, 4, 10),
            endsOn: DateTime(2030, 4, 15),
          ),
        );
      final shareService = _FakeChecklistShareService();

      await _pumpHome(
        tester,
        tripService: tripService,
        shareService: shareService,
      );

      await tester.tap(find.text('Trips'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Checklist for Kyoto, Japan'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Share checklist'));
      await tester.pumpAndSettle();
      expect(find.text('Sharing unavailable'), findsOneWidget);
      expect(
        find.text(
          'Sharing is unavailable in local-only mode. Your checklists stay on this device.',
        ),
        findsOneWidget,
      );
      expect(find.text('User email'), findsNothing);
    },
  );

  testWidgets(
    'trip history shows previous trips and lets users reuse old checklists',
    (tester) async {
      final tripService = _FakeTripService()
        ..trips.addAll([
          Trip(
            id: 'trip-past',
            destination: 'Reykjavik, Iceland',
            type: TripType.trekking,
            startsOn: DateTime(2024, 1, 10),
            endsOn: DateTime(2024, 1, 15),
          ),
          Trip(
            id: 'trip-future',
            destination: 'Kyoto, Japan',
            type: TripType.trekking,
            startsOn: DateTime(2030, 4, 10),
            endsOn: DateTime(2030, 4, 15),
          ),
        ]);
      final checklistService = _FakeChecklistService()
        ..items.addAll([
          const ChecklistItem(
            id: 'chk-past-1',
            tripId: 'trip-past',
            itemName: 'Thermal base layer',
            quantity: 2,
            notes: 'Merino',
            isPacked: true,
            categoryId: 'clothing',
            hasCustomCategory: false,
          ),
          const ChecklistItem(
            id: 'chk-past-2',
            tripId: 'trip-past',
            itemName: 'Wool beanie',
            quantity: 1,
            notes: '',
            isPacked: true,
            categoryId: 'accessories',
            hasCustomCategory: false,
          ),
        ]);

      await _pumpHome(
        tester,
        tripService: tripService,
        checklistService: checklistService,
      );

      await tester.tap(find.text('Trips'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trip History'));
      await tester.pumpAndSettle();

      expect(find.text('Previous trips'), findsOneWidget);
      expect(find.text('Reykjavik, Iceland'), findsOneWidget);
      expect(find.text('Kyoto, Japan'), findsNothing);
      expect(find.text('2 items saved · 2 packed'), findsOneWidget);
      expect(find.text('Thermal base layer ×2'), findsOneWidget);

      await tester.tap(find.text('Reuse checklist'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'New destination'),
        'Oslo, Norway',
      );
      await tester.tap(find.text('Create trip'));
      await tester.pumpAndSettle();

      expect(tripService.trips.length, 3);
      final newTrip = tripService.trips.last;
      expect(newTrip.destination, 'Oslo, Norway');
      final copiedItems = checklistService.items
          .where((item) => item.tripId == newTrip.id)
          .toList();
      expect(copiedItems.length, 2);
      expect(copiedItems.every((item) => !item.isPacked), isTrue);
      expect(find.text('Oslo, Norway'), findsOneWidget);
      expect(find.text('Thermal base layer'), findsOneWidget);
      expect(find.text('Wool beanie'), findsOneWidget);
    },
  );

  testWidgets(
    'trip checklist suggests items by trip type and lets users add or remove them',
    (tester) async {
      final tripService = _FakeTripService()
        ..trips.add(
          Trip(
            id: 'trip-1',
            destination: 'Goa, India',
            type: TripType.beach,
            startsOn: DateTime(2030, 4, 10),
            endsOn: DateTime(2030, 4, 15),
          ),
        );
      final checklistService = _FakeChecklistService();

      await _pumpHome(
        tester,
        tripService: tripService,
        checklistService: checklistService,
      );

      await tester.tap(find.text('Trips'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Checklist for Goa, India'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Suggested for Beach'), 200);
      expect(find.text('Suggested for Beach'), findsOneWidget);
      expect(find.text('Swimsuit ×2'), findsOneWidget);
      expect(find.text('Sun hat'), findsOneWidget);

      // Add suggestion to checklist
      await tester.tap(find.text('Swimsuit ×2'));
      await tester.pumpAndSettle();
      expect(checklistService.items.length, 1);
      expect(checklistService.items.single.itemName, 'Swimsuit');
      expect(checklistService.items.single.quantity, 2);

      // Remove/dismiss a suggestion
      await tester.tap(find.byTooltip('Remove suggestion Sun hat'));
      await tester.pumpAndSettle();
      expect(find.text('Sun hat'), findsNothing);
      expect(find.text('Restore'), findsOneWidget);

      // Restore dismissed suggestion
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Sun hat'), findsOneWidget);
    },
  );

  testWidgets(
    'notifications show upcoming trips, incomplete checklists, and unpacked essentials',
    (tester) async {
      final now = DateTime.now();
      final soon = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(const Duration(days: 3));
      final tripService = _FakeTripService()
        ..trips.add(
          Trip(
            id: 'trip-1',
            destination: 'Lisbon, Portugal',
            type: TripType.other,
            startsOn: soon,
            endsOn: soon.add(const Duration(days: 4)),
          ),
        );
      final checklistService = _FakeChecklistService()
        ..items.add(
          const ChecklistItem(
            id: 'chk-1',
            tripId: 'trip-1',
            itemName: 'Jacket',
            quantity: 1,
            notes: '',
            isPacked: false,
            categoryId: 'clothing',
            hasCustomCategory: false,
          ),
        );
      final gearService = _FakeGearLibraryService()
        ..items.add(
          const GearItem(
            id: 'gear-1',
            name: 'Passport',
            notes: '',
            isEssential: true,
            categoryId: 'documents',
            hasCustomCategory: false,
          ),
        );

      await _pumpHome(
        tester,
        tripService: tripService,
        checklistService: checklistService,
        gearService: gearService,
      );

      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();

      expect(find.text('Upcoming trip: Lisbon, Portugal'), findsOneWidget);
      expect(find.text('Starts in 3 days'), findsOneWidget);
      expect(
        find.text('Incomplete checklist: Lisbon, Portugal'),
        findsOneWidget,
      );
      expect(find.text('1 item still unpacked.'), findsOneWidget);
      expect(find.text('Unpacked essential items'), findsOneWidget);
      expect(find.text('Passport'), findsOneWidget);
    },
  );

  testWidgets(
    'checklist syncs automatically via realtime and exposes export and print',
    (tester) async {
      final tripService = _FakeTripService()
        ..trips.add(
          Trip(
            id: 'trip-1',
            destination: 'Kyoto, Japan',
            type: TripType.trekking,
            startsOn: DateTime(2030, 4, 10),
            endsOn: DateTime(2030, 4, 15),
          ),
        );
      final checklistService = _FakeChecklistService()
        ..items.add(
          const ChecklistItem(
            id: 'chk-1',
            tripId: 'trip-1',
            itemName: 'Daypack',
            quantity: 1,
            notes: '',
            isPacked: false,
            categoryId: 'accessories',
            hasCustomCategory: false,
          ),
        );

      await _pumpHome(
        tester,
        tripService: tripService,
        checklistService: checklistService,
      );

      await tester.tap(find.text('Trips'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Checklist for Kyoto, Japan'));
      await tester.pumpAndSettle();
      expect(find.text('Daypack'), findsOneWidget);
      expect(find.text('Rain cover'), findsNothing);

      // Simulate collaborator adding an item via Supabase Realtime
      checklistService.items.add(
        const ChecklistItem(
          id: 'chk-2',
          tripId: 'trip-1',
          itemName: 'Rain cover',
          quantity: 1,
          notes: 'For pack',
          isPacked: false,
          categoryId: 'accessories',
          hasCustomCategory: false,
        ),
      );
      checklistService.emitChange('trip-1');
      await tester.pumpAndSettle();
      expect(find.text('Rain cover'), findsOneWidget);

      // Export & Print menu options
      await tester.tap(find.byTooltip('Export and print'));
      await tester.pumpAndSettle();
      expect(find.text('Export PDF'), findsOneWidget);
      expect(find.text('Export CSV'), findsOneWidget);
      expect(find.text('Print'), findsOneWidget);

      await tester.tap(find.text('Export CSV'));
      await tester.pumpAndSettle();
      expect(find.text('Copy CSV'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('name and email login persists a local session until logout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final authService = LocalAuthService(prefs);
    addTearDown(authService.dispose);

    await tester.pumpWidget(
      PackWiseApp(
        authService: authService,
        checklistService: _FakeChecklistService(),
        checklistShareService: _FakeChecklistShareService(),
        checklistTemplateService: _FakeChecklistTemplateService(),
        dashboardService: _FakeDashboardService(),
        gearCategoryService: _FakeGearCategoryService(),
        gearLibraryService: _FakeGearLibraryService(),
        tripService: _FakeTripService(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Create account'), findsNothing);
    expect(find.text('Forgot password?'), findsNothing);
    expect(find.byTooltip('Show password'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'Name'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Email address'), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(authService.isLoggedIn, isFalse);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Name'),
      'Avery Traveler',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email address'),
      'not-an-email',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(authService.isLoggedIn, isFalse);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email address'),
      'avery@example.com',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('PackWise'), findsOneWidget);
    expect(find.text('Total trips'), findsOneWidget);
    expect(prefs.getBool('packwise_is_logged_in'), isTrue);

    // The local session survives app restarts.
    final restartedAuth = LocalAuthService(prefs);
    addTearDown(restartedAuth.dispose);
    expect(restartedAuth.isLoggedIn, isTrue);
    expect(restartedAuth.currentEmail, 'avery@example.com');
    expect(restartedAuth.currentDisplayName, 'Avery Traveler');

    // Logout ends the session and returns to login.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(prefs.getBool('packwise_is_logged_in'), isFalse);
  });

  testWidgets('dashboard and trip details show countdown and Trip Started', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = DateTime(2030, 4, 10);
    TripCountdown.now = () => today;
    addTearDown(() => TripCountdown.now = DateTime.now);
    final soon = today.add(const Duration(days: 3));
    final tripService = _FakeTripService()
      ..trips.addAll([
        Trip(
          id: 'trip-soon',
          destination: 'Lisbon, Portugal',
          type: TripType.other,
          startsOn: soon,
          endsOn: soon.add(const Duration(days: 4)),
        ),
        Trip(
          id: 'trip-started',
          destination: 'Kyoto, Japan',
          type: TripType.trekking,
          startsOn: today,
          endsOn: today.add(const Duration(days: 5)),
        ),
      ]);

    await _pumpHome(tester, tripService: tripService);

    expect(find.text('Trip countdown'), findsOneWidget);
    expect(find.text('3 days left'), findsWidgets);
    expect(find.text('Trip Started'), findsWidgets);

    await tester.tap(find.text('Trips'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lisbon, Portugal'));
    await tester.pumpAndSettle();
    expect(find.text('3 days left'), findsWidgets);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Checklist for Lisbon, Portugal'));
    await tester.pumpAndSettle();
    expect(find.text('3 days left'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kyoto, Japan'));
    await tester.pumpAndSettle();
    expect(find.text('Trip Started'), findsWidgets);
  });

  testWidgets('trip countdown updates automatically as departure arrives', (
    tester,
  ) async {
    final today = DateTime(2030, 4, 10);
    var fakeToday = today;
    TripCountdown.now = () => fakeToday;
    addTearDown(() => TripCountdown.now = DateTime.now);
    final tripService = _FakeTripService()
      ..trips.add(
        Trip(
          id: 'trip-tomorrow',
          destination: 'Goa, India',
          type: TripType.beach,
          startsOn: today.add(const Duration(days: 1)),
          endsOn: today.add(const Duration(days: 4)),
        ),
      );

    await _pumpHome(tester, tripService: tripService);

    expect(find.text('1 day left'), findsWidgets);
    expect(find.text('Trip Started'), findsNothing);

    Future.delayed(Duration.zero, () {
      fakeToday = today.add(const Duration(days: 1));
    });
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    expect(find.text('Trip Started'), findsWidgets);
    expect(find.text('1 day left'), findsNothing);
  });
}

Future<void> _pumpHome(
  WidgetTester tester, {
  Future<void> Function()? onSignOut,
  _FakeChecklistService? checklistService,
  _FakeChecklistShareService? shareService,
  _FakeChecklistTemplateService? templateService,
  _FakeTripService? tripService,
  _FakeGearCategoryService? categoryService,
  _FakeGearLibraryService? gearService,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: HomeScreen(
        checklistService: checklistService ?? _FakeChecklistService(),
        checklistShareService: shareService ?? _FakeChecklistShareService(),
        checklistTemplateService:
            templateService ?? _FakeChecklistTemplateService(),
        dashboardService: _FakeDashboardService(),
        gearCategoryService: categoryService ?? _FakeGearCategoryService(),
        gearLibraryService: gearService ?? _FakeGearLibraryService(),
        tripService: tripService ?? _FakeTripService(),
        displayName: 'Avery Traveler',
        email: 'avery@example.com',
        onSignOut: onSignOut ?? () async {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FakeChecklistShareService implements ChecklistShareService {
  final List<ChecklistShare> shares = [];
  int _nextId = 1;

  @override
  bool get isAvailable => false;

  @override
  String? get unavailableReason =>
      'Sharing is unavailable in local-only mode. Your checklists stay on this device.';

  @override
  Future<List<ChecklistShare>> loadShares(String tripId) async =>
      shares.where((share) => share.tripId == tripId).toList();

  @override
  Future<void> shareChecklist({
    required String tripId,
    required String email,
    required SharePermission permission,
  }) async {
    shares.add(
      ChecklistShare(
        id: 'share-${_nextId++}',
        tripId: tripId,
        sharedWithEmail: email.trim().toLowerCase(),
        permission: permission,
      ),
    );
  }

  @override
  Future<void> updatePermission({
    required String shareId,
    required SharePermission permission,
  }) async {
    final index = shares.indexWhere((share) => share.id == shareId);
    shares[index] = shares[index].copyWith(permission: permission);
  }

  @override
  Future<void> removeShare(String shareId) async {
    shares.removeWhere((share) => share.id == shareId);
  }
}

class _FakeChecklistTemplateService implements ChecklistTemplateService {
  final List<ChecklistTemplate> templates = [];
  int _nextId = 1;

  @override
  Future<List<ChecklistTemplate>> loadTemplates() async => List.of(templates);

  @override
  Future<void> createTemplate({
    required String name,
    required String description,
    List<ChecklistTemplateItemDraft> items = const [],
  }) async {
    final id = 'tpl-${_nextId++}';
    templates.add(
      ChecklistTemplate(
        id: id,
        name: name,
        description: description,
        items: [
          for (var i = 0; i < items.length; i++)
            ChecklistTemplateItem(
              id: '$id-item-$i',
              templateId: id,
              itemName: items[i].itemName,
              quantity: items[i].quantity,
              notes: items[i].notes,
              categoryId: items[i].categoryId,
              hasCustomCategory: items[i].hasCustomCategory,
              sortOrder: i,
            ),
        ],
      ),
    );
  }

  @override
  Future<void> updateTemplate({
    required String id,
    required String name,
    required String description,
    required List<ChecklistTemplateItemDraft> items,
  }) async {
    final index = templates.indexWhere((t) => t.id == id);
    templates[index] = ChecklistTemplate(
      id: id,
      name: name,
      description: description,
      items: [
        for (var i = 0; i < items.length; i++)
          ChecklistTemplateItem(
            id: '$id-item-$i',
            templateId: id,
            itemName: items[i].itemName,
            quantity: items[i].quantity,
            notes: items[i].notes,
            categoryId: items[i].categoryId,
            hasCustomCategory: items[i].hasCustomCategory,
            sortOrder: i,
          ),
      ],
    );
  }

  @override
  Future<void> duplicateTemplate(ChecklistTemplate template) async {
    await createTemplate(
      name: '${template.name} (Copy)',
      description: template.description,
      items: template.items.map((item) => item.toDraft()).toList(),
    );
  }

  @override
  Future<void> deleteTemplate(String id) async {
    templates.removeWhere((t) => t.id == id);
  }
}

class _FakeChecklistService implements ChecklistService {
  final List<ChecklistItem> items = [];
  final _changes = StreamController<String>.broadcast();
  int _nextId = 1;

  void emitChange(String tripId) {
    _changes.add(tripId);
  }

  @override
  Stream<void> watchTripChecklist(String tripId) =>
      _changes.stream.where((id) => id == tripId);

  @override
  Future<List<ChecklistItem>> loadItems(String tripId) async =>
      items.where((item) => item.tripId == tripId).toList();

  @override
  Future<void> createItem({
    required String tripId,
    required String itemName,
    required int quantity,
    required String notes,
    required GearCategory? category,
    String? gearItemId,
  }) async {
    items.add(
      ChecklistItem(
        id: 'chk-${_nextId++}',
        tripId: tripId,
        gearItemId: gearItemId,
        itemName: itemName,
        quantity: quantity,
        notes: notes,
        isPacked: false,
        categoryId: category?.id,
        hasCustomCategory: category?.isCustom ?? false,
      ),
    );
  }

  @override
  Future<void> updateItem({
    required String id,
    required String itemName,
    required int quantity,
    required String notes,
    required GearCategory? category,
  }) async {
    final index = items.indexWhere((item) => item.id == id);
    final existing = items[index];
    items[index] = existing.copyWith(
      itemName: itemName,
      quantity: quantity,
      notes: notes,
      categoryId: category?.id,
      hasCustomCategory: category?.isCustom ?? false,
    );
  }

  @override
  Future<void> togglePacked({
    required String id,
    required bool isPacked,
  }) async {
    final index = items.indexWhere((item) => item.id == id);
    items[index] = items[index].copyWith(isPacked: isPacked);
  }

  @override
  Future<void> copyTemplateToTrip({
    required String tripId,
    required ChecklistTemplate template,
  }) async {
    for (var i = 0; i < template.items.length; i++) {
      final item = template.items[i];
      items.add(
        ChecklistItem(
          id: 'chk-${_nextId++}',
          tripId: tripId,
          itemName: item.itemName,
          quantity: item.quantity,
          notes: item.notes,
          isPacked: false,
          sortOrder: i,
          categoryId: item.categoryId,
          hasCustomCategory: item.hasCustomCategory,
        ),
      );
    }
  }

  @override
  Future<void> deleteItem(String id) async {
    items.removeWhere((item) => item.id == id);
  }
}

class _FakeGearLibraryService implements GearLibraryService {
  final List<GearItem> items = [];
  int _nextId = 3;

  @override
  Future<List<GearItem>> loadItems() async => List.of(items);

  @override
  Future<void> createItem({
    required String name,
    required String notes,
    required bool isEssential,
    required GearCategory? category,
  }) async {
    items.add(
      GearItem(
        id: 'gear-${_nextId++}',
        name: name,
        notes: notes,
        isEssential: isEssential,
        categoryId: category?.id,
        hasCustomCategory: category?.isCustom ?? false,
      ),
    );
  }

  @override
  Future<void> updateItem({
    required String id,
    required String name,
    required String notes,
    required bool isEssential,
    required GearCategory? category,
  }) async {
    final index = items.indexWhere((item) => item.id == id);
    items[index] = GearItem(
      id: id,
      name: name,
      notes: notes,
      isEssential: isEssential,
      categoryId: category?.id,
      hasCustomCategory: category?.isCustom ?? false,
    );
  }

  @override
  Future<void> deleteItem(String id) async {
    items.removeWhere((item) => item.id == id);
  }
}

class _FakeGearCategoryService implements GearCategoryService {
  final List<GearCategory> categories = [
    const GearCategory(
      id: 'clothing',
      name: 'Clothing',
      iconKey: 'clothing',
      sortOrder: 1,
      isCustom: false,
    ),
    const GearCategory(
      id: 'footwear',
      name: 'Footwear',
      iconKey: 'footwear',
      sortOrder: 2,
      isCustom: false,
    ),
    const GearCategory(
      id: 'tech',
      name: 'Electronics',
      iconKey: 'electronics',
      sortOrder: 3,
      isCustom: false,
    ),
    const GearCategory(
      id: 'toiletries',
      name: 'Toiletries',
      iconKey: 'toiletries',
      sortOrder: 4,
      isCustom: false,
    ),
    const GearCategory(
      id: 'documents',
      name: 'Documents',
      iconKey: 'documents',
      sortOrder: 5,
      isCustom: false,
    ),
    const GearCategory(
      id: 'accessories',
      name: 'Accessories',
      iconKey: 'accessories',
      sortOrder: 6,
      isCustom: false,
    ),
  ];

  @override
  Future<List<GearCategory>> loadCategories() async => List.of(categories);

  @override
  Future<void> createCustomCategory({
    required String name,
    required String iconKey,
  }) async {
    categories.add(
      GearCategory(
        id: 'custom-${categories.length}',
        name: name,
        iconKey: iconKey,
        sortOrder: 1000,
        isCustom: true,
      ),
    );
  }
}

class _FakeTripService implements TripService {
  final List<Trip> trips = [];
  int _nextId = 2;

  @override
  Future<List<Trip>> loadTrips() async => List.of(trips);

  @override
  Future<Trip> createTrip({
    required String destination,
    required TripType type,
    required DateTime startsOn,
    required DateTime endsOn,
  }) async {
    final trip = Trip(
      id: 'trip-${_nextId++}',
      destination: destination,
      type: type,
      startsOn: startsOn,
      endsOn: endsOn,
    );
    trips.add(trip);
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
    final index = trips.indexWhere((trip) => trip.id == id);
    trips[index] = Trip(
      id: id,
      destination: destination,
      type: type,
      startsOn: startsOn,
      endsOn: endsOn,
    );
  }

  @override
  Future<void> deleteTrip(String id) async {
    trips.removeWhere((trip) => trip.id == id);
  }
}

class _FakeDashboardService implements DashboardService {
  @override
  Future<DashboardSummary> loadSummary() async {
    return const DashboardSummary(totalTrips: 3, totalItems: 5, packedItems: 2);
  }
}
