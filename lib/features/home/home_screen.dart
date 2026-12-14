import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../updates/update_widgets.dart';
import 'home_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(mosqueSearchProvider)
      ..invalidate(followsProvider)
      ..invalidate(homeFeaturedProvider)
      ..invalidate(homePostsProvider)
      ..invalidate(upcomingEventsProvider)
      ..invalidate(campaignsProvider);
    await ref.read(homeMosquesProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mosques = ref.watch(homeMosquesProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: switch (mosques) {
          AsyncError(:final error) => MessageView.error(
            error,
            onRetry: () => _refresh(ref),
          ),
          AsyncData(:final value) => RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => _refresh(ref),
            child: _HomeContent(mosques: value),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({required this.mosques});

  final List<Mosque> mosques;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = ref.watch(primaryMosqueProvider).value;
    final featured = ref.watch(homeFeaturedProvider).value ?? const [];
    final posts = ref.watch(homePostsProvider).value ?? const [];
    final events = ref.watch(upcomingEventsProvider).value ?? const [];
    final campaigns = ref.watch(campaignsProvider).value ?? const [];
    final ramadan = ref.watch(isRamadanProvider);

    const pad = EdgeInsets.symmetric(horizontal: 20);
    Widget gap([double h = 16]) => SizedBox(height: h);

    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 110),
      children: [
        Padding(
          padding: pad,
          child: _Header(primary: primary),
        ),
        gap(20),
        const UpdateBanner(),
        MosqueStoryRow(mosques: mosques),
        gap(20),
        if (featured.isNotEmpty) ...[
          Padding(
            padding: pad,
            child: FeaturedCard(item: featured.first),
          ),
          gap(),
        ],
        if (primary != null) ...[
          Padding(
            padding: pad,
            child: NextPrayerCard(mosque: primary),
          ),
          gap(),
        ],
        if (posts.isNotEmpty) ...[
          Padding(
            padding: pad,
            child: PostCard(post: posts.first),
          ),
          gap(),
        ],
        if (ramadan) ...[
          const Padding(padding: pad, child: FastingTrackerCard()),
          gap(),
        ],
        if (events.isNotEmpty) ...[
          Padding(
            padding: pad,
            child: SectionHeader(
              title: 'Upcoming gatherings',
              action: 'See all',
              onAction: () => context.go('/events'),
            ),
          ),
          SizedBox(
            height: 212,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              scrollDirection: Axis.horizontal,
              itemCount: events.length.clamp(0, 6),
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, i) => EventMiniCard(event: events[i]),
            ),
          ),
          gap(4),
        ],
        for (final post in posts.skip(1).take(2)) ...[
          Padding(
            padding: pad,
            child: PostCard(post: post),
          ),
          gap(),
        ],
        if (campaigns.isNotEmpty) ...[
          Padding(
            padding: pad,
            child: SectionHeader(
              title: 'Support your masjid',
              action: 'All campaigns',
              onAction: () => context.push('/campaigns'),
            ),
          ),
          Padding(
            padding: pad,
            child: CampaignCard(campaign: campaigns.first),
          ),
        ],
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.primary});

  final Mosque? primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    final t = Theme.of(context).textTheme;
    final name = profile?.fullName;
    final location = profile?.city ?? primary?.areaLabel ?? '';
    return Row(
      children: [
        GestureDetector(
          onTap: () => context.go('/profile'),
          child: PersonAvatar(name: name ?? 'Guest', size: 50),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Assalamualaikum!',
                style: t.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 2),
              InfoChip(icon: Icons.location_on, label: location),
            ],
          ),
        ),
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          badge: true,
          onTap: () => context.push('/notifications'),
        ),
      ],
    );
  }
}
