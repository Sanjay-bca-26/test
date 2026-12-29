import 'package:material_ui/material_ui.dart';

import '../widgets/trip_countdown_badge.dart';
import '../models/checklist_template.dart';
import '../models/trip.dart';
import '../services/checklist_service.dart';
import '../services/checklist_share_service.dart';
import '../services/checklist_template_service.dart';
import '../services/gear_category_service.dart';
import '../services/trip_service.dart';
import 'trip_checklist_screen.dart';
import 'trip_history_screen.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({
    super.key,
    required this.tripService,
    required this.checklistService,
    required this.checklistShareService,
    required this.checklistTemplateService,
    required this.categoryService,
    required this.totalTrips,
    required this.onTripsChanged,
  });

  final TripService tripService;
  final ChecklistService checklistService;
  final ChecklistShareService checklistShareService;
  final ChecklistTemplateService checklistTemplateService;
  final GearCategoryService categoryService;
  final int? totalTrips;
  final VoidCallback onTripsChanged;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  late Future<List<Trip>> _tripsFuture;
  bool _isSaving = false;
  Object? _actionError;

  @override
  void initState() {
    super.initState();
    _tripsFuture = widget.tripService.loadTrips();
  }

  @override
  void didUpdateWidget(covariant TripsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripService != widget.tripService) {
      _loadTrips();
    }
  }

  void _loadTrips() {
    setState(() {
      _actionError = null;
      _tripsFuture = widget.tripService.loadTrips();
    });
  }

  Future<void> _addTrip() async {
    List<ChecklistTemplate> templates = const [];
    try {
      templates = await widget.checklistTemplateService.loadTemplates();
    } catch (_) {
      // Allow creating a trip even if templates fail to load.
    }
    if (!mounted) return;
    final tripDetails = await showDialog<_TripDetails>(
      context: context,
      builder: (_) => _TripFormDialog(templates: templates),
    );
    if (tripDetails == null || !mounted) return;
    await _saveTrip(tripDetails);
  }

  Future<void> _editTrip(Trip trip) async {
    final tripDetails = await showDialog<_TripDetails>(
      context: context,
      builder: (_) => _TripFormDialog(trip: trip),
    );
    if (tripDetails == null || !mounted) return;
    await _saveTrip(tripDetails, trip: trip);
  }

  Future<void> _saveTrip(_TripDetails details, {Trip? trip}) async {
    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      String message;
      if (trip == null) {
        final created = await widget.tripService.createTrip(
          destination: details.destination,
          type: details.type,
          startsOn: details.startsOn,
          endsOn: details.endsOn,
        );
        final selectedTemplate = details.template;
        if (selectedTemplate != null && selectedTemplate.items.isNotEmpty) {
          await widget.checklistService.copyTemplateToTrip(
            tripId: created.id,
            template: selectedTemplate,
          );
          final count = selectedTemplate.items.length;
          message =
              'Trip added with $count ${count == 1 ? 'item' : 'items'} from "${selectedTemplate.name}".';
        } else {
          message = 'Trip added.';
        }
      } else {
        await widget.tripService.updateTrip(
          id: trip.id,
          destination: details.destination,
          type: details.type,
          startsOn: details.startsOn,
          endsOn: details.endsOn,
        );
        message = 'Trip updated.';
      }
      if (!mounted) return;
      _loadTrips();
      widget.onTripsChanged();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteTrip(Trip trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete trip?'),
        content: Text('Delete your trip to ${trip.destination}?'),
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
      await widget.tripService.deleteTrip(trip.id);
      if (!mounted) return;
      _loadTrips();
      widget.onTripsChanged();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Trip deleted.')));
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth < 380 ? 16.0 : 24.0;
    final compactHeader = screenWidth < 380;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: FutureBuilder<List<Trip>>(
            future: _tripsFuture,
            builder: (context, snapshot) {
              final trips = snapshot.data ?? const <Trip>[];
              final isLoading =
                  snapshot.connectionState == ConnectionState.waiting;
              final error = snapshot.error ?? _actionError;
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  20,
                  horizontalPadding,
                  24,
                ),
                children: [
                  if (compactHeader) ...[
                    Text(
                      'My trips',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Every getaway, ready when you are.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _isSaving ? null : _addTrip,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add trip'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TripHistoryScreen(
                                tripService: widget.tripService,
                                checklistService: widget.checklistService,
                                shareService: widget.checklistShareService,
                                templateService:
                                    widget.checklistTemplateService,
                                categoryService: widget.categoryService,
                                onTripsChanged: () {
                                  _loadTrips();
                                  widget.onTripsChanged();
                                },
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.history_rounded),
                          label: const Text('Trip History'),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'My trips',
                                style: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                'Every getaway, ready when you are.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: _isSaving ? null : _addTrip,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add trip'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => TripHistoryScreen(
                              tripService: widget.tripService,
                              checklistService: widget.checklistService,
                              shareService: widget.checklistShareService,
                              templateService: widget.checklistTemplateService,
                              categoryService: widget.categoryService,
                              onTripsChanged: () {
                                _loadTrips();
                                widget.onTripsChanged();
                              },
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.history_rounded),
                        label: const Text('Trip History'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colors.primaryContainer,
                            foregroundColor: colors.primary,
                            child: const Icon(Icons.luggage_rounded),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              '${widget.totalTrips ?? trips.length} total trips',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isLoading)
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            IconButton(
                              tooltip: 'Refresh trips',
                              onPressed: _loadTrips,
                              icon: Icon(
                                Icons.refresh_rounded,
                                color: colors.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Could not load or save trips: $error',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ],
                  if (!isLoading && error == null && trips.isEmpty) ...[
                    const SizedBox(height: 42),
                    Icon(Icons.map_outlined, size: 48, color: colors.primary),
                    const SizedBox(height: 12),
                    Text(
                      'Your next trip starts here.',
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Add a destination and travel dates to start planning.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  for (final trip in trips) ...[
                    const SizedBox(height: 12),
                    _TripCard(
                      trip: trip,
                      onView: () => _showTrip(trip),
                      onOpenChecklist: () => _openChecklist(trip),
                      onEdit: _isSaving ? null : () => _editTrip(trip),
                      onDelete: _isSaving ? null : () => _deleteTrip(trip),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openChecklist(Trip trip) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TripChecklistScreen(
          trip: trip,
          checklistService: widget.checklistService,
          shareService: widget.checklistShareService,
          templateService: widget.checklistTemplateService,
          categoryService: widget.categoryService,
          onChecklistChanged: widget.onTripsChanged,
        ),
      ),
    );
  }

  void _showTrip(Trip trip) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.travel_explore_rounded),
        title: Text(trip.destination),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_tripDateLabel(trip)),
            const SizedBox(height: 12),
            TripCountdownBadge(
              startsOn: trip.startsOn,
              keyPrefix: 'trip-details',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _openChecklist(trip);
            },
            icon: const Icon(Icons.checklist_rounded),
            label: const Text('Open checklist'),
          ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.onView,
    required this.onOpenChecklist,
    required this.onEdit,
    required this.onDelete,
  });

  final Trip trip;
  final VoidCallback onView;
  final VoidCallback onOpenChecklist;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onView,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colors.secondaryContainer,
                foregroundColor: colors.secondary,
                child: Icon(_tripTypeIcon(trip.type)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.destination,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      trip.type.label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _tripDateLabel(trip),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Checklist for ${trip.destination}',
                onPressed: onOpenChecklist,
                icon: Icon(Icons.checklist_rounded, color: colors.primary),
              ),
              IconButton(
                tooltip: 'Edit ${trip.destination}',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete ${trip.destination}',
                onPressed: onDelete,
                icon: Icon(Icons.delete_outline_rounded, color: colors.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripFormDialog extends StatefulWidget {
  const _TripFormDialog({this.trip, this.templates = const []});

  final Trip? trip;
  final List<ChecklistTemplate> templates;

  @override
  State<_TripFormDialog> createState() => _TripFormDialogState();
}

class _TripFormDialogState extends State<_TripFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _destinationController;
  late DateTime _startsOn;
  late DateTime _endsOn;
  late TripType _type;
  String? _selectedTemplateId;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _destinationController = TextEditingController(
      text: widget.trip?.destination ?? '',
    );
    _startsOn = widget.trip?.startsOn ?? DateTime(now.year, now.month, now.day);
    _endsOn = widget.trip?.endsOn ?? _startsOn;
    _type = widget.trip?.type ?? TripType.other;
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
      helpText: 'Select travel dates',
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
    final isEditing = widget.trip != null;
    return AlertDialog(
      scrollable: true,
      title: Text(isEditing ? 'Edit trip' : 'Add a trip'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _destinationController,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Destination',
                  hintText: 'e.g. Kyoto, Japan',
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
                        child: Row(
                          children: [
                            Icon(_tripTypeIcon(type), size: 20),
                            const SizedBox(width: 10),
                            Text(type.label),
                          ],
                        ),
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
                label: Text(
                  '${_formatDate(_startsOn)} – ${_formatDate(_endsOn)}',
                  textAlign: TextAlign.center,
                ),
              ),
              if (!isEditing && widget.templates.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedTemplateId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Checklist template',
                    prefixIcon: Icon(Icons.library_books_outlined),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'None (empty checklist)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    for (final template in widget.templates)
                      DropdownMenuItem<String?>(
                        value: template.id,
                        child: Text(
                          '${template.name} (${template.itemCount})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedTemplateId = value),
                ),
              ],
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
            ChecklistTemplate? template;
            if (_selectedTemplateId != null) {
              template = widget.templates.firstWhere(
                (item) => item.id == _selectedTemplateId,
              );
            }
            Navigator.pop(
              context,
              _TripDetails(
                destination: _destinationController.text.trim(),
                type: _type,
                startsOn: _startsOn,
                endsOn: _endsOn,
                template: template,
              ),
            );
          },
          child: Text(isEditing ? 'Save changes' : 'Add trip'),
        ),
      ],
    );
  }
}

class _TripDetails {
  const _TripDetails({
    required this.destination,
    required this.type,
    required this.startsOn,
    required this.endsOn,
    this.template,
  });

  final String destination;
  final TripType type;
  final DateTime startsOn;
  final DateTime endsOn;
  final ChecklistTemplate? template;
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

IconData _tripTypeIcon(TripType type) {
  return switch (type) {
    TripType.trekking => Icons.terrain_rounded,
    TripType.beach => Icons.beach_access_rounded,
    TripType.business => Icons.business_center_rounded,
    TripType.camping => Icons.local_fire_department_rounded,
    TripType.familyVacation => Icons.family_restroom_rounded,
    TripType.roadTrip => Icons.directions_car_rounded,
    TripType.other => Icons.explore_rounded,
  };
}
