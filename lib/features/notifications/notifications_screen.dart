import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../announcements/announcement_tile.dart';

/// Announcements from followed mosques (push notifications land here too).
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Announcements')),
      body: switch (ref.watch(announcementsProvider)) {
        AsyncData(:final value) when value.isEmpty => const MessageView(
          icon: Icons.notifications_none,
          title: 'You\'re all caught up',
          message: 'News from mosques you follow will appear here.',
        ),
        AsyncData(:final value) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(announcementsProvider);
            await ref.read(announcementsProvider.future);
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: value.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => AnnouncementTile(announcement: value[i]),
          ),
        ),
        AsyncError(:final error) => MessageView.error(
          error,
          onRetry: () => ref.invalidate(announcementsProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }
}
