import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mosque_art.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../prayer_times/prayer_icons.dart';

/// Horizontal row of followed mosques, like stories.
class MosqueStoryRow extends StatelessWidget {
  const MosqueStoryRow({required this.mosques, super.key});

  final List<Mosque> mosques;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 66,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: mosques.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          if (i == mosques.length) {
            return Semantics(
              button: true,
              label: 'Find mosques',
              child: GestureDetector(
                onTap: () => context.go('/mosques'),
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: const Icon(Icons.add, color: AppColors.primary),
                ),
              ),
            );
          }
          final m = mosques[i];
          return Semantics(
            button: true,
            label: m.isLive ? '${m.name}, live now' : m.name,
            child: GestureDetector(
              onTap: () => context.push('/mosque/${m.id}'),
              child: MosqueAvatar(
                url: m.logoUrl ?? m.coverUrl,
                seed: m.seed,
                live: m.isLive,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "Ramadan Moments"-style featured card.
class FeaturedCard extends StatelessWidget {
  const FeaturedCard({required this.item, super.key});

  final FeaturedItem item;

  void _open(BuildContext context) {
    switch (item.targetType) {
      case 'event' when item.targetId != null:
        context.push('/event/${item.targetId}');
      case 'campaign' when item.targetId != null:
        context.push('/campaign/${item.targetId}');
      default:
        context.push('/mosque/${item.mosqueId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return RoundedCard(
      padding: EdgeInsets.zero,
      onTap: () => _open(context),
      child: SizedBox(
        height: 132,
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 120,
              child: ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                  colors: [Colors.transparent, Colors.white],
                  stops: [0, 0.3],
                ).createShader(r),
                blendMode: BlendMode.dstIn,
                child: MosqueImage(
                  url: item.imageUrl,
                  seed: item.mosque?.seed ?? 3,
                  sky: item.imageUrl != null,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 110, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item.title}${item.season == 'ramadan' ? ' 🌙' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium?.copyWith(fontSize: 16.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.body ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(
                      color: AppColors.text,
                      height: 1.45,
                    ),
                  ),
                  const Spacer(),
                  PillButton(
                    label: item.ctaLabel ?? 'Learn more',
                    icon: Icons.play_circle_outline,
                    dense: true,
                    onPressed: () => _open(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact next-prayer card linking to the prayer detail screen.
class NextPrayerCard extends ConsumerWidget {
  const NextPrayerCard({required this.mosque, super.key});

  final Mosque mosque;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(dayPrayersProvider(mosque.id));
    final t = Theme.of(context).textTheme;
    return RoundedCard(
      onTap: () => context.push('/prayer/${mosque.id}'),
      color: AppColors.primary,
      child: switch (day) {
        AsyncData(:final value) => Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: PrayerIcon(prayer: value.next.prayer, size: 32),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Next: ${value.next.prayer.label} '
                    'in ${countdown(value.untilNext)}',
                    style: t.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Adhan ${shortTime(value.next.adhan)}'
                    '${value.next.jamaah == null ? '' : '  ·  Jama\'ah ${shortTime(value.next.jamaah!)}'}',
                    style: t.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    mosque.name,
                    style: t.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
        AsyncError() => const Text(
          'Prayer times unavailable',
          style: TextStyle(color: Colors.white),
        ),
        _ => const SizedBox(
          height: 50,
          child: Center(child: CircularProgressIndicator(color: Colors.white)),
        ),
      },
    );
  }
}

/// Mosque post with image carousel, as in the design reference.
class PostCard extends StatefulWidget {
  const PostCard({required this.post, super.key});

  final Post post;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final t = Theme.of(context).textTheme;
    final images = post.mediaUrls.isEmpty
        ? <String?>[null, null, null]
        : post.mediaUrls;
    final seed = post.mosque?.seed ?? post.id.hashCode;
    return RoundedCard(
      padding: const EdgeInsets.all(8),
      onTap: () => context.push('/mosque/${post.mosqueId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 170,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _controller,
                    itemCount: images.length,
                    onPageChanged: (p) => setState(() => _page = p),
                    itemBuilder: (_, i) =>
                        MosqueImage(url: images[i], seed: seed + i),
                  ),
                  if (images.length > 1)
                    Positioned(
                      right: 12,
                      bottom: 10,
                      child: Row(
                        children: [
                          for (var i = 0; i < images.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(left: 4),
                              width: i == _page ? 14 : 8,
                              height: 4,
                              decoration: BoxDecoration(
                                color: i == _page
                                    ? AppColors.text
                                    : Colors.white.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
            child: Row(
              children: [
                PersonAvatar(name: post.authorName ?? post.mosque?.name ?? ''),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  post.authorName ??
                                  post.mosque?.name ??
                                  'Masjid',
                            ),
                            TextSpan(
                              text: post.type == 'photo'
                                  ? ' added '
                                  : ' posted ',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            TextSpan(text: post.caption ?? 'a photo'),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      InfoChip(
                        icon: Icons.location_on,
                        label:
                            '${post.locationLabel ?? post.mosque?.areaLabel ?? ''}'
                            '  ·  ${timeAgo(post.createdAt)}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Do you fast today?" Ramadan tracker with a day ruler.
class FastingTrackerCard extends ConsumerWidget {
  const FastingTrackerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hijri = ref.watch(hijriTodayProvider);
    final fasted = ref.watch(fastedDaysProvider).value ?? const <int>{};
    final signedIn = ref.watch(currentUserProvider) != null;
    final today = hijri.hDay.clamp(1, 30);
    final t = Theme.of(context).textTheme;
    final didToday = fasted.contains(today);

    Future<void> toggle() async {
      if (!signedIn) {
        context.push('/login');
        return;
      }
      await ref
          .read(repositoryProvider)
          .setFasted(hijri.hYear, today, fasted: !didToday);
      ref.invalidate(fastedDaysProvider);
    }

    return RoundedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Do You Fast Today?',
                      style: t.titleMedium?.copyWith(fontSize: 16.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Build a fasting habit this Ramadan',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              PillButton(
                label: didToday ? 'Fasted ✓' : 'I\'m fasting',
                style: didToday ? PillStyle.filled : PillStyle.soft,
                dense: true,
                onPressed: toggle,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                today.toString().padLeft(2, '0'),
                style: t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                '30',
                style: t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 26,
            width: double.infinity,
            child: CustomPaint(
              painter: _RulerPainter(today: today, fasted: fasted),
            ),
          ),
        ],
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({required this.today, required this.fasted});

  final int today;
  final Set<int> fasted;

  @override
  void paint(Canvas canvas, Size size) {
    const ticksPerDay = 4;
    const total = 30 * ticksPerDay;
    final gap = size.width / total;
    for (var i = 0; i <= total; i++) {
      final day = i ~/ ticksPerDay + 1;
      final major = i % ticksPerDay == 0;
      final past = day <= today;
      final color = fasted.contains(day)
          ? AppColors.primary
          : past
          ? AppColors.text
          : AppColors.textFaint.withValues(alpha: 0.6);
      final h = major ? size.height : size.height * 0.55;
      canvas.drawLine(
        Offset(i * gap, size.height),
        Offset(i * gap, size.height - h),
        Paint()
          ..color = color
          ..strokeWidth = major ? 1.4 : 1,
      );
    }
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = AppColors.textFaint
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.today != today || old.fasted != fasted;
}

class EventMiniCard extends StatelessWidget {
  const EventMiniCard({required this.event, super.key, this.width = 230});

  final MosqueEvent event;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: width,
      child: RoundedCard(
        padding: const EdgeInsets.all(8),
        onTap: () => context.push('/event/${event.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 96,
                child: Stack(
                  children: [
                    MosqueImage(
                      url: event.imageUrl,
                      seed: event.mosque?.seed ?? event.id.hashCode,
                    ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _DateBadge(date: event.startAt),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  InfoChip(
                    icon: Icons.schedule,
                    label: shortTime(event.startAt),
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
      ),
    );
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            '${date.day}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              height: 1.1,
            ),
          ),
          Text(
            months[date.month - 1],
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class CampaignCard extends StatelessWidget {
  const CampaignCard({required this.campaign, super.key});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = campaign;
    return RoundedCard(
      onTap: () => context.push('/campaign/${c.id}'),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 74,
              height: 74,
              child: MosqueImage(url: c.imageUrl, seed: c.mosque?.seed ?? 1),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  c.mosque?.name ?? '',
                  style: t.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                CampaignProgress(campaign: c),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CampaignProgress extends StatelessWidget {
  const CampaignProgress({required this.campaign, super.key});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: campaign.progress,
            minHeight: 7,
            backgroundColor: AppColors.primarySoft,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              money(campaign.raised, campaign.currency),
              style: t.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              ' of ${money(campaign.goal, campaign.currency)}',
              style: t.bodySmall,
            ),
            const Spacer(),
            Text(
              '${(campaign.progress * 100).round()}%',
              style: t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ],
    );
  }
}
