import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mosque_art.dart';
import '../../data/providers.dart';
import '../updates/update_controller.dart';
import '../updates/update_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(profileProvider).value;
    final mosques = ref.watch(homeMosquesProvider).value ?? const [];
    final follows = ref.watch(followsProvider).value ?? const <String>{};
    final adminOf = ref.watch(adminMosquesProvider).value ?? const [];
    final t = Theme.of(context).textTheme;
    final name = profile?.fullName ?? user?.email?.split('@').first ?? 'Guest';

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          RoundedCard(
            child: Row(
              children: [
                PersonAvatar(name: name, size: 60),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: t.titleMedium),
                      Text(
                        user?.email ?? 'Sign in to follow mosques and RSVP',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (user != null)
                  IconButton(
                    tooltip: 'Edit profile',
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.primary,
                    ),
                    onPressed: () =>
                        _editProfile(context, ref, name, profile?.city),
                  ),
              ],
            ),
          ),
          if (user == null) ...[
            const SizedBox(height: 14),
            PillButton(
              label: 'Sign in',
              expand: true,
              onPressed: () => context.push('/login'),
            ),
          ],
          const SizedBox(height: 22),
          SectionHeader(
            title: 'My mosques',
            action: 'Find more',
            onAction: () => context.go('/mosques'),
          ),
          if (follows.isEmpty)
            Text('You are not following any mosque yet.', style: t.bodySmall)
          else
            RoundedCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final m in mosques.where((m) => follows.contains(m.id)))
                    ListTile(
                      leading: MosqueAvatar(
                        seed: m.seed,
                        url: m.logoUrl,
                        size: 42,
                      ),
                      title: Text(m.name),
                      subtitle: Text(m.areaLabel),
                      trailing: profile?.primaryMosqueId == m.id
                          ? const Icon(Icons.star, color: AppColors.sun)
                          : null,
                      onTap: () => context.push('/mosque/${m.id}'),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 22),
          RoundedCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                _Tile(
                  icon: Icons.campaign_outlined,
                  title: 'Announcements',
                  onTap: () => context.push('/notifications'),
                ),
                _Tile(
                  icon: Icons.volunteer_activism_outlined,
                  title: 'Campaigns',
                  onTap: () => context.push('/campaigns'),
                ),
                _Tile(
                  icon: Icons.admin_panel_settings_outlined,
                  title: adminOf.isEmpty
                      ? 'Register your masjid'
                      : 'Masjid admin',
                  subtitle: adminOf.isEmpty
                      ? 'For imams and committee members'
                      : 'Manage ${adminOf.length} masjid${adminOf.length == 1 ? '' : 's'}',
                  onTap: () => context.push(
                    adminOf.isEmpty ? '/admin/register' : '/admin',
                  ),
                ),
                if (user != null)
                  _Tile(
                    icon: Icons.logout,
                    title: 'Sign out',
                    onTap: () async {
                      await ref.read(supabaseProvider).auth.signOut();
                      if (context.mounted) context.go('/welcome');
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Settings'),
          const AppUpdateCard(),
          const SizedBox(height: 18),
          Center(
            child: Text(
              '${AppConfig.appName} · v${ref.watch(updateControllerProvider).value?.current ?? ''}',
              style: t.bodySmall?.copyWith(color: AppColors.textFaint),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref,
    String name,
    String? city,
  ) async {
    final nameCtl = TextEditingController(text: name);
    final cityCtl = TextEditingController(text: city ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtl,
              decoration: const InputDecoration(hintText: 'Your name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: cityCtl,
              decoration: const InputDecoration(hintText: 'Your area / city'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved ?? false) {
      await ref
          .read(repositoryProvider)
          .updateProfile(
            fullName: nameCtl.text.trim(),
            city: cityCtl.text.trim(),
          );
      ref.invalidate(profileProvider);
    }
    nameCtl.dispose();
    cityCtl.dispose();
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textFaint),
      onTap: onTap,
    );
  }
}
