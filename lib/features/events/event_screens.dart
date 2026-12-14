import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mosque_art.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

const _categories = [
  ('all', 'All'),
  ('class', 'Classes'),
  ('youth', 'Youth'),
  ('family', 'Family'),
  ('sisters', 'Sisters'),
  ('volunteer', 'Volunteer'),
];

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  String _category = 'all';

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(upcomingEventsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Gatherings & Events')),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final (key, label) = _categories[i];
                return PillButton(
                  label: label,
                  dense: true,
                  style: key == _category ? PillStyle.filled : PillStyle.soft,
                  onPressed: () => setState(() => _category = key),
                );
              },
            ),
          ),
          Expanded(
            child: switch (events) {
              AsyncData(:final value) => _List(
                events: _category == 'all'
                    ? value
                    : value
                          .where(
                            (e) =>
                                e.category == _category ||
                                (_category == 'volunteer' && e.needsVolunteers),
                          )
                          .toList(),
                onRefresh: () async {
                  ref.invalidate(upcomingEventsProvider);
                  await ref.read(upcomingEventsProvider.future);
                },
              ),
              AsyncError(:final error) => MessageView.error(
                error,
                onRetry: () => ref.invalidate(upcomingEventsProvider),
              ),
              _ => const LoadingView(),
            },
          ),
        ],
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.events, required this.onRefresh});

  final List<MosqueEvent> events;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const MessageView(
        icon: Icons.event_busy_outlined,
        title: 'No upcoming events',
        message: 'Follow more mosques to see their gatherings here.',
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        itemCount: events.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, i) => EventListCard(event: events[i]),
      ),
    );
  }
}

class EventListCard extends StatelessWidget {
  const EventListCard({required this.event, super.key});

  final MosqueEvent event;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return RoundedCard(
      padding: const EdgeInsets.all(10),
      onTap: () => context.push('/event/${event.id}'),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 86,
              height: 86,
              child: MosqueImage(
                url: event.imageUrl,
                seed: event.mosque?.seed ?? 2,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Tag(label: event.category),
                    if (event.needsVolunteers) ...[
                      const SizedBox(width: 6),
                      const _Tag(label: 'Volunteers needed', warm: true),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                InfoChip(
                  icon: Icons.schedule,
                  label: dateTimeLabel(event.startAt),
                ),
                const SizedBox(height: 2),
                InfoChip(
                  icon: Icons.mosque_outlined,
                  label: event.mosque?.name ?? '',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.warm = false});

  final String label;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: warm ? const Color(0xFFFFF4D6) : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label[0].toUpperCase() + label.substring(1),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: warm ? const Color(0xFF9A6A00) : AppColors.primary,
        ),
      ),
    );
  }
}

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({required this.eventId, super.key});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: switch (ref.watch(eventProvider(eventId))) {
        AsyncData(:final value) => _EventDetail(event: value),
        AsyncError(:final error) => SafeArea(
          child: MessageView.error(
            error,
            onRetry: () => ref.invalidate(eventProvider(eventId)),
          ),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _EventDetail extends ConsumerWidget {
  const _EventDetail({required this.event});

  final MosqueEvent event;

  Future<void> _rsvp(
    BuildContext context,
    WidgetRef ref,
    RsvpStatus? current,
    RsvpStatus status,
  ) async {
    final repo = ref.read(repositoryProvider);
    if (!repo.signedIn) {
      context.push('/login');
      return;
    }
    try {
      await repo.setRsvp(event.id, current == status ? null : status);
      ref
        ..invalidate(myRsvpProvider(event.id))
        ..invalidate(rsvpCountsProvider(event.id));
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final counts = ref.watch(rsvpCountsProvider(event.id)).value;
    final mine = ref.watch(myRsvpProvider(event.id)).value;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 260,
          pinned: true,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          flexibleSpace: FlexibleSpaceBar(
            background: MosqueImage(
              url: event.imageUrl,
              seed: event.mosque?.seed ?? 2,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                RoundedCard(
                  child: Column(
                    children: [
                      _DetailRow(
                        icon: Icons.calendar_today_outlined,
                        title: dateTimeLabel(event.startAt),
                        subtitle:
                            event.recurrenceLabel ??
                            (event.endAt == null
                                ? null
                                : 'Until ${shortTime(event.endAt!)}'),
                      ),
                      const Divider(height: 24),
                      _DetailRow(
                        icon: Icons.mosque_outlined,
                        title: event.mosque?.name ?? '',
                        subtitle: event.location,
                        onTap: () => context.push('/mosque/${event.mosqueId}'),
                      ),
                      if (counts != null) ...[
                        const Divider(height: 24),
                        _DetailRow(
                          icon: Icons.groups_outlined,
                          title:
                              '${counts.going} going · ${counts.interested} interested',
                          subtitle: event.capacity == null
                              ? null
                              : '${event.capacity} places',
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('About', style: t.titleMedium),
                const SizedBox(height: 6),
                Text(
                  event.description ?? 'Details coming soon.',
                  style: t.bodyMedium?.copyWith(
                    height: 1.55,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        label: mine == RsvpStatus.going
                            ? 'Going ✓'
                            : 'I\'m going',
                        expand: true,
                        style: mine == RsvpStatus.going
                            ? PillStyle.filled
                            : PillStyle.outline,
                        onPressed: () =>
                            _rsvp(context, ref, mine, RsvpStatus.going),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PillButton(
                        label: 'Interested',
                        expand: true,
                        style: mine == RsvpStatus.interested
                            ? PillStyle.filled
                            : PillStyle.soft,
                        onPressed: () =>
                            _rsvp(context, ref, mine, RsvpStatus.interested),
                      ),
                    ),
                  ],
                ),
                if (event.needsVolunteers) ...[
                  const SizedBox(height: 14),
                  RoundedCard(
                    color: const Color(0xFFFFF8E5),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.volunteer_activism,
                          color: Color(0xFFB07D00),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            mine == RsvpStatus.volunteer
                                ? 'JazakAllahu khayran — you\'re volunteering.'
                                : 'This event needs volunteers. Can you help?',
                            style: t.bodyMedium,
                          ),
                        ),
                        PillButton(
                          label: mine == RsvpStatus.volunteer
                              ? 'Cancel'
                              : 'Volunteer',
                          dense: true,
                          onPressed: () =>
                              _rsvp(context, ref, mine, RsvpStatus.volunteer),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (subtitle != null) Text(subtitle!, style: t.bodySmall),
              ],
            ),
          ),
          if (onTap != null)
            const Icon(Icons.chevron_right, color: AppColors.textFaint),
        ],
      ),
    );
  }
}
