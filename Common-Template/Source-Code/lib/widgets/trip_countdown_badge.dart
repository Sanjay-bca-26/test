import 'package:material_ui/material_ui.dart';

import '../utils/trip_countdown.dart';

class TripCountdownBadge extends StatefulWidget {
  const TripCountdownBadge({
    super.key,
    required this.startsOn,
    this.keyPrefix,
  });

  final DateTime? startsOn;
  final String? keyPrefix;

  @override
  State<TripCountdownBadge> createState() => _TripCountdownBadgeState();
}

class _TripCountdownBadgeState extends State<TripCountdownBadge>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    TripCountdown.attach();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      TripCountdown.refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TripCountdown.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ValueListenableBuilder<DateTime>(
      valueListenable: TripCountdown.ticker,
      builder: (context, now, _) {
        final days = TripCountdown.daysRemaining(widget.startsOn, now: now);
        final label = TripCountdown.label(widget.startsOn, now: now);
        final started = days != null && days <= 0;
        final background = started
            ? colors.tertiaryContainer
            : colors.primaryContainer;
        final foreground = started
            ? colors.onTertiaryContainer
            : colors.onPrimaryContainer;

        return Container(
          key: widget.keyPrefix == null
              ? null
              : Key('${widget.keyPrefix}-countdown'),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                started
                    ? Icons.flag_rounded
                    : Icons.event_available_rounded,
                size: 15,
                color: foreground,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
