class GearCategory {
  const GearCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.sortOrder,
    required this.isCustom,
  });

  factory GearCategory.fromBuiltIn(Map<String, dynamic> json) {
    final slug = json['slug'];
    final name = json['name'];
    final iconKey = json['icon_key'];
    final sortOrder = json['sort_order'];
    if (slug is! String ||
        name is! String ||
        iconKey is! String ||
        sortOrder is! int) {
      throw const FormatException('Saved gear category data is invalid.');
    }

    return GearCategory(
      id: slug,
      name: name,
      iconKey: iconKey,
      sortOrder: sortOrder,
      isCustom: false,
    );
  }

  factory GearCategory.fromCustom(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final iconKey = json['icon_key'];
    if (id is! String || name is! String || iconKey is! String) {
      throw const FormatException('Saved custom category data is invalid.');
    }

    return GearCategory(
      id: id,
      name: name,
      iconKey: iconKey,
      sortOrder: 1000,
      isCustom: true,
    );
  }

  final String id;
  final String name;
  final String iconKey;
  final int sortOrder;
  final bool isCustom;
}
