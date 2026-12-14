import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/admin/admin_screens.dart';
import '../features/donations/donations_dashboard_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/campaigns/campaign_screens.dart';
import '../features/discover/discover_screen.dart';
import '../features/events/event_screens.dart';
import '../features/home/home_screen.dart';
import '../features/mosque_detail/mosque_profile_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/prayer_times/prayer_detail_screen.dart';
import '../features/prayer_times/prayer_tab.dart';
import '../features/profile/profile_screen.dart';
import '../features/shell/main_shell.dart';

GoRouter buildRouter({String initialLocation = '/welcome'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/', redirect: (_, _) => '/home'),
    GoRoute(path: '/welcome', builder: (_, _) => const OnboardingScreen()),
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => MainShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/prayer', builder: (_, _) => const PrayerTab()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/events', builder: (_, _) => const EventsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/mosques',
              builder: (_, _) => const DiscoverScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/prayer/:id',
      builder: (_, s) => PrayerDetailScreen(mosqueId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/mosque/:id',
      builder: (_, s) => MosqueProfileScreen(mosqueId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/event/:id',
      builder: (_, s) => EventDetailScreen(eventId: s.pathParameters['id']!),
    ),
    GoRoute(path: '/campaigns', builder: (_, _) => const CampaignsScreen()),
    GoRoute(
      path: '/campaign/:id',
      builder: (_, s) =>
          CampaignDetailScreen(campaignId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/notifications',
      builder: (_, _) => const NotificationsScreen(),
    ),
    GoRoute(path: '/admin', builder: (_, _) => const AdminHomeScreen()),
    GoRoute(
      path: '/admin/register',
      builder: (_, _) => const RegisterMosqueScreen(),
    ),
    GoRoute(
      path: '/admin/:id/donations',
      builder: (_, s) =>
          DonationsDashboardScreen(mosqueId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/admin/:id',
      builder: (_, s) => AdminMosqueScreen(mosqueId: s.pathParameters['id']!),
    ),
  ],
  errorBuilder: (_, _) =>
      const Scaffold(body: Center(child: Text('Page not found'))),
);
