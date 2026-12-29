class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.tripId,
    required this.itemName,
    required this.quantity,
    required this.notes,
    required this.isPacked,
    required this.categoryId,
    required this.hasCustomCategory,
    this.gearItemId,
    this.sortOrder = 0,
  });

  factory ChecklistItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final tripId = json['trip_id'];
    final gearItemId = json['gear_item_id'];
    final itemName = json['item_name'];
    final quantity = json['quantity'] ?? 1;
    final notes = json['notes'] ?? '';
    final isPacked = json['is_packed'];
    final sortOrder = json['sort_order'] ?? 0;
    final categorySlug = json['category_slug'];
    final customCategoryId = json['custom_category_id'];
    if (id is! String ||
        tripId is! String ||
        (gearItemId != null && gearItemId is! String) ||
        itemName is! String ||
        quantity is! int ||
        quantity < 1 ||
        notes is! String ||
        isPacked is! bool ||
        sortOrder is! int ||
        (categorySlug != null && categorySlug is! String) ||
        (customCategoryId != null && customCategoryId is! String) ||
        (categorySlug != null && customCategoryId != null)) {
      throw const FormatException('Saved checklist item data is invalid.');
    }

    return ChecklistItem(
      id: id,
      tripId: tripId,
      gearItemId: gearItemId as String?,
      itemName: itemName,
      quantity: quantity,
      notes: notes,
      isPacked: isPacked,
      sortOrder: sortOrder,
      categoryId: (customCategoryId ?? categorySlug) as String?,
      hasCustomCategory: customCategoryId != null,
    );
  }

  final String id;
  final String tripId;
  final String? gearItemId;
  final String itemName;
  final int quantity;
  final String notes;
  final bool isPacked;
  final int sortOrder;
  final String? categoryId;
  final bool hasCustomCategory;

  ChecklistItem copyWith({
    String? id,
    String? tripId,
    String? gearItemId,
    String? itemName,
    int? quantity,
    String? notes,
    bool? isPacked,
    int? sortOrder,
    String? categoryId,
    bool? hasCustomCategory,
  }) {
    return ChecklistItem(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      gearItemId: gearItemId ?? this.gearItemId,
      itemName: itemName ?? this.itemName,
      quantity: quantity ?? this.quantity,
      notes: notes ?? this.notes,
      isPacked: isPacked ?? this.isPacked,
      sortOrder: sortOrder ?? this.sortOrder,
      categoryId: categoryId ?? this.categoryId,
      hasCustomCategory: hasCustomCategory ?? this.hasCustomCategory,
    );
  }
}
