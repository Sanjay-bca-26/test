import '../models/gear_category.dart';
import 'local_data_store.dart';

abstract interface class GearCategoryService {
  Future<List<GearCategory>> loadCategories();
  Future<void> createCustomCategory({
    required String name,
    required String iconKey,
  });
}

class LocalGearCategoryService implements GearCategoryService {
  const LocalGearCategoryService(this._store);

  final LocalDataStore _store;

  static const _builtInCategories = [
    GearCategory(
      id: 'clothing',
      name: 'Clothing',
      iconKey: 'clothing',
      sortOrder: 1,
      isCustom: false,
    ),
    GearCategory(
      id: 'footwear',
      name: 'Footwear',
      iconKey: 'footwear',
      sortOrder: 2,
      isCustom: false,
    ),
    GearCategory(
      id: 'tech',
      name: 'Electronics',
      iconKey: 'electronics',
      sortOrder: 3,
      isCustom: false,
    ),
    GearCategory(
      id: 'toiletries',
      name: 'Toiletries',
      iconKey: 'toiletries',
      sortOrder: 4,
      isCustom: false,
    ),
    GearCategory(
      id: 'documents',
      name: 'Documents',
      iconKey: 'documents',
      sortOrder: 5,
      isCustom: false,
    ),
    GearCategory(
      id: 'accessories',
      name: 'Accessories',
      iconKey: 'accessories',
      sortOrder: 6,
      isCustom: false,
    ),
    GearCategory(
      id: 'essentials',
      name: 'Essentials',
      iconKey: 'custom',
      sortOrder: 7,
      isCustom: false,
    ),
  ];

  @override
  Future<List<GearCategory>> loadCategories() async {
    final custom =
        _store
            .readRows('custom_gear_categories')
            .map(GearCategory.fromCustom)
            .toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    return [..._builtInCategories, ...custom];
  }

  @override
  Future<void> createCustomCategory({
    required String name,
    required String iconKey,
  }) async {
    final value = name.trim();
    if (value.isEmpty || value.length > 60) {
      throw ArgumentError.value(name, 'name', 'Use 1 to 60 characters.');
    }

    final categories = await loadCategories();
    if (categories.any(
      (category) => category.name.toLowerCase() == value.toLowerCase(),
    )) {
      throw StateError('That category name already exists.');
    }

    final rows = _store.readRows('custom_gear_categories')
      ..add({'id': _store.newId(), 'name': value, 'icon_key': iconKey});
    await _store.writeRows('custom_gear_categories', rows);
  }
}
