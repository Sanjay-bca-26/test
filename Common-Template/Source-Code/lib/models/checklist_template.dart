class ChecklistTemplateItem {
  const ChecklistTemplateItem({
    required this.id,
    required this.templateId,
    required this.itemName,
    required this.quantity,
    required this.notes,
    required this.categoryId,
    required this.hasCustomCategory,
    this.sortOrder = 0,
  });

  factory ChecklistTemplateItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final templateId = json['template_id'];
    final itemName = json['item_name'];
    final quantity = json['quantity'] ?? 1;
    final notes = json['notes'] ?? '';
    final sortOrder = json['sort_order'] ?? 0;
    final categorySlug = json['category_slug'];
    final customCategoryId = json['custom_category_id'];
    if (id is! String ||
        templateId is! String ||
        itemName is! String ||
        quantity is! int ||
        quantity < 1 ||
        notes is! String ||
        sortOrder is! int ||
        (categorySlug != null && categorySlug is! String) ||
        (customCategoryId != null && customCategoryId is! String) ||
        (categorySlug != null && customCategoryId != null)) {
      throw const FormatException(
        'Saved checklist template item data is invalid.',
      );
    }

    return ChecklistTemplateItem(
      id: id,
      templateId: templateId,
      itemName: itemName,
      quantity: quantity,
      notes: notes,
      sortOrder: sortOrder,
      categoryId: (customCategoryId ?? categorySlug) as String?,
      hasCustomCategory: customCategoryId != null,
    );
  }

  final String id;
  final String templateId;
  final String itemName;
  final int quantity;
  final String notes;
  final int sortOrder;
  final String? categoryId;
  final bool hasCustomCategory;

  ChecklistTemplateItemDraft toDraft() => ChecklistTemplateItemDraft(
    itemName: itemName,
    quantity: quantity,
    notes: notes,
    categoryId: categoryId,
    hasCustomCategory: hasCustomCategory,
  );
}

class ChecklistTemplateItemDraft {
  const ChecklistTemplateItemDraft({
    required this.itemName,
    this.quantity = 1,
    this.notes = '',
    this.categoryId,
    this.hasCustomCategory = false,
  });

  final String itemName;
  final int quantity;
  final String notes;
  final String? categoryId;
  final bool hasCustomCategory;
}

class ChecklistTemplate {
  const ChecklistTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.items,
  });

  factory ChecklistTemplate.fromJson(
    Map<String, dynamic> json, {
    List<ChecklistTemplateItem> items = const [],
  }) {
    final id = json['id'];
    final name = json['name'];
    final description = json['description'] ?? '';
    if (id is! String || name is! String || description is! String) {
      throw const FormatException('Saved checklist template data is invalid.');
    }

    return ChecklistTemplate(
      id: id,
      name: name,
      description: description,
      items: items,
    );
  }

  final String id;
  final String name;
  final String description;
  final List<ChecklistTemplateItem> items;

  int get itemCount => items.length;
}
