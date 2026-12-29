import '../models/checklist_template.dart';
import 'local_data_store.dart';

abstract interface class ChecklistTemplateService {
  Future<List<ChecklistTemplate>> loadTemplates();
  Future<void> createTemplate({
    required String name,
    required String description,
    List<ChecklistTemplateItemDraft> items = const [],
  });
  Future<void> updateTemplate({
    required String id,
    required String name,
    required String description,
    required List<ChecklistTemplateItemDraft> items,
  });
  Future<void> duplicateTemplate(ChecklistTemplate template);
  Future<void> deleteTemplate(String id);
}

class LocalChecklistTemplateService implements ChecklistTemplateService {
  const LocalChecklistTemplateService(this._store);

  final LocalDataStore _store;

  @override
  Future<List<ChecklistTemplate>> loadTemplates() async {
    final templates =
        _store.readRows('checklist_templates').map((row) {
          final rawItems = row['items'] ?? const [];
          if (rawItems is! List) {
            throw const FormatException(
              'Saved checklist template items are invalid.',
            );
          }
          final items = rawItems.map((item) {
            if (item is! Map) {
              throw const FormatException(
                'Saved checklist template item is invalid.',
              );
            }
            return ChecklistTemplateItem.fromJson(
              Map<String, dynamic>.from(item),
            );
          }).toList();
          return ChecklistTemplate.fromJson(row, items: items);
        }).toList()..sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    return templates;
  }

  @override
  Future<void> createTemplate({
    required String name,
    required String description,
    List<ChecklistTemplateItemDraft> items = const [],
  }) async {
    final id = _store.newId();
    final rows = _store.readRows('checklist_templates')
      ..add(_toRow(id: id, name: name, description: description, items: items));
    await _store.writeRows('checklist_templates', rows);
  }

  @override
  Future<void> updateTemplate({
    required String id,
    required String name,
    required String description,
    required List<ChecklistTemplateItemDraft> items,
  }) async {
    final rows = _store.readRows('checklist_templates');
    final index = rows.indexWhere((row) => row['id'] == id);
    if (index < 0) {
      throw StateError('The selected checklist template no longer exists.');
    }
    rows[index] = _toRow(
      id: id,
      name: name,
      description: description,
      items: items,
    );
    await _store.writeRows('checklist_templates', rows);
  }

  @override
  Future<void> duplicateTemplate(ChecklistTemplate template) async {
    final copyName = '${template.name} (Copy)';
    final name = copyName.length <= 120
        ? copyName
        : '${template.name.substring(0, 113)} (Copy)';
    await createTemplate(
      name: name,
      description: template.description,
      items: template.items.map((item) => item.toDraft()).toList(),
    );
  }

  @override
  Future<void> deleteTemplate(String id) async {
    final rows = _store.readRows('checklist_templates')
      ..removeWhere((row) => row['id'] == id);
    await _store.writeRows('checklist_templates', rows);
  }

  Map<String, dynamic> _toRow({
    required String id,
    required String name,
    required String description,
    required List<ChecklistTemplateItemDraft> items,
  }) => {
    'id': id,
    'name': name.trim(),
    'description': description.trim(),
    'items': [
      for (var index = 0; index < items.length; index++)
        {
          'id': _store.newId(),
          'template_id': id,
          'item_name': items[index].itemName.trim(),
          'quantity': items[index].quantity,
          'notes': items[index].notes.trim(),
          'sort_order': index,
          'category_slug': items[index].hasCustomCategory
              ? null
              : items[index].categoryId,
          'custom_category_id': items[index].hasCustomCategory
              ? items[index].categoryId
              : null,
        },
    ],
  };
}
