import 'package:flutter_test/flutter_test.dart';
import 'package:packwise/models/checklist_template.dart';

void main() {
  test('parses template with nested items', () {
    final item = ChecklistTemplateItem.fromJson({
      'id': 'item-1',
      'template_id': 'tpl-1',
      'item_name': 'Rain jacket',
      'quantity': 1,
      'notes': 'Packable shell',
      'sort_order': 0,
      'category_slug': 'clothing',
      'custom_category_id': null,
    });
    final template = ChecklistTemplate.fromJson({
      'id': 'tpl-1',
      'name': 'Weekend Hiking',
      'description': 'Light mountain gear',
    }, items: [item]);

    expect(template.id, 'tpl-1');
    expect(template.name, 'Weekend Hiking');
    expect(template.description, 'Light mountain gear');
    expect(template.itemCount, 1);
    expect(template.items.single.itemName, 'Rain jacket');
    expect(template.items.single.categoryId, 'clothing');
  });
}
