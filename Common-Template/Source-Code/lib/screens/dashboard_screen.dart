import 'package:material_ui/material_ui.dart';

import '../models/dashboard_summary.dart';
import '../models/trip.dart';
import '../theme/app_theme.dart';
import '../widgets/packwise_mark.dart';
import '../widgets/trip_countdown_badge.dart';

class IncompleteChecklistAlert {
  const IncompleteChecklistAlert({
    required this.destination,
    required this.remainingCount,
  });

  final String destination;
  final int remainingCount;
}

class DashboardAlerts {
  const DashboardAlerts({
    this.upcomingTrips = const [],
    this.incompleteChecklists = const [],
    this.unpackedEssentials = const [],
  });

  final List<Trip> upcomingTrips;
  final List<IncompleteChecklistAlert> incompleteChecklists;
  final List<String> unpackedEssentials;

  int get totalCount =>
      upcomingTrips.length +
      incompleteChecklists.length +
      (unpackedEssentials.isEmpty ? 0 : 1);
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.displayName,
    required this.summary,
    this.alerts,
    this.trips = const [],
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.onOpenTrips,
    required this.onOpenPacking,
    required this.onOpenProfile,
  });

  final String displayName;
  final DashboardSummary? summary;
  final DashboardAlerts? alerts;
  final List<Trip> trips;
  final bool isLoading;
  final Object? error;
  final VoidCallback onRetry;
  final VoidCallback onOpenTrips;
  final VoidCallback onOpenPacking;
  final VoidCallback onOpenProfile;

  void _showNotifications(BuildContext context) {
    final currentSummary = summary;
    if (currentSummary == null) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) => _NotificationsSheet(
        summary: currentSummary,
        alerts: alerts ?? const DashboardAlerts(),
        onOpenTrips: onOpenTrips,
        onOpenPacking: onOpenPacking,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final contentWidth = MediaQuery.sizeOf(context).width.clamp(0.0, 760.0);
    final columns = contentWidth < 360 ? 1 : 2;
    final firstName = displayName.trim().split(RegExp(r'\s+')).first;

    return SafeArea(
      child: Center(
        child: SizedBox(
          width: contentWidth,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const PackWiseMark(size: 44),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PackWise',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Text(
                            'TRIP DASHBOARD',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              letterSpacing: 1.05,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: summary == null
                          ? null
                          : () => _showNotifications(context),
                      icon: Badge(
                        isLabelVisible:
                            (summary?.itemsToPack ?? 0) > 0 ||
                            (alerts?.totalCount ?? 0) > 0,
                        label: Text(
                          () {
                            final count =
                                (alerts?.totalCount ?? 0) > 0
                                    ? alerts!.totalCount
                                    : (summary?.itemsToPack ?? 0);
                            return count > 99 ? '99+' : '$count';
                          }(),
                        ),
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: onOpenProfile,
                      borderRadius: BorderRadius.circular(22),
                      child: Tooltip(
                        message: 'Open profile',
                        child: CircleAvatar(
                          radius: 21,
                          backgroundColor: colors.primaryContainer,
                          foregroundColor: colors.onPrimaryContainer,
                          child: Text(
                            displayName.trim().isEmpty
                                ? 'T'
                                : displayName.trim()[0].toUpperCase(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 27),
                Text(
                  'Welcome back,',
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  firstName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'A little planning makes room for more adventure.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                _DashboardHero(onOpenTrips: onOpenTrips),
                const SizedBox(height: 25),
                Text(
                  'Your overview',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 13),
                GridView.count(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: columns == 1
                      ? 2.3
                      : contentWidth >= 600
                      ? 1.8
                      : 1.35,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _MetricCard(
                      label: 'Total trips',
                      value: summary?.totalTrips.toString() ?? '—',
                      detail: 'planned getaways',
                      icon: Icons.luggage_outlined,
                      color: const Color(0xFF0F766E),
                    ),
                    _MetricCard(
                      label: 'Packed items',
                      value: summary?.packedItems.toString() ?? '—',
                      detail: 'ready to go',
                      icon: Icons.inventory_2_outlined,
                      color: const Color(0xFF5B8F70),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _ProgressCard(
                  summary: summary,
                  isLoading: isLoading,
                  error: error,
                  onRetry: onRetry,
                ),
                if (trips.any((trip) => trip.startsOn != null)) ...[
                  const SizedBox(height: 16),
                  _TripCountdownCard(
                    trips: trips,
                    onOpenTrips: onOpenTrips,
                  ),
                ],
                const SizedBox(height: 16),
                _PackingNudge(onOpenPacking: onOpenPacking),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({required this.onOpenTrips});

  final VoidCallback onOpenTrips;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF087F73), Color(0xFF155E58)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24155E58),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'READY WHEN YOU ARE',
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              const Icon(
                Icons.travel_explore_rounded,
                color: Colors.white,
                size: 29,
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            'Make every trip\nfeel more effortless.',
            style: textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.13,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Keep your plans and packing progress in one place.',
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.84),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: onOpenTrips,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: colors.primary,
            ),
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('View trips'),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final narrow = MediaQuery.sizeOf(context).width < 360;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(narrow ? 14 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 21),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  key: Key('${label.toLowerCase().replaceAll(' ', '-')}-value'),
                  style: textTheme.headlineMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.summary,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final DashboardSummary? summary;
  final bool isLoading;
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Packing progress',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (summary != null)
                  Text(
                    '${summary!.progressPercent}%',
                    key: const Key('packing-progress-percent'),
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 13),
            if (isLoading)
              const LinearProgressIndicator()
            else if (summary != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: summary!.progress,
                  minHeight: 9,
                  backgroundColor: const Color(0xFFE5EEE8),
                  color: colors.primary,
                ),
              )
            else
              const SizedBox(height: 9),
            const SizedBox(height: 10),
            if (summary != null)
              Text(
                '${summary!.packedItems} of ${summary!.totalItems} items packed',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              )
            else if (error != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Could not load your progress: $error',
                      style: textTheme.bodySmall?.copyWith(color: colors.error),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Retry loading progress',
                    onPressed: onRetry,
                    icon: Icon(Icons.refresh_rounded, color: colors.primary),
                  ),
                ],
              )
            else
              Text(
                'Your packing progress will show here.',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TripCountdownCard extends StatelessWidget {
  const _TripCountdownCard({
    required this.trips,
    required this.onOpenTrips,
  });

  final List<Trip> trips;
  final VoidCallback onOpenTrips;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final datedTrips = trips.where((trip) => trip.startsOn != null).toList()
      ..sort((a, b) => a.startsOn!.compareTo(b.startsOn!));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Trip countdown',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'View trips',
                  onPressed: onOpenTrips,
                  icon: Icon(Icons.arrow_forward_rounded, color: colors.primary),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final trip in datedTrips) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.luggage_outlined,
                      size: 19,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trip.destination,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatTripDate(trip.startsOn!),
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TripCountdownBadge(
                      startsOn: trip.startsOn,
                      keyPrefix: 'dashboard-trip-${trip.id}',
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _formatTripDate(DateTime date) {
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

class _PackingNudge extends StatelessWidget {
  const _PackingNudge({required this.onOpenPacking});

  final VoidCallback onOpenPacking;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F3EC),
        borderRadius: BorderRadius.circular(21),
      ),
      child: Row(
        children: [
          Icon(Icons.checklist_rounded, color: colors.primary, size: 25),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keep packing simple',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  'See everything on your checklist.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Open packing',
            onPressed: onOpenPacking,
            icon: Icon(Icons.arrow_forward_rounded, color: colors.primary),
          ),
        ],
      ),
    );
  }
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet({
    required this.summary,
    required this.alerts,
    required this.onOpenTrips,
    required this.onOpenPacking,
  });

  final DashboardSummary summary;
  final DashboardAlerts alerts;
  final VoidCallback onOpenTrips;
  final VoidCallback onOpenPacking;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final title = summary.totalItems == 0
        ? 'You’re all caught up'
        : summary.itemsToPack == 0
        ? 'Everything is packed'
        : 'Packing reminder';
    final message = summary.totalItems == 0
        ? 'Add items to a trip checklist to see helpful packing updates here.'
        : summary.itemsToPack == 0
        ? 'All ${summary.totalItems} checklist items are packed and ready.'
        : 'You have ${summary.itemsToPack} ${summary.itemsToPack == 1 ? 'item' : 'items'} left to pack.';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Notifications',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 15),
              if (alerts.upcomingTrips.isNotEmpty) ...[
                for (final trip in alerts.upcomingTrips) ...[
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: CircleAvatar(
                        backgroundColor: colors.secondaryContainer,
                        foregroundColor: colors.secondary,
                        child: const Icon(Icons.event_available_rounded),
                      ),
                      title: Text(
                        'Upcoming trip: ${trip.destination}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _upcomingTripLabel(trip.startsOn!, today),
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        onOpenTrips();
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              if (alerts.incompleteChecklists.isNotEmpty) ...[
                for (final alert in alerts.incompleteChecklists) ...[
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: CircleAvatar(
                        backgroundColor: colors.tertiaryContainer,
                        foregroundColor: colors.onTertiaryContainer,
                        child: const Icon(Icons.pending_actions_rounded),
                      ),
                      title: Text(
                        'Incomplete checklist: ${alert.destination}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${alert.remainingCount} ${alert.remainingCount == 1 ? 'item' : 'items'} still unpacked.',
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        onOpenTrips();
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              if (alerts.unpackedEssentials.isNotEmpty) ...[
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: CircleAvatar(
                      backgroundColor: colors.errorContainer,
                      foregroundColor: colors.onErrorContainer,
                      child: const Icon(Icons.star_outline_rounded),
                    ),
                    title: const Text(
                      'Unpacked essential items',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(alerts.unpackedEssentials.join(', ')),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      onOpenPacking();
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.primary,
                    child: const Icon(Icons.checklist_rounded),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(message),
                  ),
                ),
              ),
              if (summary.itemsToPack > 0) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onOpenPacking();
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('View packing'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _upcomingTripLabel(DateTime start, DateTime today) {
    final startDate = DateTime(start.year, start.month, start.day);
    final days = startDate.difference(today).inDays;
    if (days <= 0) return 'Starts today';
    if (days == 1) return 'Starts tomorrow';
    return 'Starts in $days days';
  }
}
