import 'package:material_ui/material_ui.dart';

import '../models/dashboard_summary.dart';
import '../models/gear_category.dart';
import '../services/checklist_service.dart';
import '../services/checklist_share_service.dart';
import '../services/checklist_template_service.dart';
import '../services/gear_category_service.dart';
import '../services/gear_library_service.dart';
import '../services/trip_service.dart';
import 'checklist_templates_screen.dart';
import 'gear_library_screen.dart';
import 'packing_progress_screen.dart';
import '../widgets/packing_category_card.dart';

class PackingScreen extends StatelessWidget {
  const PackingScreen({
    super.key,
    required this.summary,
    required this.tripService,
    required this.checklistService,
    required this.checklistShareService,
    required this.categoryService,
    required this.gearService,
    required this.templateService,
    required this.onChecklistChanged,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final DashboardSummary? summary;
  final TripService tripService;
  final ChecklistService checklistService;
  final ChecklistShareService checklistShareService;
  final GearCategoryService categoryService;
  final GearLibraryService gearService;
  final ChecklistTemplateService templateService;
  final VoidCallback onChecklistChanged;
  final bool isLoading;
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final categoryColumns = width >= 720 ? 4 : 2;
    final horizontalPadding = width < 380 ? 16.0 : 24.0;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              20,
              horizontalPadding,
              24,
            ),
            children: [
              Text(
                'Packing overview',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'A clear view of what is ready and what is left.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'All checklists',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (summary != null)
                            Text(
                              '${summary!.progressPercent}%',
                              style: textTheme.titleMedium?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (isLoading)
                        const LinearProgressIndicator()
                      else if (summary != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: summary!.progress,
                            minHeight: 10,
                            backgroundColor: const Color(0xFFE5EEE8),
                            color: colors.primary,
                          ),
                        )
                      else if (error != null)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Could not load packing progress: $error',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.error,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Retry loading packing progress',
                              onPressed: onRetry,
                              icon: Icon(
                                Icons.refresh_rounded,
                                color: colors.primary,
                              ),
                            ),
                          ],
                        )
                      else
                        const SizedBox(height: 10),
                      if (summary != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          '${summary!.packedItems} packed · ${summary!.itemsToPack} left · ${summary!.totalItems} total',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => GearLibraryScreen(
                      gearService: gearService,
                      categoryService: categoryService,
                    ),
                  ),
                ),
                icon: const Icon(Icons.backpack_outlined),
                label: const Text('Open Gear Library'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChecklistTemplatesScreen(
                      templateService: templateService,
                      categoryService: categoryService,
                    ),
                  ),
                ),
                icon: const Icon(Icons.library_books_outlined),
                label: const Text('Checklist Templates'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PackingProgressScreen(
                      tripService: tripService,
                      checklistService: checklistService,
                      shareService: checklistShareService,
                      templateService: templateService,
                      categoryService: categoryService,
                      gearService: gearService,
                      onChecklistChanged: onChecklistChanged,
                    ),
                  ),
                ),
                icon: const Icon(Icons.analytics_outlined),
                label: const Text('View Packing Progress'),
              ),
              const SizedBox(height: 24),
              _GearCategoriesSection(
                service: categoryService,
                columns: categoryColumns,
                childAspectRatio: width < 360 ? 0.7 : 0.9,
              ),
              if (!isLoading && summary?.totalItems == 0 && error == null) ...[
                const SizedBox(height: 24),
                Icon(Icons.checklist_rounded, size: 42, color: colors.primary),
                const SizedBox(height: 9),
                Text(
                  'Your checklist is ready to begin.',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Add items to a trip checklist to track your progress.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GearCategoriesSection extends StatefulWidget {
  const _GearCategoriesSection({
    required this.service,
    required this.columns,
    required this.childAspectRatio,
  });

  final GearCategoryService service;
  final int columns;
  final double childAspectRatio;

  @override
  State<_GearCategoriesSection> createState() => _GearCategoriesSectionState();
}

class _GearCategoriesSectionState extends State<_GearCategoriesSection> {
  late Future<List<GearCategory>> _categoriesFuture;
  bool _isSaving = false;
  Object? _actionError;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = widget.service.loadCategories();
  }

  @override
  void didUpdateWidget(covariant _GearCategoriesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) _loadCategories();
  }

  void _loadCategories() {
    setState(() {
      _actionError = null;
      _categoriesFuture = widget.service.loadCategories();
    });
  }

  Future<void> _addCategory(List<GearCategory> categories) async {
    final details = await showDialog<_NewCategory>(
      context: context,
      builder: (_) => const _NewCategoryDialog(),
    );
    if (details == null || !mounted) return;
    if (categories.any(
      (category) => category.name.toLowerCase() == details.name.toLowerCase(),
    )) {
      setState(() => _actionError = 'That category name already exists.');
      return;
    }

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.service.createCustomCategory(
        name: details.name,
        iconKey: details.iconKey,
      );
      if (!mounted) return;
      _loadCategories();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Custom category added.')));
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
    return FutureBuilder<List<GearCategory>>(
      future: _categoriesFuture,
      builder: (context, snapshot) {
        final categories = snapshot.data ?? const <GearCategory>[];
        final error = snapshot.error ?? _actionError;
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Gear categories',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: isLoading || _isSaving
                      ? null
                      : () => _addCategory(categories),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Custom'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Could not load categories: $error',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Retry loading categories',
                        onPressed: _loadCategories,
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                ),
              )
            else
              GridView.count(
                crossAxisCount: widget.columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: widget.childAspectRatio,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final category in categories)
                    PackingCategoryCard(
                      icon: _iconForCategory(category.iconKey),
                      title: category.name,
                      description: category.isCustom
                          ? 'Custom category'
                          : 'Gear category',
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog();

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _iconKey = 'custom';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Create gear category'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Category name',
                  hintText: 'e.g. Camera gear',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a category name.'
                    : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _iconKey,
                decoration: const InputDecoration(labelText: 'Icon'),
                items: _categoryIconKeys
                    .map(
                      (key) => DropdownMenuItem(
                        value: key,
                        child: Row(
                          children: [
                            Icon(_iconForCategory(key), size: 20),
                            const SizedBox(width: 10),
                            Text(_iconLabel(key)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _iconKey = value);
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
            Navigator.pop(
              context,
              _NewCategory(
                name: _nameController.text.trim(),
                iconKey: _iconKey,
              ),
            );
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _NewCategory {
  const _NewCategory({required this.name, required this.iconKey});

  final String name;
  final String iconKey;
}

const _categoryIconKeys = [
  'clothing',
  'footwear',
  'electronics',
  'toiletries',
  'documents',
  'accessories',
  'custom',
];

IconData _iconForCategory(String key) {
  return switch (key) {
    'clothing' => Icons.checkroom_rounded,
    'footwear' => Icons.directions_walk_rounded,
    'electronics' => Icons.devices_rounded,
    'toiletries' => Icons.spa_outlined,
    'documents' => Icons.description_outlined,
    'accessories' => Icons.watch_rounded,
    _ => Icons.category_rounded,
  };
}

String _iconLabel(String key) {
  return switch (key) {
    'clothing' => 'Clothing',
    'footwear' => 'Footwear',
    'electronics' => 'Electronics',
    'toiletries' => 'Toiletries',
    'documents' => 'Documents',
    'accessories' => 'Accessories',
    _ => 'Custom',
  };
}
