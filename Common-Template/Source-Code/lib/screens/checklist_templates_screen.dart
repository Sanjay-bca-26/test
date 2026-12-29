import 'package:material_ui/material_ui.dart';

import '../models/checklist_template.dart';
import '../models/gear_category.dart';
import '../services/checklist_template_service.dart';
import '../services/gear_category_service.dart';

class ChecklistTemplatesScreen extends StatefulWidget {
  const ChecklistTemplatesScreen({
    super.key,
    required this.templateService,
    required this.categoryService,
  });

  final ChecklistTemplateService templateService;
  final GearCategoryService categoryService;

  @override
  State<ChecklistTemplatesScreen> createState() =>
      _ChecklistTemplatesScreenState();
}

class _ChecklistTemplatesScreenState extends State<ChecklistTemplatesScreen> {
  late Future<_TemplatesData> _dataFuture;
  bool _isSaving = false;
  Object? _actionError;

  @override
  void initState() {
    super.initState();
    _dataFuture = _loadData();
  }

  @override
  void didUpdateWidget(covariant ChecklistTemplatesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.templateService != widget.templateService ||
        oldWidget.categoryService != widget.categoryService) {
      _refresh();
    }
  }

  Future<_TemplatesData> _loadData() async {
    final results = await Future.wait([
      widget.templateService.loadTemplates(),
      widget.categoryService.loadCategories(),
    ]);
    return _TemplatesData(
      templates: results[0] as List<ChecklistTemplate>,
      categories: results[1] as List<GearCategory>,
    );
  }

  void _refresh() {
    setState(() {
      _actionError = null;
      _dataFuture = _loadData();
    });
  }

  Future<void> _openEditor(
    List<GearCategory> categories, {
    ChecklistTemplate? template,
  }) async {
    final draft = await showDialog<_TemplateDraft>(
      context: context,
      builder: (_) =>
          _TemplateEditorDialog(categories: categories, template: template),
    );
    if (draft == null || !mounted) return;

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      if (template == null) {
        await widget.templateService.createTemplate(
          name: draft.name,
          description: draft.description,
          items: draft.items,
        );
      } else {
        await widget.templateService.updateTemplate(
          id: template.id,
          name: draft.name,
          description: draft.description,
          items: draft.items,
        );
      }
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            template == null ? 'Template created.' : 'Template updated.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _duplicateTemplate(ChecklistTemplate template) async {
    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.templateService.duplicateTemplate(template);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Duplicated "${template.name}".')),
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteTemplate(ChecklistTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete template?'),
        content: Text('Delete "${template.name}" from your saved templates?'),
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
      await widget.templateService.deleteTemplate(template.id);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Template deleted.')));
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
      appBar: AppBar(title: const Text('Checklist Templates')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<_TemplatesData>(
              future: _dataFuture,
              builder: (context, snapshot) {
                final data = snapshot.data;
                final error = snapshot.error ?? _actionError;
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting &&
                    data == null;
                final templates =
                    data?.templates ?? const <ChecklistTemplate>[];

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
                  children: [
                    Text(
                      'Reusable checklists',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Save go-to packing lists and reuse them across trips.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: isLoading || _isSaving || data == null
                          ? null
                          : () => _openEditor(data.categories),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Create template'),
                    ),
                    if (isLoading) ...[
                      const SizedBox(height: 36),
                      const Center(child: CircularProgressIndicator()),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Could not load or save templates: $error',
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
                    if (!isLoading && error == null && templates.isEmpty) ...[
                      const SizedBox(height: 44),
                      Icon(
                        Icons.library_books_outlined,
                        size: 48,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No checklist templates yet.',
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Create a template here or save any trip checklist as a template.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    for (final template in templates) ...[
                      const SizedBox(height: 12),
                      _TemplateCard(
                        template: template,
                        onEdit: _isSaving || data == null
                            ? null
                            : () => _openEditor(
                                data.categories,
                                template: template,
                              ),
                        onDuplicate: _isSaving
                            ? null
                            : () => _duplicateTemplate(template),
                        onDelete: _isSaving
                            ? null
                            : () => _deleteTemplate(template),
                      ),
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

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
  });

  final ChecklistTemplate template;
  final VoidCallback? onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final itemLabel =
        '${template.itemCount} ${template.itemCount == 1 ? 'item' : 'items'}';

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.primary,
          child: const Icon(Icons.library_books_rounded),
        ),
        title: Text(
          template.name,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            itemLabel,
            if (template.description.isNotEmpty) template.description,
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Actions for ${template.name}',
          onSelected: (action) {
            if (action == 'edit') onEdit?.call();
            if (action == 'duplicate') onDuplicate?.call();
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
              value: 'duplicate',
              child: ListTile(
                leading: Icon(Icons.copy_rounded),
                title: Text('Duplicate'),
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

class _TemplateEditorDialog extends StatefulWidget {
  const _TemplateEditorDialog({required this.categories, this.template});

  final List<GearCategory> categories;
  final ChecklistTemplate? template;

  @override
  State<_TemplateEditorDialog> createState() => _TemplateEditorDialogState();
}

class _TemplateEditorDialogState extends State<_TemplateEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final List<ChecklistTemplateItemDraft> _items;

  @override
  void initState() {
    super.initState();
    final template = widget.template;
    _nameController = TextEditingController(text: template?.name ?? '');
    _descriptionController = TextEditingController(
      text: template?.description ?? '',
    );
    _items = template == null
        ? []
        : template.items.map((item) => item.toDraft()).toList();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _addOrEditItem({int? index}) async {
    final existing = index == null ? null : _items[index];
    final result = await showDialog<ChecklistTemplateItemDraft>(
      context: context,
      builder: (_) => _TemplateItemDialog(
        categories: widget.categories,
        initial: existing,
      ),
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        _items.add(result);
      } else {
        _items[index] = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.template != null;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      scrollable: true,
      title: Text(editing ? 'Edit template' : 'Create template'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Template name',
                  hintText: 'e.g. Weekend hiking',
                  prefixIcon: Icon(Icons.library_books_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a template name.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                minLines: 2,
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Optional notes about when to use this template',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Template items (${_items.length})',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addOrEditItem,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add item'),
                  ),
                ],
              ),
              if (_items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No items yet. You can add items now or later.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (var i = 0; i < _items.length; i++)
                  Card(
                    margin: const EdgeInsets.only(top: 6),
                    child: ListTile(
                      dense: true,
                      title: Text('${_items[i].itemName} ×${_items[i].quantity}'),
                      subtitle: _items[i].notes.isEmpty
                          ? null
                          : Text(
                              _items[i].notes,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit ${_items[i].itemName}',
                            onPressed: () => _addOrEditItem(index: i),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Remove ${_items[i].itemName}',
                            onPressed: () => setState(() => _items.removeAt(i)),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: colors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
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
              _TemplateDraft(
                name: _nameController.text.trim(),
                description: _descriptionController.text.trim(),
                items: List.of(_items),
              ),
            );
          },
          child: Text(editing ? 'Save changes' : 'Create'),
        ),
      ],
    );
  }
}

class _TemplateItemDialog extends StatefulWidget {
  const _TemplateItemDialog({required this.categories, this.initial});

  final List<GearCategory> categories;
  final ChecklistTemplateItemDraft? initial;

  @override
  State<_TemplateItemDialog> createState() => _TemplateItemDialogState();
}

class _TemplateItemDialogState extends State<_TemplateItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _notesController;
  late String _categoryValue;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.itemName ?? '');
    _quantityController = TextEditingController(
      text: (initial?.quantity ?? 1).toString(),
    );
    _notesController = TextEditingController(text: initial?.notes ?? '');
    final candidate = initial?.categoryId == null
        ? 'none'
        : '${initial!.hasCustomCategory ? 'custom' : 'built-in'}:${initial.categoryId}';
    final matches = widget.categories.any(
      (cat) => '${cat.isCustom ? 'custom' : 'built-in'}:${cat.id}' == candidate,
    );
    _categoryValue = matches ? candidate : 'none';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return AlertDialog(
      scrollable: true,
      title: Text(editing ? 'Edit template item' : 'Add template item'),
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
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Item name',
                  hintText: 'e.g. Trail map',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter an item name.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity'),
                validator: (value) {
                  final parsed = int.tryParse((value ?? '').trim());
                  if (parsed == null || parsed < 1 || parsed > 999) {
                    return 'Enter 1–999.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _categoryValue,
                decoration: const InputDecoration(labelText: 'Category'),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Optional details',
                ),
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
                (cat) =>
                    '${cat.isCustom ? 'custom' : 'built-in'}:${cat.id}' ==
                    _categoryValue,
              );
            }
            Navigator.pop(
              context,
              ChecklistTemplateItemDraft(
                itemName: _nameController.text.trim(),
                quantity: int.parse(_quantityController.text.trim()),
                notes: _notesController.text.trim(),
                categoryId: category?.id,
                hasCustomCategory: category?.isCustom ?? false,
              ),
            );
          },
          child: Text(editing ? 'Save item' : 'Add item'),
        ),
      ],
    );
  }
}

class _TemplateDraft {
  const _TemplateDraft({
    required this.name,
    required this.description,
    required this.items,
  });

  final String name;
  final String description;
  final List<ChecklistTemplateItemDraft> items;
}

class _TemplatesData {
  const _TemplatesData({required this.templates, required this.categories});

  final List<ChecklistTemplate> templates;
  final List<GearCategory> categories;
}
