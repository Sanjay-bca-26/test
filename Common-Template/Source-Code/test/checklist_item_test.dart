import 'package:flutter_test/flutter_test.dart';
import 'package:packwise/models/checklist_item.dart';

void main() {
  test('parses checklist item with quantity, category, and notes', () {
    final item = ChecklistItem.fromJson({
      'id': 'chk-1',
      'trip_id': 'trip-1',
      'gear_item_id': null,
      'item_name': 'Hiking socks',
      'quantity': 3,
      'notes': 'Merino wool',
      'is_packed': false,
      'sort_order': 0,
      'category_slug': 'clothing',
      'custom_category_id': null,
    });

    expect(item.id, 'chk-1');
    expect(item.tripId, 'trip-1');
    expect(item.itemName, 'Hiking socks');
    expect(item.quantity, 3);
    expect(item.notes, 'Merino wool');
    expect(item.isPacked, isFalse);
    expect(item.categoryId, 'clothing');
    expect(item.hasCustomCategory, isFalse);
  });

  test('defaults quantity and notes when omitted', () {
    final item = ChecklistItem.fromJson({
      'id': 'chk-2',
      'trip_id': 'trip-1',
      'item_name': 'Passport',
      'is_packed': true,
      'category_slug': null,
      'custom_category_id': 'custom-1',
    });

    expect(item.quantity, 1);
    expect(item.notes, '');
    expect(item.categoryId, 'custom-1');
    expect(item.hasCustomCategory, isTrue);
  });
}
