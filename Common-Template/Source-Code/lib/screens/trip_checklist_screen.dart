import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/checklist_item.dart';
import '../models/checklist_share.dart';
import '../models/checklist_template.dart';
import '../models/gear_category.dart';
import '../models/trip.dart';
import '../services/checklist_service.dart';
import '../services/checklist_share_service.dart';
import '../services/checklist_template_service.dart';
import '../services/gear_category_service.dart';
import '../utils/checklist_export.dart';
import '../utils/packing_suggestions.dart';
import '../widgets/trip_countdown_badge.dart';

enum _ChecklistFilter { all, unpacked, packed }

class TripChecklistScreen extends StatefulWidget {
  const TripChecklistScreen({
    super.key,
    required this.trip,
    required this.checklistService,
    required this.shareService,
    required this.templateService,
    required this.categoryService,
    required this.onChecklistChanged,
  });

  final Trip trip;
  final ChecklistService checklistService;
  final ChecklistShareService shareService;
  final ChecklistTemplateService templateService;
  final GearCategoryService categoryService;
  final VoidCallback onChecklistChanged;

  @override
  State<TripChecklistScreen> createState() => _TripChecklistScreenState();
}

class _TripChecklistScreenState extends State<TripChecklistScreen> {
  late Future<_ChecklistData> _dataFuture;
  StreamSubscription<void>? _realtimeSub;
  _ChecklistFilter _filter = _ChecklistFilter.all;
  final Set<String> _dismissedSuggestions = {};
  bool _isSaving = false;
  Object? _actionError;

  @override
  void initState() {
    super.initState();
    _dataFuture = _loadData();
    _subscribeRealtime();
  }

  @override
  void didUpdateWidget(covariant TripChecklistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trip.id != widget.trip.id ||
        oldWidget.checklistService != widget.checklistService ||
        oldWidget.categoryService != widget.categoryService) {
      _refresh();
      _subscribeRealtime();
    }
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  void _subscribeRealtime() {
    _realtimeSub?.cancel();
    _realtimeSub = widget.checklistService
        .watchTripChecklist(widget.trip.id)
        .listen((_) {
          if (!mounted) return;
          _refresh();
          widget.onChecklistChanged();
        });
  }

  Future<_ChecklistData> _loadData() async {
    final results = await Future.wait([
      widget.checklistService.loadItems(widget.trip.id),
      widget.categoryService.loadCategories(),
    ]);
    return _ChecklistData(
      items: results[0] as List<ChecklistItem>,
      categories: results[1] as List<GearCategory>,
    );
  }

  void _refresh() {
    setState(() {
      _actionError = null;
      _dataFuture = _loadData();
    });
  }

  Future<void> _openItemForm(
    List<GearCategory> categories, {
    ChecklistItem? item,
  }) async {
    final details = await showDialog<_ChecklistItemDetails>(
      context: context,
      builder: (_) =>
          _ChecklistItemFormDialog(categories: categories, item: item),
    );
    if (details == null || !mounted) return;

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      if (item == null) {
        await widget.checklistService.createItem(
          tripId: widget.trip.id,
          itemName: details.itemName,
          quantity: details.quantity,
          notes: details.notes,
          category: details.category,
        );
      } else {
        await widget.checklistService.updateItem(
          id: item.id,
          itemName: details.itemName,
          quantity: details.quantity,
          notes: details.notes,
          category: details.category,
        );
      }
      if (!mounted) return;
      _refresh();
      widget.onChecklistChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(item == null ? 'Item added.' : 'Item updated.')),
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _togglePacked(ChecklistItem item) async {
    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.checklistService.togglePacked(
        id: item.id,
        isPacked: !item.isPacked,
      );
      if (!mounted) return;
      _refresh();
      widget.onChecklistChanged();
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteItem(ChecklistItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove item?'),
        content: Text(
          'Remove "${item.itemName}" from ${widget.trip.destination} checklist?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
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
      await widget.checklistService.deleteItem(item.id);
      if (!mounted) return;
      _refresh();
      widget.onChecklistChanged();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Item removed.')));
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveAsTemplate(List<ChecklistItem> items) async {
    final result = await showDialog<_SaveTemplateDetails>(
      context: context,
      builder: (_) => _SaveTemplateDialog(
        defaultName: '${widget.trip.destination} Checklist',
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.templateService.createTemplate(
        name: result.name,
        description: result.description,
        items: items
            .map(
              (item) => ChecklistTemplateItemDraft(
                itemName: item.itemName,
                quantity: item.quantity,
                notes: item.notes,
                categoryId: item.categoryId,
                hasCustomCategory: item.hasCustomCategory,
              ),
            )
            .toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved "${result.name}" as a template.')),
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addSuggestion(
    PackingSuggestion suggestion,
    List<GearCategory> categories,
  ) async {
    GearCategory? category;
    for (final cat in categories) {
      if (!cat.isCustom && cat.id == suggestion.categorySlug) {
        category = cat;
        break;
      }
    }
    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.checklistService.createItem(
        tripId: widget.trip.id,
        itemName: suggestion.itemName,
        quantity: suggestion.quantity,
        notes: suggestion.notes,
        category: category,
      );
      if (!mounted) return;
      _refresh();
      widget.onChecklistChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added "${suggestion.itemName}".')),
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _dismissSuggestion(PackingSuggestion suggestion) {
    setState(() {
      _dismissedSuggestions.add(suggestion.itemName.toLowerCase());
    });
  }

  Future<void> _openShareDialog() async {
    if (!widget.shareService.isAvailable) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sharing unavailable'),
          content: Text(
            widget.shareService.unavailableReason ??
                'Checklist sharing is unavailable in local-only mode.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => _ShareChecklistDialog(
        trip: widget.trip,
        shareService: widget.shareService,
      ),
    );
  }

  Future<void> _exportPdf(_ChecklistData data) async {
    try {
      await exportChecklistPdf(
        trip: widget.trip,
        items: data.items,
        categories: data.categories,
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    }
  }

  Future<void> _printChecklist(_ChecklistData data) async {
    try {
      await printChecklist(
        trip: widget.trip,
        items: data.items,
        categories: data.categories,
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    }
  }

  Future<void> _exportCsv(_ChecklistData data) async {
    final csv = buildChecklistCsv(
      trip: widget.trip,
      items: data.items,
      categories: data.categories,
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Export CSV'),
        content: SizedBox(
          width: 460,
          child: SelectableText(
            csv,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('CSV copied to clipboard.')),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy CSV'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.trip.destination),
        actions: [
          IconButton(
            tooltip: 'Share checklist',
            onPressed: _openShareDialog,
            icon: const Icon(Icons.share_outlined),
          ),
          FutureBuilder<_ChecklistData>(
            future: _dataFuture,
            builder: (context, snapshot) {
              final data = snapshot.data;
              final items = data?.items;
              return IconButton(
                tooltip: 'Save as template',
                onPressed: _isSaving || items == null || items.isEmpty
                    ? null
                    : () => _saveAsTemplate(items),
                icon: const Icon(Icons.bookmark_add_outlined),
              );
            },
          ),
          FutureBuilder<_ChecklistData>(
            future: _dataFuture,
            builder: (context, snapshot) {
              final data = snapshot.data;
              return PopupMenuButton<String>(
                tooltip: 'Export and print',
                enabled: data != null,
                onSelected: (action) {
                  if (data == null) return;
                  if (action == 'pdf') _exportPdf(data);
                  if (action == 'csv') _exportCsv(data);
                  if (action == 'print') _printChecklist(data);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'pdf',
                    child: ListTile(
                      leading: Icon(Icons.picture_as_pdf_outlined),
                      title: Text('Export PDF'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'csv',
                    child: ListTile(
                      leading: Icon(Icons.table_chart_outlined),
                      title: Text('Export CSV'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'print',
                    child: ListTile(
                      leading: Icon(Icons.print_outlined),
                      title: Text('Print'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<_ChecklistData>(
              future: _dataFuture,
              builder: (context, snapshot) {
                final data = snapshot.data;
                final error = snapshot.error ?? _actionError;
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting &&
                    data == null;

                final allItems = data?.items ?? const <ChecklistItem>[];
                final categories = data?.categories ?? const <GearCategory>[];
                final packedCount = allItems
                    .where((item) => item.isPacked)
                    .length;
                final totalCount = allItems.length;
                final leftCount = totalCount - packedCount;
                final progress = totalCount == 0
                    ? 0.0
                    : packedCount / totalCount;
                final progressPercent = (progress * 100).round();

                final visibleItems = switch (_filter) {
                  _ChecklistFilter.all => allItems,
                  _ChecklistFilter.unpacked =>
                    allItems.where((item) => !item.isPacked).toList(),
                  _ChecklistFilter.packed =>
                    allItems.where((item) => item.isPacked).toList(),
                };

                final existingNames = allItems
                    .map((item) => item.itemName.trim().toLowerCase())
                    .toSet();
                final suggestions = suggestionsForTripType(widget.trip.type)
                    .where((s) {
                      final key = s.itemName.toLowerCase();
                      return !existingNames.contains(key) &&
                          !_dismissedSuggestions.contains(key);
                    })
                    .toList();

                final grouped = _groupByCategory(visibleItems, categories);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Packing checklist',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (!isLoading)
                                  Text(
                                    '$progressPercent%',
                                    key: const Key('checklist-completion-pct'),
                                    style: textTheme.titleMedium?.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.trip.type.label,
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TripCountdownBadge(
                              startsOn: widget.trip.startsOn,
                              keyPrefix: 'trip-checklist',
                            ),
                            const SizedBox(height: 14),
                            if (isLoading)
                              const LinearProgressIndicator()
                            else ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 10,
                                  backgroundColor:
                                      colors.surfaceContainerHighest,
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _SummaryStat(
                                      label: 'Packed',
                                      value: '$packedCount',
                                      valueKey: const Key(
                                        'checklist-packed-count',
                                      ),
                                      color: colors.primary,
                                    ),
                                  ),
                                  Expanded(
                                    child: _SummaryStat(
                                      label: 'Remaining',
                                      value: '$leftCount',
                                      valueKey: const Key(
                                        'checklist-remaining-count',
                                      ),
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  Expanded(
                                    child: _SummaryStat(
                                      label: 'Complete',
                                      value: '$progressPercent%',
                                      color: colors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$packedCount packed · $leftCount remaining · $totalCount ${totalCount == 1 ? 'item' : 'items'}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: _filter == _ChecklistFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _ChecklistFilter.all),
                        ),
                        ChoiceChip(
                          label: Text('Not packed ($leftCount)'),
                          selected: _filter == _ChecklistFilter.unpacked,
                          onSelected: (_) => setState(
                            () => _filter = _ChecklistFilter.unpacked,
                          ),
                        ),
                        ChoiceChip(
                          label: Text('Packed ($packedCount)'),
                          selected: _filter == _ChecklistFilter.packed,
                          onSelected: (_) =>
                              setState(() => _filter = _ChecklistFilter.packed),
                        ),
                      ],
                    ),
                    if (isLoading) ...[
                      const SizedBox(height: 36),
                      const Center(child: CircularProgressIndicator()),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Could not load or save checklist: $error',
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
                    if (!isLoading && error == null && allItems.isEmpty) ...[
                      const SizedBox(height: 44),
                      Icon(
                        Icons.checklist_rounded,
                        size: 48,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No items in this checklist yet.',
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Tap "Add item" to start packing for ${widget.trip.destination}.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (!isLoading &&
                        error == null &&
                        allItems.isNotEmpty &&
                        visibleItems.isEmpty) ...[
                      const SizedBox(height: 36),
                      Text(
                        _filter == _ChecklistFilter.packed
                            ? 'Nothing packed yet.'
                            : 'All items are packed!',
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    for (final group in grouped) ...[
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Icon(
                            _categoryIcon(group.category?.iconKey),
                            size: 18,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              group.label,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${group.items.where((i) => i.isPacked).length}/${group.items.length}',
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final item in group.items) ...[
                        const SizedBox(height: 6),
                        _ChecklistItemCard(
                          item: item,
                          onToggle: _isSaving
                              ? null
                              : () => _togglePacked(item),
                          onEdit: _isSaving || data == null
                              ? null
                              : () =>
                                    _openItemForm(data.categories, item: item),
                          onDelete: _isSaving ? null : () => _deleteItem(item),
                        ),
                      ],
                    ],
                    if (!isLoading &&
                        (suggestions.isNotEmpty ||
                            _dismissedSuggestions.isNotEmpty)) ...[
                      const SizedBox(height: 20),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_awesome_outlined,
                                    size: 18,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Suggested for ${widget.trip.type.label}',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (_dismissedSuggestions.isNotEmpty)
                                    TextButton(
                                      onPressed: () =>
                                          setState(_dismissedSuggestions.clear),
                                      child: const Text('Restore'),
                                    ),
                                ],
                              ),
                              if (suggestions.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final suggestion in suggestions)
                                      InputChip(
                                        avatar: const Icon(
                                          Icons.add_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          suggestion.quantity > 1
                                              ? '${suggestion.itemName} ×${suggestion.quantity}'
                                              : suggestion.itemName,
                                        ),
                                        onPressed: _isSaving || data == null
                                            ? null
                                            : () => _addSuggestion(
                                                suggestion,
                                                data.categories,
                                              ),
                                        deleteButtonTooltipMessage:
                                            'Remove suggestion ${suggestion.itemName}',
                                        onDeleted: () =>
                                            _dismissSuggestion(suggestion),
                                      ),
                                  ],
                                ),
                              ] else
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'All suggestions hidden. Tap Restore to bring them back.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
      floatingActionButton: FutureBuilder<_ChecklistData>(
        future: _dataFuture,
        builder: (context, snapshot) {
          final categories = snapshot.data?.categories;
          return FloatingActionButton.extended(
            onPressed: _isSaving || categories == null
                ? null
                : () => _openItemForm(categories),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add item'),
          );
        },
      ),
    );
  }
}

class _ChecklistItemCard extends StatelessWidget {
  const _ChecklistItemCard({
    required this.item,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final ChecklistItem item;
  final VoidCallback? onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
          child: Row(
            children: [
              Checkbox(
                value: item.isPacked,
                onChanged: onToggle == null ? null : (_) => onToggle!(),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.itemName,
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration: item.isPacked
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: item.isPacked
                                  ? colors.onSurfaceVariant
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '×${item.quantity}',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.onSecondaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.notes.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: item.isPacked
                                ? colors.primaryContainer
                                : colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.isPacked
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 12,
                                color: item.isPacked
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                item.isPacked ? 'Packed' : 'Not packed',
                                style: textTheme.labelSmall?.copyWith(
                                  color: item.isPacked
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Actions for ${item.itemName}',
                onSelected: (action) {
                  if (action == 'toggle') onToggle?.call();
                  if (action == 'edit') onEdit?.call();
                  if (action == 'delete') onDelete?.call();
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'toggle',
                    child: ListTile(
                      leading: Icon(
                        item.isPacked
                            ? Icons.radio_button_unchecked_rounded
                            : Icons.check_circle_outline_rounded,
                      ),
                      title: Text(
                        item.isPacked ? 'Mark as not packed' : 'Mark as packed',
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline_rounded),
                      title: Text('Remove'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChecklistItemFormDialog extends StatefulWidget {
  const _ChecklistItemFormDialog({required this.categories, this.item});

  final List<GearCategory> categories;
  final ChecklistItem? item;

  @override
  State<_ChecklistItemFormDialog> createState() =>
      _ChecklistItemFormDialogState();
}

class _ChecklistItemFormDialogState extends State<_ChecklistItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _notesController;
  late String _categoryValue;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.itemName ?? '');
    _quantityController = TextEditingController(
      text: (item?.quantity ?? 1).toString(),
    );
    _notesController = TextEditingController(text: item?.notes ?? '');
    final initialValue = item?.categoryId == null
        ? 'none'
        : '${item!.hasCustomCategory ? 'custom' : 'built-in'}:${item.categoryId}';
    final hasMatchingCategory = widget.categories.any(
      (cat) =>
          '${cat.isCustom ? 'custom' : 'built-in'}:${cat.id}' == initialValue,
    );
    _categoryValue = hasMatchingCategory ? initialValue : 'none';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _stepQuantity(int delta) {
    final current = int.tryParse(_quantityController.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 999);
    _quantityController.text = next.toString();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return AlertDialog(
      scrollable: true,
      title: Text(editing ? 'Edit checklist item' : 'Add checklist item'),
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
                  hintText: 'e.g. Hiking socks',
                  prefixIcon: Icon(Icons.checklist_rounded),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter an item name.'
                    : null,
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        prefixIcon: Icon(Icons.numbers_rounded),
                      ),
                      validator: (value) {
                        final parsed = int.tryParse((value ?? '').trim());
                        if (parsed == null || parsed < 1 || parsed > 999) {
                          return 'Enter 1–999.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: IconButton.outlined(
                      tooltip: 'Decrease quantity',
                      onPressed: () => _stepQuantity(-1),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: IconButton.outlined(
                      tooltip: 'Increase quantity',
                      onPressed: () => _stepQuantity(1),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Optional details (e.g. wool, keep accessible)',
                  prefixIcon: Icon(Icons.notes_rounded),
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
                (value) =>
                    '${value.isCustom ? 'custom' : 'built-in'}:${value.id}' ==
                    _categoryValue,
              );
            }
            Navigator.pop(
              context,
              _ChecklistItemDetails(
                itemName: _nameController.text.trim(),
                quantity: int.parse(_quantityController.text.trim()),
                notes: _notesController.text.trim(),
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

class _ChecklistItemDetails {
  const _ChecklistItemDetails({
    required this.itemName,
    required this.quantity,
    required this.notes,
    required this.category,
  });

  final String itemName;
  final int quantity;
  final String notes;
  final GearCategory? category;
}

class _ShareChecklistDialog extends StatefulWidget {
  const _ShareChecklistDialog({required this.trip, required this.shareService});

  final Trip trip;
  final ChecklistShareService shareService;

  @override
  State<_ShareChecklistDialog> createState() => _ShareChecklistDialogState();
}

class _ShareChecklistDialogState extends State<_ShareChecklistDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  SharePermission _permission = SharePermission.viewer;
  late Future<List<ChecklistShare>> _sharesFuture;
  bool _isSaving = false;
  Object? _actionError;

  @override
  void initState() {
    super.initState();
    _sharesFuture = widget.shareService.loadShares(widget.trip.id);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _actionError = null;
      _sharesFuture = widget.shareService.loadShares(widget.trip.id);
    });
  }

  Future<void> _share(List<ChecklistShare> existingShares) async {
    if (!_formKey.currentState!.validate()) return;
    final email = _emailController.text.trim().toLowerCase();
    if (existingShares.any((share) => share.sharedWithEmail == email)) {
      setState(() => _actionError = 'Already shared with $email.');
      return;
    }

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.shareService.shareChecklist(
        tripId: widget.trip.id,
        email: email,
        permission: _permission,
      );
      if (!mounted) return;
      _emailController.clear();
      _refresh();
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _updatePermission(
    ChecklistShare share,
    SharePermission permission,
  ) async {
    if (share.permission == permission) return;
    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.shareService.updatePermission(
        shareId: share.id,
        permission: permission,
      );
      if (!mounted) return;
      _refresh();
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _removeShare(ChecklistShare share) async {
    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.shareService.removeShare(share.id);
      if (!mounted) return;
      _refresh();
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

    return AlertDialog(
      scrollable: true,
      title: Text('Share ${widget.trip.destination}'),
      content: SizedBox(
        width: 460,
        child: FutureBuilder<List<ChecklistShare>>(
          future: _sharesFuture,
          builder: (context, snapshot) {
            final shares = snapshot.data ?? const <ChecklistShare>[];
            final isLoading =
                snapshot.connectionState == ConnectionState.waiting &&
                snapshot.data == null;
            final error = snapshot.error ?? _actionError;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'User email',
                          hintText: 'friend@example.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          if (text.isEmpty || !text.contains('@')) {
                            return 'Enter a valid email address.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<SharePermission>(
                        initialValue: _permission,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Permission',
                          prefixIcon: Icon(Icons.shield_outlined),
                        ),
                        items: [
                          for (final permission in SharePermission.values)
                            DropdownMenuItem(
                              value: permission,
                              child: Text(
                                '${permission.label} — ${permission.description}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _permission = value);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: _isSaving ? null : () => _share(shares),
                        icon: const Icon(Icons.person_add_outlined),
                        label: const Text('Share'),
                      ),
                    ],
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '$error',
                    style: textTheme.bodySmall?.copyWith(color: colors.error),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Shared with (${shares.length})',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (shares.isEmpty)
                  Text(
                    'Not shared with anyone yet.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  )
                else
                  for (final share in shares)
                    Card(
                      margin: const EdgeInsets.only(top: 6),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                share.sharedWithEmail,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<SharePermission>(
                              value: share.permission,
                              underline: const SizedBox.shrink(),
                              onChanged: _isSaving
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        _updatePermission(share, value);
                                      }
                                    },
                              items: [
                                for (final p in SharePermission.values)
                                  DropdownMenuItem(
                                    value: p,
                                    child: Text(p.label),
                                  ),
                              ],
                            ),
                            IconButton(
                              tooltip: 'Remove ${share.sharedWithEmail}',
                              onPressed: _isSaving
                                  ? null
                                  : () => _removeShare(share),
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
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class _SaveTemplateDetails {
  const _SaveTemplateDetails({required this.name, required this.description});

  final String name;
  final String description;
}

class _SaveTemplateDialog extends StatefulWidget {
  const _SaveTemplateDialog({required this.defaultName});

  final String defaultName;

  @override
  State<_SaveTemplateDialog> createState() => _SaveTemplateDialogState();
}

class _SaveTemplateDialogState extends State<_SaveTemplateDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.defaultName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Save as template'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Template name',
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
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Optional notes',
                  prefixIcon: Icon(Icons.notes_rounded),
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
              _SaveTemplateDetails(
                name: _nameController.text.trim(),
                description: _descriptionController.text.trim(),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
    this.valueKey,
  });

  final String label;
  final String value;
  final Color color;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          key: valueKey,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _ChecklistData {
  const _ChecklistData({required this.items, required this.categories});

  final List<ChecklistItem> items;
  final List<GearCategory> categories;
}

class _CategoryGroup {
  const _CategoryGroup({
    required this.label,
    required this.category,
    required this.items,
  });

  final String label;
  final GearCategory? category;
  final List<ChecklistItem> items;
}

List<_CategoryGroup> _groupByCategory(
  List<ChecklistItem> items,
  List<GearCategory> categories,
) {
  final map = <String, List<ChecklistItem>>{};
  final categoryMap = <String, GearCategory>{};
  for (final cat in categories) {
    final key = '${cat.isCustom ? 'custom' : 'built-in'}:${cat.id}';
    categoryMap[key] = cat;
  }

  for (final item in items) {
    final key = item.categoryId == null
        ? 'none'
        : '${item.hasCustomCategory ? 'custom' : 'built-in'}:${item.categoryId}';
    final resolvedKey = categoryMap.containsKey(key) ? key : 'none';
    (map[resolvedKey] ??= []).add(item);
  }

  final groups = <_CategoryGroup>[];
  for (final cat in categories) {
    final key = '${cat.isCustom ? 'custom' : 'built-in'}:${cat.id}';
    final groupItems = map.remove(key);
    if (groupItems != null && groupItems.isNotEmpty) {
      groups.add(
        _CategoryGroup(label: cat.name, category: cat, items: groupItems),
      );
    }
  }
  final uncategorized = map['none'];
  if (uncategorized != null && uncategorized.isNotEmpty) {
    groups.add(
      _CategoryGroup(
        label: 'Uncategorized',
        category: null,
        items: uncategorized,
      ),
    );
  }
  return groups;
}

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
