import 'dart:async';

import '../models/checklist_item.dart';
import '../models/checklist_template.dart';
import '../models/gear_category.dart';
import 'local_data_store.dart';

abstract interface class ChecklistService {
  Future<List<ChecklistItem>> loadItems(String tripId);
  Stream<void> watchTripChecklist(String tripId);
  Future<void> createItem({
    required String tripId,
    required String itemName,
    required int quantity,
    required String notes,
    required GearCategory? category,
    String? gearItemId,
  });
  Future<void> updateItem({
    required String id,
    required String itemName,
    required int quantity,
    required String notes,
    required GearCategory? category,
  });
  Future<void> togglePacked({required String id, required bool isPacked});
  Future<void> copyTemplateToTrip({
    required String tripId,
    required ChecklistTemplate template,
  });
  Future<void> deleteItem(String id);
}

class LocalChecklistService implements ChecklistService {
  LocalChecklistService(this._store);

  final LocalDataStore _store;
  final Map<String, StreamController<void>> _watchers = {};

  @override
  Future<List<ChecklistItem>> loadItems(String tripId) async {
    final items =
        _store
            .readRows('checklist_items')
            .map(ChecklistItem.fromJson)
            .where((item) => item.tripId == tripId)
            .toList()
          ..sort((a, b) {
            final order = a.sortOrder.compareTo(b.sortOrder);
            return order == 0 ? a.itemName.compareTo(b.itemName) : order;
          });
    return items;
  }

  @override
  Stream<void> watchTripChecklist(String tripId) =>
      (_watchers[tripId] ??= StreamController<void>.broadcast()).stream;

  @override
  Future<void> createItem({
    required String tripId,
    required String itemName,
    required int quantity,
    required String notes,
    required GearCategory? category,
    String? gearItemId,
  }) async {
    final rows = _store.readRows('checklist_items');
    final sortOrder =
        rows
            .where((row) => row['trip_id'] == tripId)
            .map((row) => row['sort_order'])
            .whereType<int>()
            .fold<int>(-1, (max, value) => value > max ? value : max) +
        1;
    rows.add(
      _toRow(
        ChecklistItem(
          id: _store.newId(),
          tripId: tripId,
          gearItemId: gearItemId,
          itemName: itemName.trim(),
          quantity: quantity,
          notes: notes.trim(),
          isPacked: false,
          sortOrder: sortOrder,
          categoryId: category?.id,
          hasCustomCategory: category?.isCustom ?? false,
        ),
      ),
    );
    await _store.writeRows('checklist_items', rows);
    _notify(tripId);
  }

  @override
  Future<void> updateItem({
    required String id,
    required String itemName,
    required int quantity,
    required String notes,
    required GearCategory? category,
  }) async {
    final rows = _store.readRows('checklist_items');
    final index = rows.indexWhere((row) => row['id'] == id);
    if (index < 0) {
      throw StateError('The selected checklist item no longer exists.');
    }
    final current = ChecklistItem.fromJson(rows[index]);
    rows[index] = _toRow(
      ChecklistItem(
        id: current.id,
        tripId: current.tripId,
        gearItemId: current.gearItemId,
        itemName: itemName.trim(),
        quantity: quantity,
        notes: notes.trim(),
        isPacked: current.isPacked,
        sortOrder: current.sortOrder,
        categoryId: category?.id,
        hasCustomCategory: category?.isCustom ?? false,
      ),
    );
    await _store.writeRows('checklist_items', rows);
    _notify(current.tripId);
  }

  @override
  Future<void> togglePacked({
    required String id,
    required bool isPacked,
  }) async {
    final rows = _store.readRows('checklist_items');
    final index = rows.indexWhere((row) => row['id'] == id);
    if (index < 0) {
      throw StateError('The selected checklist item no longer exists.');
    }
    final current = ChecklistItem.fromJson(rows[index]);
    rows[index] = _toRow(current.copyWith(isPacked: isPacked));
    await _store.writeRows('checklist_items', rows);
    _notify(current.tripId);
  }

  @override
  Future<void> copyTemplateToTrip({
    required String tripId,
    required ChecklistTemplate template,
  }) async {
    if (template.items.isEmpty) return;
    final rows = _store.readRows('checklist_items');
    var sortOrder =
        rows
            .where((row) => row['trip_id'] == tripId)
            .map((row) => row['sort_order'])
            .whereType<int>()
            .fold<int>(-1, (max, value) => value > max ? value : max) +
        1;
    for (final templateItem in template.items) {
      rows.add(
        _toRow(
          ChecklistItem(
            id: _store.newId(),
            tripId: tripId,
            itemName: templateItem.itemName,
            quantity: templateItem.quantity,
            notes: templateItem.notes,
            isPacked: false,
            sortOrder: sortOrder++,
            categoryId: templateItem.categoryId,
            hasCustomCategory: templateItem.hasCustomCategory,
          ),
        ),
      );
    }
    await _store.writeRows('checklist_items', rows);
    _notify(tripId);
  }

  @override
  Future<void> deleteItem(String id) async {
    final rows = _store.readRows('checklist_items');
    final index = rows.indexWhere((row) => row['id'] == id);
    if (index < 0) {
      throw StateError('The selected checklist item no longer exists.');
    }
    final tripId = rows[index]['trip_id'] as String;
    rows.removeAt(index);
    await _store.writeRows('checklist_items', rows);
    _notify(tripId);
  }

  Map<String, dynamic> _toRow(ChecklistItem item) => {
    'id': item.id,
    'trip_id': item.tripId,
    'gear_item_id': item.gearItemId,
    'item_name': item.itemName,
    'quantity': item.quantity,
    'notes': item.notes,
    'is_packed': item.isPacked,
    'sort_order': item.sortOrder,
    'category_slug': item.hasCustomCategory ? null : item.categoryId,
    'custom_category_id': item.hasCustomCategory ? item.categoryId : null,
  };

  void _notify(String tripId) {
    final controller = _watchers[tripId];
    if (controller != null && !controller.isClosed) controller.add(null);
  }
}
