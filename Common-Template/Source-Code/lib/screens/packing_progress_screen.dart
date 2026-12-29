import 'package:material_ui/material_ui.dart';

import '../models/checklist_item.dart';
import '../models/gear_item.dart';
import '../models/trip.dart';
import '../services/checklist_service.dart';
import '../services/checklist_share_service.dart';
import '../services/checklist_template_service.dart';
import '../services/gear_category_service.dart';
import '../services/gear_library_service.dart';
import '../services/trip_service.dart';
import 'trip_checklist_screen.dart';

class PackingProgressScreen extends StatefulWidget {
  const PackingProgressScreen({
    super.key,
    required this.tripService,
    required this.checklistService,
    required this.shareService,
    required this.templateService,
    required this.categoryService,
    required this.gearService,
    required this.onChecklistChanged,
  });

  final TripService tripService;
  final ChecklistService checklistService;
  final ChecklistShareService shareService;
  final ChecklistTemplateService templateService;
  final GearCategoryService categoryService;
  final GearLibraryService gearService;
  final VoidCallback onChecklistChanged;

  @override
  State<PackingProgressScreen> createState() => _PackingProgressScreenState();
}

class _PackingProgressScreenState extends State<PackingProgressScreen> {
  late Future<_PackingProgressData> _dataFuture;

  @override
  void initState() {
    super.initState();
    _dataFuture = _loadData();
  }

  @override
  void didUpdateWidget(covariant PackingProgressScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripService != widget.tripService ||
        oldWidget.checklistService != widget.checklistService ||
        oldWidget.gearService != widget.gearService) {
      _refresh();
    }
  }

  Future<_PackingProgressData> _loadData() async {
    final initial = await Future.wait([
      widget.tripService.loadTrips(),
      widget.gearService.loadItems(),
    ]);
    final trips = initial[0] as List<Trip>;
    final gearItems = initial[1] as List<GearItem>;
    final checklists = await Future.wait(
      trips.map((trip) => widget.checklistService.loadItems(trip.id)),
    );
    final tripProgress = <_TripProgress>[];
    var totalItems = 0;
    var packedItems = 0;

    for (var i = 0; i < trips.length; i++) {
      final items = checklists[i];
      final packed = items.where((item) => item.isPacked).length;
      totalItems += items.length;
      packedItems += packed;
      tripProgress.add(_TripProgress(trip: trips[i], items: items));
    }

    final essentialItems =
        gearItems.where((item) => item.isEssential).toList();

    return _PackingProgressData(
      totalItems: totalItems,
      packedItems: packedItems,
      essentialItems: essentialItems,
      tripProgress: tripProgress,
    );
  }

  void _refresh() {
    setState(() {
      _dataFuture = _loadData();
    });
  }

  void _openTripChecklist(Trip trip) {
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
                widget.onChecklistChanged();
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
        title: const Text('Packing Progress'),
        actions: [
          IconButton(
            tooltip: 'Refresh progress',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<_PackingProgressData>(
              future: _dataFuture,
              builder: (context, snapshot) {
                final data = snapshot.data;
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting &&
                    data == null;
                final error = snapshot.error;

                if (isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (error != null || data == null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Could not load packing progress: $error',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.error,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final remainingItems = data.totalItems - data.packedItems;
                final progress = data.totalItems == 0
                    ? 0.0
                    : data.packedItems / data.totalItems;
                final progressPercent = (progress * 100).round();

                return ListView(
                  padding: const EdgeInsets.all(20),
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
                                    'Overall progress',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$progressPercent%',
                                  key: const Key('progress-screen-percent'),
                                  style: textTheme.titleLarge?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                key: const Key('progress-screen-bar'),
                                value: progress,
                                minHeight: 12,
                                backgroundColor: colors.surfaceContainerHighest,
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetricTile(
                                    label: 'Total items',
                                    value: '${data.totalItems}',
                                    valueKey: const Key('progress-total-items'),
                                    icon: Icons.inventory_2_outlined,
                                    color: colors.onSurface,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MetricTile(
                                    label: 'Packed items',
                                    value: '${data.packedItems}',
                                    valueKey: const Key(
                                      'progress-packed-items',
                                    ),
                                    icon: Icons.check_circle_outline_rounded,
                                    color: colors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetricTile(
                                    label: 'Remaining items',
                                    value: '$remainingItems',
                                    valueKey: const Key(
                                      'progress-remaining-items',
                                    ),
                                    icon: Icons.pending_actions_rounded,
                                    color: colors.onSurface,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MetricTile(
                                    label: 'Essential items',
                                    value: '${data.essentialItems.length}',
                                    valueKey: const Key(
                                      'progress-essential-items',
                                    ),
                                    icon: Icons.star_outline_rounded,
                                    color: colors.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Progress by trip',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (data.tripProgress.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'No trips yet. Create a trip to track packing progress.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      for (final entry in data.tripProgress) ...[
                        _TripProgressCard(
                          entry: entry,
                          onTap: () => _openTripChecklist(entry.trip),
                        ),
                        const SizedBox(height: 10),
                      ],
                    const SizedBox(height: 16),
                    Text(
                      'Essential items',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (data.essentialItems.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'No items marked as essential in your Gear Library yet.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      Card(
                        child: Column(
                          children: [
                            for (
                              var i = 0;
                              i < data.essentialItems.length;
                              i++
                            ) ...[
                              ListTile(
                                leading: Icon(
                                  Icons.star_rounded,
                                  color: colors.secondary,
                                ),
                                title: Text(
                                  data.essentialItems[i].name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: data.essentialItems[i].notes.isEmpty
                                    ? null
                                    : Text(
                                        data.essentialItems[i].notes,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                              ),
                              if (i < data.essentialItems.length - 1)
                                const Divider(height: 1),
                            ],
                          ],
                        ),
                      ),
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

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.valueKey,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            key: valueKey,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TripProgressCard extends StatelessWidget {
  const _TripProgressCard({required this.entry, required this.onTap});

  final _TripProgress entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final total = entry.items.length;
    final packed = entry.items.where((i) => i.isPacked).length;
    final remaining = total - packed;
    final progress = total == 0 ? 0.0 : packed / total;
    final percent = (progress * 100).round();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.trip.destination,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: colors.surfaceContainerHighest,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$packed packed · $remaining remaining · $total ${total == 1 ? 'item' : 'items'}',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripProgress {
  const _TripProgress({required this.trip, required this.items});

  final Trip trip;
  final List<ChecklistItem> items;
}

class _PackingProgressData {
  const _PackingProgressData({
    required this.totalItems,
    required this.packedItems,
    required this.essentialItems,
    required this.tripProgress,
  });

  final int totalItems;
  final int packedItems;
  final List<GearItem> essentialItems;
  final List<_TripProgress> tripProgress;
}
