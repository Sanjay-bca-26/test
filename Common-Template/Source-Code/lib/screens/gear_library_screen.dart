import 'package:material_ui/material_ui.dart';

import '../models/gear_category.dart';
import '../models/gear_item.dart';
import '../services/gear_category_service.dart';
import '../services/gear_library_service.dart';

class GearLibraryScreen extends StatefulWidget {
  const GearLibraryScreen({
    super.key,
    required this.gearService,
    required this.categoryService,
  });

  final GearLibraryService gearService;
  final GearCategoryService categoryService;

  @override
  State<GearLibraryScreen> createState() => _GearLibraryScreenState();
}

class _GearLibraryScreenState extends State<GearLibraryScreen> {
  late Future<_GearLibraryData> _dataFuture;
  final _searchController = TextEditingController();
  String _query = '';
  bool _isSaving = false;
  Object? _actionError;

  @override
  void initState() {
    super.initState();
    _dataFuture = _loadData();
  }

  @override
  void didUpdateWidget(covariant GearLibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gearService != widget.gearService ||
        oldWidget.categoryService != widget.categoryService) {
      _refresh();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<_GearLibraryData> _loadData() async {
    final results = await Future.wait([
      widget.gearService.loadItems(),
      widget.categoryService.loadCategories(),
    ]);
    return _GearLibraryData(
      items: results[0] as List<GearItem>,
      categories: results[1] as List<GearCategory>,
    );
  }

  void _refresh() {
    setState(() {
      _actionError = null;
      _dataFuture = _loadData();
    });
  }

  Future<void> _openForm(
    List<GearCategory> categories, {
    GearItem? item,
  }) async {
    final details = await showDialog<_GearItemDetails>(
      context: context,
      builder: (_) => _GearItemFormDialog(categories: categories, item: item),
    );
    if (details == null || !mounted) return;
    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      if (item == null) {
        await widget.gearService.createItem(
          name: details.name,
          notes: details.notes,
          isEssential: details.isEssential,
          category: details.category,
        );
      } else {
        await widget.gearService.updateItem(
          id: item.id,
          name: details.name,
          notes: details.notes,
          isEssential: details.isEssential,
          category: details.category,
        );
      }
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            item == null ? 'Gear item added.' : 'Gear item updated.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteItem(GearItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete gear item?'),
        content: Text('Remove "${item.name}" from your Gear Library?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.gearService.deleteItem(item.id);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gear item deleted.')));
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Gear Library')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<_GearLibraryData>(
              future: _dataFuture,
              builder: (context, snapshot) {
                final data = snapshot.data;
                final error = snapshot.error ?? _actionError;
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting;
                final items =
                    data?.items.where((item) {
                      final query = _query.trim().toLowerCase();
                      if (query.isEmpty) return true;
                      final categoryName = _categoryName(item, data.categories);
                      return item.name.toLowerCase().contains(query) ||
                          item.notes.toLowerCase().contains(query) ||
                          categoryName.toLowerCase().contains(query);
                    }).toList() ??
                    const <GearItem>[];

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Reusable packing items',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Save your go-to gear here and find it when you need it.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search gear',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: isLoading || _isSaving || data == null
                          ? null
                          : () => _openForm(data.categories),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add gear item'),
                    ),
                    if (isLoading) ...[
                      const SizedBox(height: 24),
                      const Center(child: CircularProgressIndicator()),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Could not load or save gear: $error',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.error,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                    if (!isLoading && error == null && items.isEmpty) ...[
                      const SizedBox(height: 42),
                      Icon(
                        _query.isEmpty
                            ? Icons.backpack_outlined
                            : Icons.search_off_rounded,
                        size: 46,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _query.isEmpty
                            ? 'Your Gear Library is empty.'
                            : 'No gear matches "$_query".',
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_query.isEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Add reusable items to make packing easier.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                    if (!isLoading && error == null && items.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${items.length} ${items.length == 1 ? 'item' : 'items'}',
                        style: textTheme.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      for (final item in items) ...[
                        const SizedBox(height: 8),
                        _GearItemCard(
                          item: item,
                          category: _category(item, data!.categories),
                          onEdit: _isSaving
                              ? null
                              : () => _openForm(data.categories, item: item),
                          onDelete: _isSaving ? null : () => _deleteItem(item),
                        ),
                      ],
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _GearItemCard extends StatelessWidget {
  const _GearItemCard({
    required this.item,
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  final GearItem item;
  final GearCategory? category;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final categoryName = category?.name ?? 'Uncategorized';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.primary,
          child: Icon(_categoryIcon(category?.iconKey)),
        ),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            if (item.isEssential) 'Essential',
            categoryName,
            if (item.notes.isNotEmpty) item.notes,
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Actions for ${item.name}',
          onSelected: (action) {
            if (action == 'edit') onEdit?.call();
            if (action == 'delete') onDelete?.call();
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'edit',
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Edit'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: ListTile(
                leading: Icon(Icons.delete_outline_rounded),
                title: Text('Delete'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GearItemFormDialog extends StatefulWidget {
  const _GearItemFormDialog({required this.categories, this.item});

  final List<GearCategory> categories;
  final GearItem? item;

  @override
  State<_GearItemFormDialog> createState() => _GearItemFormDialogState();
}

class _GearItemFormDialogState extends State<_GearItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late String _categoryValue;
  late bool _isEssential;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _notesController = TextEditingController(text: item?.notes ?? '');
    _categoryValue = item?.categoryId == null
        ? 'none'
        : '${item!.hasCustomCategory ? 'custom' : 'built-in'}:${item.categoryId}';
    _isEssential = item?.isEssential ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return AlertDialog(
      scrollable: true,
      title: Text(editing ? 'Edit gear item' : 'Add gear item'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Item name',
                  hintText: 'e.g. Portable charger',
                  prefixIcon: Icon(Icons.backpack_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter an item name.'
                    : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _categoryValue,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'none',
                    child: Text('Uncategorized'),
                  ),
                  for (final category in widget.categories)
                    DropdownMenuItem(
                      value:
                          '${category.isCustom ? 'custom' : 'built-in'}:${category.id}',
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _categoryValue = value);
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Optional details',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _isEssential,
                title: const Text('Mark as essential'),
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (value) {
                  setState(() => _isEssential = value ?? false);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            GearCategory? category;
            if (_categoryValue != 'none') {
              category = widget.categories.firstWhere(
                (value) =>
                    '${value.isCustom ? 'custom' : 'built-in'}:${value.id}' ==
                    _categoryValue,
              );
            }
            Navigator.pop(
              context,
              _GearItemDetails(
                name: _nameController.text.trim(),
                notes: _notesController.text.trim(),
                isEssential: _isEssential,
                category: category,
              ),
            );
          },
          child: Text(editing ? 'Save changes' : 'Add item'),
        ),
      ],
    );
  }
}

class _GearItemDetails {
  const _GearItemDetails({
    required this.name,
    required this.notes,
    required this.isEssential,
    required this.category,
  });

  final String name;
  final String notes;
  final bool isEssential;
  final GearCategory? category;
}

class _GearLibraryData {
  const _GearLibraryData({required this.items, required this.categories});

  final List<GearItem> items;
  final List<GearCategory> categories;
}

GearCategory? _category(GearItem item, List<GearCategory> categories) {
  final id = item.categoryId;
  if (id == null) return null;
  for (final category in categories) {
    if (category.id == id && category.isCustom == item.hasCustomCategory) {
      return category;
    }
  }
  return null;
}

String _categoryName(GearItem item, List<GearCategory> categories) =>
    _category(item, categories)?.name ?? '';

IconData _categoryIcon(String? iconKey) {
  return switch (iconKey) {
    'clothing' => Icons.checkroom_rounded,
    'footwear' => Icons.directions_walk_rounded,
    'electronics' => Icons.devices_rounded,
    'toiletries' => Icons.spa_outlined,
    'documents' => Icons.description_outlined,
    'accessories' => Icons.watch_rounded,
    _ => Icons.category_rounded,
  };
}
