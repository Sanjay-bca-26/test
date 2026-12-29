import '../models/gear_category.dart';
import '../models/gear_item.dart';
import 'local_data_store.dart';

abstract interface class GearLibraryService {
  Future<List<GearItem>> loadItems();
  Future<void> createItem({
    required String name,
    required String notes,
    required bool isEssential,
    required GearCategory? category,
  });
  Future<void> updateItem({
    required String id,
    required String name,
    required String notes,
    required bool isEssential,
    required GearCategory? category,
  });
  Future<void> deleteItem(String id);
}

class LocalGearLibraryService implements GearLibraryService {
  const LocalGearLibraryService(this._store);

  final LocalDataStore _store;

  @override
  Future<List<GearItem>> loadItems() async {
    final items = _store.readRows('gear_items').map(GearItem.fromJson).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return items;
  }

  @override
  Future<void> createItem({
    required String name,
    required String notes,
    required bool isEssential,
    required GearCategory? category,
  }) async {
    final rows = _store.readRows('gear_items')
      ..add(
        _toRow(
          id: _store.newId(),
          name: name,
          notes: notes,
          isEssential: isEssential,
          category: category,
        ),
      );
    await _store.writeRows('gear_items', rows);
  }

  @override
  Future<void> updateItem({
    required String id,
    required String name,
    required String notes,
    required bool isEssential,
    required GearCategory? category,
  }) async {
    final rows = _store.readRows('gear_items');
    final index = rows.indexWhere((row) => row['id'] == id);
    if (index < 0) throw StateError('The selected gear item no longer exists.');
    rows[index] = _toRow(
      id: id,
      name: name,
      notes: notes,
      isEssential: isEssential,
      category: category,
    );
    await _store.writeRows('gear_items', rows);
  }

  @override
  Future<void> deleteItem(String id) async {
    final rows = _store.readRows('gear_items')
      ..removeWhere((row) => row['id'] == id);
    await _store.writeRows('gear_items', rows);
  }

  Map<String, dynamic> _toRow({
    required String id,
    required String name,
    required String notes,
    required bool isEssential,
    required GearCategory? category,
  }) => {
    'id': id,
    'name': name.trim(),
    'notes': notes.trim(),
    'is_essential': isEssential,
    'category_slug': category == null || category.isCustom ? null : category.id,
    'custom_category_id': category == null || !category.isCustom
        ? null
        : category.id,
  };
}
