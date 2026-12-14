import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mosque_art.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => setState(() => _query = v.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(mosqueSearchProvider(_query));
    final follows = ref.watch(followsProvider).value ?? const <String>{};
    return Scaffold(
      appBar: AppBar(title: const Text('Find a Masjid')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search by name, area or city',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: switch (results) {
              AsyncData(:final value) when value.isEmpty => const MessageView(
                icon: Icons.search_off,
                title: 'No mosques found',
                message: 'Try another name or city.',
              ),
              AsyncData(:final value) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                itemCount: value.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => MosqueListCard(
                  mosque: value[i],
                  following: follows.contains(value[i].id),
                ),
              ),
              AsyncError(:final error) => MessageView.error(
                error,
                onRetry: () => ref.invalidate(mosqueSearchProvider(_query)),
              ),
              _ => const LoadingView(),
            },
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 96),
            child: TextButton.icon(
              onPressed: () => context.push('/admin/register'),
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('Register your masjid'),
            ),
          ),
        ],
      ),
    );
  }
}

class MosqueListCard extends ConsumerWidget {
  const MosqueListCard({
    required this.mosque,
    required this.following,
    super.key,
  });

  final Mosque mosque;
  final bool following;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return RoundedCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push('/mosque/${mosque.id}'),
      child: Row(
        children: [
          MosqueAvatar(
            url: mosque.logoUrl ?? mosque.coverUrl,
            seed: mosque.seed,
            size: 62,
            live: mosque.isLive,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mosque.name,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                InfoChip(icon: Icons.location_on, label: mosque.areaLabel),
              ],
            ),
          ),
          FollowButton(mosqueId: mosque.id, following: following, dense: true),
        ],
      ),
    );
  }
}

class FollowButton extends ConsumerWidget {
  const FollowButton({
    required this.mosqueId,
    required this.following,
    super.key,
    this.dense = false,
  });

  final String mosqueId;
  final bool following;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PillButton(
      label: following ? 'Following' : 'Follow',
      icon: following ? Icons.check : Icons.add,
      dense: dense,
      style: following ? PillStyle.soft : PillStyle.filled,
      onPressed: () async {
        if (ref.read(currentUserProvider) == null) {
          context.push('/login');
          return;
        }
        try {
          await ref.read(followsProvider.notifier).toggle(mosqueId);
        } on Object {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not update. Try again.')),
            );
          }
        }
      },
    );
  }
}

/// Used where a mosque should be highlighted with the brand colour.
const followAccent = AppColors.primary;
