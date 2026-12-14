import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/prayer_times.dart';
import 'models.dart';
import 'repository.dart';

final supabaseProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

final repositoryProvider = Provider<MosqueRepository>(
  (ref) => MosqueRepository(ref.watch(supabaseProvider)),
);

final prayerCalculatorProvider = Provider<PrayerTimesCalculator>(
  (ref) => PrayerTimesCalculator(),
);

/// Emits whenever the user signs in or out.
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(supabaseProvider).auth.onAuthStateChange,
);

final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider).auth.currentUser;
});

final profileProvider = FutureProvider<UserProfile?>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(repositoryProvider).profile();
});

// ------------------------------------------------------------------ mosques
final mosqueSearchProvider = FutureProvider.family<List<Mosque>, String>(
  (ref, query) => ref.watch(repositoryProvider).mosques(query: query),
);

final mosqueProvider = FutureProvider.family<Mosque, String>(
  (ref, id) => ref.watch(repositoryProvider).mosque(id),
);

final followerCountProvider = FutureProvider.family<int, String>(
  (ref, id) => ref.watch(repositoryProvider).followerCount(id),
);

/// Ids of followed mosques; the single write path for follow/unfollow.
class FollowsNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() {
    ref.watch(currentUserProvider);
    return ref.watch(repositoryProvider).followedMosqueIds();
  }

  Future<void> toggle(String mosqueId) async {
    final repo = ref.read(repositoryProvider);
    final current = state.value ?? {};
    final following = current.contains(mosqueId);
    state = AsyncData(
      following ? ({...current}..remove(mosqueId)) : {...current, mosqueId},
    );
    try {
      following ? await repo.unfollow(mosqueId) : await repo.follow(mosqueId);
    } on Object {
      state = AsyncData(current);
      rethrow;
    } finally {
      ref.invalidate(followerCountProvider(mosqueId));
    }
  }
}

final followsProvider = AsyncNotifierProvider<FollowsNotifier, Set<String>>(
  FollowsNotifier.new,
);

/// Mosques shown on Home: followed ones, or all mosques for guests / new users.
final homeMosquesProvider = FutureProvider<List<Mosque>>((ref) async {
  final all = await ref.watch(mosqueSearchProvider('').future);
  final follows = await ref.watch(followsProvider.future);
  if (follows.isEmpty) return all;
  final followed = all.where((m) => follows.contains(m.id)).toList();
  return followed.isEmpty ? all : followed;
});

/// The mosque whose prayer times lead the app: profile's primary mosque,
/// else the first followed mosque, else the first mosque.
final primaryMosqueProvider = FutureProvider<Mosque?>((ref) async {
  final mosques = await ref.watch(homeMosquesProvider.future);
  if (mosques.isEmpty) return null;
  final profile = await ref.watch(profileProvider.future);
  final primary = profile?.primaryMosqueId;
  return mosques.firstWhere(
    (m) => m.id == primary,
    orElse: () => mosques.first,
  );
});

List<String>? _ids(List<Mosque> mosques) =>
    mosques.map((m) => m.id).toList(growable: false);

// ------------------------------------------------------------------ prayer
final jamaahRulesProvider = FutureProvider.family<List<JamaahRule>, String>(
  (ref, mosqueId) => ref.watch(repositoryProvider).jamaahRules(mosqueId),
);

/// Ticks every 30 seconds so countdowns stay fresh.
final clockProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now()),
);

final dayPrayersProvider = FutureProvider.family<DayPrayers, String>((
  ref,
  mosqueId,
) async {
  ref.watch(clockProvider);
  final mosque = await ref.watch(mosqueProvider(mosqueId).future);
  final rules = await ref.watch(jamaahRulesProvider(mosqueId).future);
  return ref.watch(prayerCalculatorProvider).forDay(mosque, rules);
});

// ------------------------------------------------------------------ feed
final homeFeaturedProvider = FutureProvider<List<FeaturedItem>>((ref) async {
  final mosques = await ref.watch(homeMosquesProvider.future);
  final items = await ref
      .watch(repositoryProvider)
      .featured(mosqueIds: _ids(mosques));
  final ramadan = ref.watch(isRamadanProvider);
  return items.where((f) => f.season == 'always' || ramadan).toList()..sort(
    // In Ramadan, Ramadan cards come first.
    (a, b) => (b.season == 'ramadan' ? 1 : 0) - (a.season == 'ramadan' ? 1 : 0),
  );
});

final homePostsProvider = FutureProvider<List<Post>>((ref) async {
  final mosques = await ref.watch(homeMosquesProvider.future);
  return ref.watch(repositoryProvider).posts(mosqueIds: _ids(mosques));
});

final mosquePostsProvider = FutureProvider.family<List<Post>, String>(
  (ref, id) => ref.watch(repositoryProvider).posts(mosqueIds: [id]),
);

final announcementsProvider = FutureProvider<List<Announcement>>((ref) async {
  final mosques = await ref.watch(homeMosquesProvider.future);
  return ref.watch(repositoryProvider).announcements(mosqueIds: _ids(mosques));
});

final mosqueAnnouncementsProvider =
    FutureProvider.family<List<Announcement>, String>(
      (ref, id) => ref.watch(repositoryProvider).announcements(mosqueIds: [id]),
    );

// ------------------------------------------------------------------ events
final upcomingEventsProvider = FutureProvider<List<MosqueEvent>>((ref) async {
  final mosques = await ref.watch(homeMosquesProvider.future);
  return ref.watch(repositoryProvider).events(mosqueIds: _ids(mosques));
});

final mosqueEventsProvider = FutureProvider.family<List<MosqueEvent>, String>(
  (ref, id) => ref.watch(repositoryProvider).events(mosqueIds: [id]),
);

final eventProvider = FutureProvider.family<MosqueEvent, String>(
  (ref, id) => ref.watch(repositoryProvider).event(id),
);

final rsvpCountsProvider = FutureProvider.family<RsvpCounts, String>(
  (ref, id) => ref.watch(repositoryProvider).rsvpCounts(id),
);

final myRsvpProvider = FutureProvider.family<RsvpStatus?, String>((ref, id) {
  ref.watch(currentUserProvider);
  return ref.watch(repositoryProvider).myRsvp(id);
});

// ------------------------------------------------------------------ campaigns
final campaignsProvider = FutureProvider<List<Campaign>>((ref) async {
  final mosques = await ref.watch(homeMosquesProvider.future);
  return ref.watch(repositoryProvider).campaigns(mosqueIds: _ids(mosques));
});

final mosqueCampaignsProvider = FutureProvider.family<List<Campaign>, String>(
  (ref, id) => ref.watch(repositoryProvider).campaigns(mosqueIds: [id]),
);

final campaignProvider = FutureProvider.family<Campaign, String>(
  (ref, id) => ref.watch(repositoryProvider).campaign(id),
);

// ------------------------------------------------------------------ admin
final adminMosquesProvider = FutureProvider<List<Mosque>>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(repositoryProvider).adminMosques();
});

// ------------------------------------------------------------------ Ramadan
/// Override in tests / previews to force Ramadan mode.
final hijriTodayProvider = Provider<HijriCalendar>(
  (ref) => HijriCalendar.now(),
);

final isRamadanProvider = Provider<bool>(
  (ref) => ref.watch(hijriTodayProvider).hMonth == 9,
);

final fastedDaysProvider = FutureProvider<Set<int>>((ref) {
  ref.watch(currentUserProvider);
  final year = ref.watch(hijriTodayProvider).hYear;
  return ref.watch(repositoryProvider).fastedDays(year);
});

final mosqueDonationsProvider = FutureProvider.family<List<Donation>, String>(
  (ref, id) => ref.watch(repositoryProvider).donations(id),
);
