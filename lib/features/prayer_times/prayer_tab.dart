import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import 'prayer_detail_screen.dart';

/// Prayer tab: prayer times of the user's primary mosque.
class PrayerTab extends ConsumerWidget {
  const PrayerTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(primaryMosqueProvider)) {
      AsyncData(value: final m?) => PrayerDetailScreen(mosqueId: m.id),
      AsyncData() => Scaffold(
        body: MessageView(
          icon: Icons.mosque_outlined,
          title: 'Follow a masjid',
          message: 'Prayer and Jama\'ah times appear once you follow a masjid.',
          actionLabel: 'Find mosques',
          onAction: () => context.go('/mosques'),
        ),
      ),
      AsyncError(:final error) => Scaffold(
        body: MessageView.error(
          error,
          onRetry: () => ref.invalidate(primaryMosqueProvider),
        ),
      ),
      _ => const Scaffold(body: LoadingView()),
    };
  }
}
