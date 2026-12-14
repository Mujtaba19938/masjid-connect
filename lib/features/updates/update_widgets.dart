import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import 'update_controller.dart';

bool get _selfInstall =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

String _size(int? bytes) =>
    bytes == null ? '' : ' · ${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

/// In-app notification shown on Home when a newer version exists.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateControllerProvider).value;
    if (s == null || !s.showBanner) return const SizedBox.shrink();
    final release = s.available!;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: RoundedCard(
        color: AppColors.primarySoft,
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        onTap: () => showUpdateSheet(context),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.system_update_alt,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Update available · v${release.version}',
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text('Tap to see what\'s new', style: t.bodySmall),
                ],
              ),
            ),
            PillButton(
              label: 'Update',
              dense: true,
              onPressed: () => showUpdateSheet(context),
            ),
            IconButton(
              tooltip: 'Dismiss',
              icon: const Icon(Icons.close, size: 18),
              color: AppColors.textMuted,
              onPressed: () =>
                  ref.read(updateControllerProvider.notifier).dismissBanner(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Settings card: current version, "Check for updates" and install progress.
class AppUpdateCard extends ConsumerWidget {
  const AppUpdateCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final async = ref.watch(updateControllerProvider);
    final s = async.value;
    final controller = ref.read(updateControllerProvider.notifier);

    final String status;
    if (s == null) {
      status = 'Loading…';
    } else if (!s.configured) {
      status = 'Updates are not set up for this build.';
    } else if (s.phase == UpdatePhase.checking) {
      status = 'Checking for updates…';
    } else if (s.phase == UpdatePhase.downloading) {
      status = 'Downloading update… ${((s.progress ?? 0) * 100).round()}%';
    } else if (s.phase == UpdatePhase.installing) {
      status = 'Opening installer…';
    } else if (s.available != null) {
      status = 'Version ${s.available!.version} is available.';
    } else if (s.lastChecked != null) {
      status = 'You have the latest version.';
    } else {
      status = 'Tap below to check for a newer version.';
    }

    return RoundedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.system_update_alt,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('App updates', style: t.titleSmall),
                    Text(
                      s == null ? '' : 'Installed version ${s.current}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              if (s?.available != null && !(s!.busy)) const _NewBadge(),
            ],
          ),
          const SizedBox(height: 12),
          Text(status, style: t.bodyMedium),
          if (s?.phase == UpdatePhase.downloading) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: s!.progress,
                minHeight: 6,
                color: AppColors.primary,
                backgroundColor: AppColors.primarySoft,
              ),
            ),
          ],
          if (s?.error != null) ...[
            const SizedBox(height: 8),
            Text(s!.error!, style: const TextStyle(color: AppColors.live)),
          ],
          const SizedBox(height: 14),
          if (s?.available != null)
            PillButton(
              label: _selfInstall
                  ? 'Update to v${s!.available!.version}'
                  : 'Get v${s!.available!.version}',
              icon: Icons.download_rounded,
              expand: true,
              loading: s.busy,
              onPressed: () => showUpdateSheet(context),
            )
          else
            PillButton(
              label: 'Check for updates',
              icon: Icons.refresh,
              expand: true,
              style: PillStyle.outline,
              loading: s?.phase == UpdatePhase.checking,
              onPressed: s == null || !s.configured ? null : controller.check,
            ),
        ],
      ),
    );
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.live,
      borderRadius: BorderRadius.circular(8),
    ),
    child: const Text(
      'NEW',
      style: TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

Future<void> showUpdateSheet(BuildContext context) {
  ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (_) => const _UpdateSheet(),
  );
}

class _UpdateSheet extends ConsumerWidget {
  const _UpdateSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateControllerProvider).value;
    final release = s?.available;
    final t = Theme.of(context).textTheme;
    if (s == null || release == null) {
      return const SizedBox(
        height: 160,
        child: MessageView(
          icon: Icons.check_circle_outline,
          title: 'You\'re up to date',
        ),
      );
    }
    final notes = (release.notes ?? '').trim();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Version ${release.version} is here',
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                'You have ${s.current}${_size(release.apkSize)}',
                style: t.bodySmall,
              ),
              const SizedBox(height: 14),
              Text('What\'s new', style: t.titleSmall),
              const SizedBox(height: 6),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    notes.isEmpty ? 'Improvements and fixes.' : _plain(notes),
                    style: t.bodyMedium?.copyWith(
                      height: 1.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (s.phase == UpdatePhase.downloading) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: s.progress,
                    minHeight: 6,
                    color: AppColors.primary,
                    backgroundColor: AppColors.primarySoft,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Downloading… ${((s.progress ?? 0) * 100).round()}%',
                  style: t.bodySmall,
                ),
                const SizedBox(height: 12),
              ],
              if (s.error != null) ...[
                Text(s.error!, style: const TextStyle(color: AppColors.live)),
                const SizedBox(height: 12),
              ],
              PillButton(
                label: _selfInstall && release.apkUrl != null
                    ? 'Download & install'
                    : 'Open download page',
                icon: _selfInstall ? Icons.download_rounded : Icons.open_in_new,
                expand: true,
                loading: s.busy,
                onPressed: () =>
                    ref.read(updateControllerProvider.notifier).install(),
              ),
              if (!_selfInstall)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'This device can\'t install updates from inside the app.',
                    style: t.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Strips common Markdown so GitHub release notes read cleanly.
  String _plain(String md) => md
      .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ')
      .replaceAll(RegExp(r'\*\*|__|`'), '')
      .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m[1]!);
}

/// Shows a one-time snackbar when a background check finds an update.
class UpdateListener extends ConsumerWidget {
  const UpdateListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(updateControllerProvider, (prev, next) {
      final before = prev?.value?.available?.tag;
      final now = next.value?.available;
      if (now == null || now.tag == before) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text('Version ${now.version} is available'),
          action: SnackBarAction(
            label: 'Update',
            onPressed: () => showUpdateSheet(context),
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    });
    return child;
  }
}
