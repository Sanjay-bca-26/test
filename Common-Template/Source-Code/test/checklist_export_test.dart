import 'package:flutter_test/flutter_test.dart';
import 'package:packwise/models/checklist_item.dart';
import 'package:packwise/models/gear_category.dart';
import 'package:packwise/models/trip.dart';
import 'package:packwise/utils/checklist_export.dart';

void main() {
  final trip = Trip(
    id: 'trip-1',
    destination: 'Kyoto, Japan',
    type: TripType.trekking,
    startsOn: DateTime(2030, 4, 10),
    endsOn: DateTime(2030, 4, 15),
  );
  const categories = [
    GearCategory(
      id: 'clothing',
      name: 'Clothing',
      iconKey: 'clothing',
      sortOrder: 1,
      isCustom: false,
    ),
  ];
  const items = [
    ChecklistItem(
      id: 'chk-1',
      tripId: 'trip-1',
      itemName: 'Rain jacket',
      quantity: 1,
      notes: 'Packable, waterproof',
      isPacked: true,
      categoryId: 'clothing',
      hasCustomCategory: false,
    ),
    ChecklistItem(
      id: 'chk-2',
      tripId: 'trip-1',
      itemName: 'Trail map',
      quantity: 2,
      notes: '',
      isPacked: false,
      categoryId: null,
      hasCustomCategory: false,
    ),
  ];

  test('buildChecklistCsv formats and escapes rows', () {
    final csv = buildChecklistCsv(
      trip: trip,
      items: items,
      categories: categories,
    );
    expect(csv, contains('Item,Quantity,Category,Status,Notes'));
    expect(csv, contains('Rain jacket,1,Clothing,Packed,"Packable, waterproof"'));
    expect(csv, contains('Trail map,2,Uncategorized,Not packed,'));
  });

  test('buildChecklistPdfBytes generates valid PDF bytes', () async {
    final bytes = await buildChecklistPdfBytes(
      trip: trip,
      items: items,
      categories: categories,
    );
    expect(bytes, isNotEmpty);
    // PDF files start with %PDF
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
