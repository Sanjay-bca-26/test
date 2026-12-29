import 'package:material_ui/material_ui.dart';

import '../models/checklist_item.dart';
import '../models/checklist_template.dart';
import '../models/trip.dart';
import '../services/checklist_service.dart';
import '../services/checklist_share_service.dart';
import '../services/checklist_template_service.dart';
import '../services/gear_category_service.dart';
import '../services/trip_service.dart';
import 'trip_checklist_screen.dart';

class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({
    super.key,
    required this.tripService,
    required this.checklistService,
    required this.shareService,
    required this.templateService,
    required this.categoryService,
    required this.onTripsChanged,
  });

  final TripService tripService;
  final ChecklistService checklistService;
  final ChecklistShareService shareService;
  final ChecklistTemplateService templateService;
  final GearCategoryService categoryService;
  final VoidCallback onTripsChanged;

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  late Future<List<_HistoryEntry>> _historyFuture;
  bool _isSaving = false;
  Object? _actionError;

  @override
  void initState() {
    super.initState();
    _historyFuture = _loadHistory();
  }

  Future<List<_HistoryEntry>> _loadHistory() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final trips = await widget.tripService.loadTrips();
    final pastTrips = trips.where((trip) {
      final reference = trip.endsOn ?? trip.startsOn;
      if (reference == null) return false;
      final dateOnly = DateTime(reference.year, reference.month, reference.day);
      return dateOnly.isBefore(today);
    }).toList()
      ..sort((a, b) {
        final aDate = a.endsOn ?? a.startsOn!;
        final bDate = b.endsOn ?? b.startsOn!;
        return bDate.compareTo(aDate);
      });

    final checklists = await Future.wait(
      pastTrips.map((trip) => widget.checklistService.loadItems(trip.id)),
    );
    return [
      for (var i = 0; i < pastTrips.length; i++)
        _HistoryEntry(trip: pastTrips[i], items: checklists[i]),
    ];
  }

  void _refresh() {
    setState(() {
      _actionError = null;
      _historyFuture = _loadHistory();
    });
  }

  Future<void> _reuseChecklist(_HistoryEntry entry) async {
    if (entry.items.isEmpty) return;
    final details = await showDialog<_ReuseChecklistDetails>(
      context: context,
      builder: (_) => _ReuseChecklistDialog(
        sourceTrip: entry.trip,
        itemCount: entry.items.length,
      ),
    );
    if (details == null || !mounted) return;

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      final createdTrip = await widget.tripService.createTrip(
        destination: details.destination,
        type: details.type,
        startsOn: details.startsOn,
        endsOn: details.endsOn,
      );
      final template = ChecklistTemplate(
        id: 'history-${entry.trip.id}',
        name: '${entry.trip.destination} Checklist',
        description: '',
        items: [
          for (var i = 0; i < entry.items.length; i++)
            ChecklistTemplateItem(
              id: entry.items[i].id,
              templateId: 'history-${entry.trip.id}',
              itemName: entry.items[i].itemName,
              quantity: entry.items[i].quantity,
              notes: entry.items[i].notes,
              categoryId: entry.items[i].categoryId,
              hasCustomCategory: entry.items[i].hasCustomCategory,
              sortOrder: i,
            ),
        ],
      );
      await widget.checklistService.copyTemplateToTrip(
        tripId: createdTrip.id,
        template: template,
      );
      if (!mounted) return;
      widget.onTripsChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Created "${createdTrip.destination}" with ${entry.items.length} reused ${entry.items.length == 1 ? 'item' : 'items'}.',
          ),
        ),
      );
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TripChecklistScreen(
            trip: createdTrip,
            checklistService: widget.checklistService,
            shareService: widget.shareService,
            templateService: widget.templateService,
            categoryService: widget.categoryService,
            onChecklistChanged: widget.onTripsChanged,
          ),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _viewChecklist(Trip trip) {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => TripChecklistScreen(
              trip: trip,
              checklistService: widget.checklistService,
              shareService: widget.shareService,
              templateService: widget.templateService,
              categoryService: widget.categoryService,
              onChecklistChanged: () {
                widget.onTripsChanged();
                _refresh();
              },
            ),
          ),
        )
        .then((_) {
          if (mounted) _refresh();
        });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip History'),
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<List<_HistoryEntry>>(
              future: _historyFuture,
              builder: (context, snapshot) {
                final entries = snapshot.data ?? const <_HistoryEntry>[];
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting &&
                    snapshot.data == null;
                final error = snapshot.error ?? _actionError;

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Previous trips',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Review past destinations, dates, and saved checklists you can reuse.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (isLoading) ...[
                      const SizedBox(height: 36),
                      const Center(child: CircularProgressIndicator()),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Could not load trip history: $error',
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
                    if (!isLoading && error == null && entries.isEmpty) ...[
                      const SizedBox(height: 44),
                      Icon(
                        Icons.history_rounded,
                        size: 48,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No previous trips yet.',
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Completed trips and their checklists will appear here.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    for (final entry in entries) ...[
                      const SizedBox(height: 14),
                      _HistoryTripCard(
                        entry: entry,
                        isBusy: _isSaving,
                        onViewChecklist: () => _viewChecklist(entry.trip),
                        onReuseChecklist: entry.items.isEmpty
                            ? null
                            : () => _reuseChecklist(entry),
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

class _HistoryTripCard extends StatelessWidget {
  const _HistoryTripCard({
    required this.entry,
    required this.isBusy,
    required this.onViewChecklist,
    required this.onReuseChecklist,
  });

  final _HistoryEntry entry;
  final bool isBusy;
  final VoidCallback onViewChecklist;
  final VoidCallback? onReuseChecklist;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final total = entry.items.length;
    final packed = entry.items.where((i) => i.isPacked).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.secondary,
                  child: const Icon(Icons.history_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.trip.destination,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${entry.trip.type.label} · ${_tripDateLabel(entry.trip)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              total == 0
                  ? 'No saved checklist items'
                  : '$total ${total == 1 ? 'item' : 'items'} saved · $packed packed',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (entry.items.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final item in entry.items.take(4))
                    Chip(
                      label: Text('${item.itemName} ×${item.quantity}'),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (entry.items.length > 4)
                    Chip(
                      label: Text('+${entry.items.length - 4} more'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onViewChecklist,
                  icon: const Icon(Icons.checklist_rounded, size: 18),
                  label: const Text('View checklist'),
                ),
                FilledButton.tonalIcon(
                  onPressed: isBusy || onReuseChecklist == null
                      ? null
                      : onReuseChecklist,
                  icon: const Icon(Icons.copy_all_rounded, size: 18),
                  label: const Text('Reuse checklist'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReuseChecklistDialog extends StatefulWidget {
  const _ReuseChecklistDialog({
    required this.sourceTrip,
    required this.itemCount,
  });

  final Trip sourceTrip;
  final int itemCount;

  @override
  State<_ReuseChecklistDialog> createState() => _ReuseChecklistDialogState();
}

class _ReuseChecklistDialogState extends State<_ReuseChecklistDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _destinationController;
  late DateTime _startsOn;
  late DateTime _endsOn;
  late TripType _type;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _destinationController = TextEditingController(
      text: widget.sourceTrip.destination,
    );
    _startsOn = DateTime(now.year, now.month, now.day);
    _endsOn = _startsOn;
    _type = widget.sourceTrip.type;
  }

  @override
  void dispose() {
    _destinationController.dispose();
    super.dispose();
  }

  Future<void> _chooseDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: _startsOn, end: _endsOn),
      helpText: 'Select new travel dates',
    );
    if (range != null) {
      setState(() {
        _startsOn = range.start;
        _endsOn = range.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Reuse checklist'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Create a new trip with ${widget.itemCount} ${widget.itemCount == 1 ? 'item' : 'items'} copied from ${widget.sourceTrip.destination}.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _destinationController,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'New destination',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a destination.'
                    : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<TripType>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Trip type',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: TripType.values
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(type.label),
                      ),
                    )
                    .toList(),
                onChanged: (type) {
                  if (type != null) setState(() => _type = type);
                },
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _chooseDates,
                icon: const Icon(Icons.calendar_month_rounded),
                label: Text('${_formatDate(_startsOn)} – ${_formatDate(_endsOn)}'),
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
              _ReuseChecklistDetails(
                destination: _destinationController.text.trim(),
                type: _type,
                startsOn: _startsOn,
                endsOn: _endsOn,
              ),
            );
          },
          child: const Text('Create trip'),
        ),
      ],
    );
  }
}

class _ReuseChecklistDetails {
  const _ReuseChecklistDetails({
    required this.destination,
    required this.type,
    required this.startsOn,
    required this.endsOn,
  });

  final String destination;
  final TripType type;
  final DateTime startsOn;
  final DateTime endsOn;
}

class _HistoryEntry {
  const _HistoryEntry({required this.trip, required this.items});

  final Trip trip;
  final List<ChecklistItem> items;
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

String _tripDateLabel(Trip trip) {
  final start = trip.startsOn;
  final end = trip.endsOn;
  if (start == null || end == null) return 'Travel dates not set';
  return '${_formatDate(start)} – ${_formatDate(end)}';
}
