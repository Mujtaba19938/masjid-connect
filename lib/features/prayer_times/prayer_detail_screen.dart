import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mosque_art.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../services/prayer_times.dart';
import 'prayer_icons.dart';

/// Prayers with a reminder bell on. Default: Fajr only (as in the design).
class PrayerRemindersNotifier extends AsyncNotifier<Set<PrayerName>> {
  @override
  Future<Set<PrayerName>> build() async {
    ref.watch(currentUserProvider);
    return await ref.watch(repositoryProvider).prayerReminders() ??
        {PrayerName.fajr};
  }

  Future<void> toggle(PrayerName p) async {
    final current = state.value ?? {};
    final on = !current.contains(p);
    state = AsyncData(on ? {...current, p} : ({...current}..remove(p)));
    final repo = ref.read(repositoryProvider);
    if (repo.signedIn) {
      try {
        await repo.setPrayerReminder(p, on: on);
      } on Object {
        state = AsyncData(current);
        rethrow;
      }
    }
  }
}

final prayerRemindersProvider =
    AsyncNotifierProvider<PrayerRemindersNotifier, Set<PrayerName>>(
      PrayerRemindersNotifier.new,
    );

class PrayerDetailScreen extends ConsumerWidget {
  const PrayerDetailScreen({required this.mosqueId, super.key});

  final String mosqueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mosque = ref.watch(mosqueProvider(mosqueId));
    final day = ref.watch(dayPrayersProvider(mosqueId));
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: switch ((mosque, day)) {
        (AsyncData(value: final m), AsyncData(value: final d)) => _Body(
          mosque: m,
          day: d,
        ),
        (AsyncError(:final error), _) ||
        (_, AsyncError(:final error)) => SafeArea(
          child: MessageView.error(
            error,
            onRetry: () => ref.invalidate(dayPrayersProvider(mosqueId)),
          ),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.mosque, required this.day});

  final Mosque mosque;
  final DayPrayers day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ramadan = ref.watch(isRamadanProvider);
    final headerHeight = 380.0;
    final current = day.current;
    final title = '${(current ?? day.next).prayer.label} Time';
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: headerHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: MosqueImage(url: mosque.coverUrl, seed: mosque.seed),
                ),
                Container(color: Colors.black.withValues(alpha: 0.12)),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleIconButton(
                              icon: Icons.arrow_back,
                              tooltip: 'Back',
                              background: Colors.white.withValues(alpha: 0.25),
                              foreground: Colors.white,
                              size: 50,
                              onTap: () => context.canPop()
                                  ? context.pop()
                                  : context.go('/home'),
                            ),
                            Expanded(
                              child: Text(
                                title,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 50),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: _Gauge(
                            day: day,
                            mosque: mosque,
                            ramadan: ramadan,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Transform.translate(
            offset: const Offset(0, -34),
            child: _TimelineSheet(day: day),
          ),
        ),
      ],
    );
  }
}

class _Gauge extends StatelessWidget {
  const _Gauge({
    required this.day,
    required this.mosque,
    required this.ramadan,
  });

  final DayPrayers day;
  final Mosque mosque;
  final bool ramadan;

  @override
  Widget build(BuildContext context) {
    final start = day.slot(PrayerName.fajr).adhan;
    final end = day.slot(PrayerName.maghrib).adhan;
    final total = end.difference(start).inSeconds;
    final progress = total <= 0
        ? 0.0
        : (day.now.difference(start).inSeconds / total).clamp(0.0, 1.0);
    final t = Theme.of(context).textTheme;
    const white = Colors.white;
    return LayoutBuilder(
      builder: (context, c) {
        final size = math.min(c.maxWidth, c.maxHeight * 1.6);
        return Column(
          children: [
            SizedBox(
              width: size,
              height: size * 0.52,
              child: CustomPaint(
                painter: _GaugePainter(progress: progress),
                child: Padding(
                  padding: EdgeInsets.only(top: size * 0.2),
                  child: Column(
                    children: [
                      Text(
                        mosque.areaLabel.isEmpty
                            ? mosque.name
                            : mosque.areaLabel,
                        style: t.bodySmall?.copyWith(color: white),
                      ),
                      Text.rich(
                        TextSpan(
                          text: clockTime(day.now).substring(0, 5),
                          style: t.displaySmall?.copyWith(
                            color: white,
                            fontWeight: FontWeight.w700,
                          ),
                          children: [
                            TextSpan(
                              text: clockTime(day.now).substring(6),
                              style: t.titleSmall?.copyWith(color: white),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${day.next.prayer.label} in ${countdown(day.untilNext)}',
                        style: t.bodySmall?.copyWith(
                          color: white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 44),
              child: Row(
                children: [
                  const PrayerIcon(prayer: PrayerName.fajr, size: 40),
                  const SizedBox(width: 8),
                  _EdgeLabel(label: 'Fajr', time: clockTime(start)),
                  const Spacer(),
                  _EdgeLabel(
                    label: ramadan ? 'Iftar' : 'Maghrib',
                    time: clockTime(end),
                  ),
                  const SizedBox(width: 8),
                  const PrayerIcon(prayer: PrayerName.maghrib, size: 40),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EdgeLabel extends StatelessWidget {
  const _EdgeLabel({required this.label, required this.time});

  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.bodySmall?.copyWith(color: Colors.white)),
        Text(
          time,
          style: t.bodySmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Semicircular tick gauge with a progress marker.
class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.98);
    final outer = size.width * 0.46;
    const ticks = 72;
    final active = (progress * ticks).round();
    for (var i = 0; i <= ticks; i++) {
      final a = math.pi + math.pi * i / ticks;
      final dir = Offset(math.cos(a), math.sin(a));
      final major = i % 6 == 0;
      final len = major ? outer * 0.16 : outer * 0.11;
      canvas.drawLine(
        c + dir * outer,
        c + dir * (outer - len),
        Paint()
          ..color = Colors.white.withValues(alpha: i <= active ? 1 : 0.5)
          ..strokeWidth = major ? 2 : 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
    // Inner dotted arc.
    final inner = outer * 0.78;
    for (var i = 0; i <= 60; i++) {
      final a = math.pi + math.pi * i / 60;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * inner,
        1,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }
    // Marker.
    final a = math.pi + math.pi * progress;
    final dir = Offset(math.cos(a), math.sin(a));
    canvas.drawLine(
      c + dir * (outer - outer * 0.2),
      c + dir * (outer + outer * 0.06),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      c + dir * (outer + outer * 0.08),
      5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.progress != progress;
}

class _TimelineSheet extends ConsumerWidget {
  const _TimelineSheet({required this.day});

  final DayPrayers day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders =
        ref.watch(prayerRemindersProvider).value ?? const <PrayerName>{};
    final current = day.current?.prayer;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 4),
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
            child: Stack(
              children: [
                Positioned(
                  left: 7,
                  top: 30,
                  bottom: 30,
                  child: CustomPaint(
                    size: const Size(1, double.infinity),
                    painter: _DashedLine(),
                  ),
                ),
                Column(
                  children: [
                    for (final s in day.slots)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _PrayerRow(
                          slot: s,
                          active: s.prayer == current,
                          reminder: reminders.contains(s.prayer),
                          onToggle: () => ref
                              .read(prayerRemindersProvider.notifier)
                              .toggle(s.prayer),
                        ),
                      ),
                    Text(
                      'Times shown as adhan – Jama\'ah',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLine extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.textFaint
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawLine(Offset(0, y), Offset(0, y + 3), p);
    }
  }

  @override
  bool shouldRepaint(_DashedLine oldDelegate) => false;
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.slot,
    required this.active,
    required this.reminder,
    required this.onToggle,
  });

  final PrayerSlot slot;
  final bool active;
  final bool reminder;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final times =
        '${clockTime(slot.adhan)}'
        '${slot.jamaah == null ? '' : ' - ${clockTime(slot.jamaah!)}'}';
    return Row(
      children: [
        Container(
          width: 15,
          height: 15,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.primary : AppColors.primaryDark,
            border: Border.all(
              color: active ? AppColors.primarySoft : const Color(0xFFDDE7E1),
              width: 3.5,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: active ? AppColors.primarySoft : AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: active
                  ? Border.all(color: AppColors.primary.withValues(alpha: 0.4))
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: AppShadowsLite.tile,
                  ),
                  child: Center(child: PrayerIcon(prayer: slot.prayer)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slot.prayer.label,
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(times, style: t.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: reminder
                      ? 'Turn off ${slot.prayer.label} reminder'
                      : 'Turn on ${slot.prayer.label} reminder',
                  onPressed: onToggle,
                  icon: Icon(
                    reminder
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

abstract final class AppShadowsLite {
  static const tile = [
    BoxShadow(color: Color(0x0F000000), blurRadius: 6, offset: Offset(0, 2)),
  ];
}
