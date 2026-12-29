class GearItem {
  const GearItem({
    required this.id,
    required this.name,
    required this.notes,
    required this.isEssential,
    required this.categoryId,
    required this.hasCustomCategory,
  });

  factory GearItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final notes = json['notes'];
    final isEssential = json['is_essential'];
    final categorySlug = json['category_slug'];
    final customCategoryId = json['custom_category_id'];
    if (id is! String ||
        name is! String ||
        notes is! String ||
        isEssential is! bool ||
        (categorySlug != null && categorySlug is! String) ||
        (customCategoryId != null && customCategoryId is! String) ||
        (categorySlug != null && customCategoryId != null)) {
      throw const FormatException('Saved gear item data is invalid.');
    }

    return GearItem(
      id: id,
      name: name,
      notes: notes,
      isEssential: isEssential,
      categoryId: customCategoryId ?? categorySlug,
      hasCustomCategory: customCategoryId != null,
    );
  }

  final String id;
  final String name;
  final String notes;
  final bool isEssential;
  final String? categoryId;
  final bool hasCustomCategory;
}
