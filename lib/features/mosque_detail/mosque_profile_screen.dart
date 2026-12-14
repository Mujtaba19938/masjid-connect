import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mosque_art.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../announcements/announcement_tile.dart';
import '../discover/discover_screen.dart';
import '../events/event_screens.dart';
import '../home/home_widgets.dart';
import '../prayer_times/prayer_icons.dart';

class MosqueProfileScreen extends ConsumerWidget {
  const MosqueProfileScreen({required this.mosqueId, super.key});

  final String mosqueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: switch (ref.watch(mosqueProvider(mosqueId))) {
        AsyncData(:final value) => _Profile(mosque: value),
        AsyncError(:final error) => SafeArea(
          child: MessageView.error(
            error,
            onRetry: () => ref.invalidate(mosqueProvider(mosqueId)),
          ),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _Profile extends ConsumerWidget {
  const _Profile({required this.mosque});

  final Mosque mosque;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final following =
        ref.watch(followsProvider).value?.contains(mosque.id) ?? false;
    final followers = ref.watch(followerCountProvider(mosque.id)).value;
    return DefaultTabController(
      length: 5,
      child: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            expandedHeight: 230,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: Text(mosque.name),
            flexibleSpace: FlexibleSpaceBar(
              background: MosqueImage(url: mosque.coverUrl, seed: mosque.seed),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    mosque.name,
                                    style: t.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (mosque.isLive) ...[
                                  const SizedBox(width: 8),
                                  const LiveBadge(),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            InfoChip(
                              icon: Icons.location_on,
                              label: mosque.areaLabel,
                            ),
                            if (followers != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: InfoChip(
                                  icon: Icons.people_outline,
                                  label: '$followers followers',
                                ),
                              ),
                          ],
                        ),
                      ),
                      FollowButton(mosqueId: mosque.id, following: following),
                    ],
                  ),
                  if (mosque.isLive && mosque.liveUrl != null) ...[
                    const SizedBox(height: 12),
                    PillButton(
                      label: 'Watch live',
                      icon: Icons.live_tv,
                      onPressed: () => launchUrl(Uri.parse(mosque.liveUrl!)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SliverPersistentHeader(pinned: true, delegate: _TabsHeader()),
        ],
        body: TabBarView(
          children: [
            _TimesTab(mosque: mosque),
            _EventsTab(mosqueId: mosque.id),
            _PostsTab(mosqueId: mosque.id),
            _CampaignsTab(mosqueId: mosque.id),
            _AboutTab(mosque: mosque),
          ],
        ),
      ),
    );
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 52;
  @override
  double get maxExtent => 52;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return Container(
      color: AppColors.background,
      child: const TabBar(
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.primary,
        dividerColor: Colors.transparent,
        labelStyle: TextStyle(fontWeight: FontWeight.w600),
        tabs: [
          Tab(text: 'Times'),
          Tab(text: 'Events'),
          Tab(text: 'Posts'),
          Tab(text: 'Campaigns'),
          Tab(text: 'About'),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TabsHeader oldDelegate) => false;
}

class _TimesTab extends ConsumerWidget {
  const _TimesTab({required this.mosque});

  final Mosque mosque;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return switch (ref.watch(dayPrayersProvider(mosque.id))) {
      AsyncData(:final value) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          RoundedCard(
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Prayer')),
                    SizedBox(
                      width: 80,
                      child: Text('Adhan', style: t.bodySmall),
                    ),
                    SizedBox(
                      width: 80,
                      child: Text('Jama\'ah', style: t.bodySmall),
                    ),
                  ],
                ),
                const Divider(height: 20),
                for (final s in value.slots)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        PrayerIcon(prayer: s.prayer, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.prayer.label,
                            style: t.titleSmall?.copyWith(
                              fontWeight: s == value.next
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: s == value.next ? AppColors.primary : null,
                            ),
                          ),
                        ),
                        SizedBox(width: 80, child: Text(shortTime(s.adhan))),
                        SizedBox(
                          width: 80,
                          child: Text(
                            s.jamaah == null ? '—' : shortTime(s.jamaah!),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 20),
                Row(
                  children: [
                    Text(
                      'Sunrise ${shortTime(value.sunrise)}',
                      style: t.bodySmall,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.push('/prayer/${mosque.id}'),
                      child: const Text('Open prayer view'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      AsyncError(:final error) => MessageView.error(error),
      _ => const LoadingView(),
    };
  }
}

class _EventsTab extends ConsumerWidget {
  const _EventsTab({required this.mosqueId});

  final String mosqueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(mosqueEventsProvider(mosqueId))) {
      AsyncData(:final value) when value.isEmpty => const MessageView(
        icon: Icons.event_busy_outlined,
        title: 'No upcoming events',
      ),
      AsyncData(:final value) => ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: value.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => EventListCard(event: value[i]),
      ),
      AsyncError(:final error) => MessageView.error(error),
      _ => const LoadingView(),
    };
  }
}

class _PostsTab extends ConsumerWidget {
  const _PostsTab({required this.mosqueId});

  final String mosqueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(mosquePostsProvider(mosqueId)).value ?? const [];
    final announcements =
        ref.watch(mosqueAnnouncementsProvider(mosqueId)).value ?? const [];
    if (posts.isEmpty && announcements.isEmpty) {
      return const MessageView(
        icon: Icons.campaign_outlined,
        title: 'No posts yet',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final a in announcements) ...[
          AnnouncementTile(announcement: a),
          const SizedBox(height: 12),
        ],
        for (final p in posts) ...[
          PostCard(post: p),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _CampaignsTab extends ConsumerWidget {
  const _CampaignsTab({required this.mosqueId});

  final String mosqueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(mosqueCampaignsProvider(mosqueId))) {
      AsyncData(:final value) when value.isEmpty => const MessageView(
        icon: Icons.volunteer_activism_outlined,
        title: 'No active campaigns',
      ),
      AsyncData(:final value) => ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: value.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => CampaignCard(campaign: value[i]),
      ),
      AsyncError(:final error) => MessageView.error(error),
      _ => const LoadingView(),
    };
  }
}

class _AboutTab extends StatelessWidget {
  const _AboutTab({required this.mosque});

  final Mosque mosque;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final maps = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${mosque.lat},${mosque.lng}',
    );
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        RoundedCard(
          child: Text(
            mosque.about ?? 'No description yet.',
            style: t.bodyMedium?.copyWith(height: 1.55),
          ),
        ),
        const SizedBox(height: 12),
        RoundedCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.place_outlined,
                  color: AppColors.primary,
                ),
                title: Text(mosque.address ?? mosque.areaLabel),
                subtitle: const Text('Get directions'),
                onTap: () =>
                    launchUrl(maps, mode: LaunchMode.externalApplication),
              ),
              if (mosque.phone != null)
                ListTile(
                  leading: const Icon(
                    Icons.call_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(mosque.phone!),
                  onTap: () => launchUrl(Uri.parse('tel:${mosque.phone}')),
                ),
              if (mosque.email != null)
                ListTile(
                  leading: const Icon(
                    Icons.mail_outline,
                    color: AppColors.primary,
                  ),
                  title: Text(mosque.email!),
                  onTap: () => launchUrl(Uri.parse('mailto:${mosque.email}')),
                ),
              if (mosque.website != null)
                ListTile(
                  leading: const Icon(Icons.language, color: AppColors.primary),
                  title: Text(mosque.website!),
                  onTap: () => launchUrl(Uri.parse(mosque.website!)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
