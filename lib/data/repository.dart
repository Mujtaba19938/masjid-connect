import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

/// Single gateway to Supabase. Screens never touch the client directly.
class MosqueRepository {
  MosqueRepository(this._db);

  final SupabaseClient _db;

  String? get userId => _db.auth.currentUser?.id;
  bool get signedIn => userId != null;

  // ---------------------------------------------------------------- mosques
  Future<List<Mosque>> mosques({String? query}) async {
    var q = _db.from('mosques').select().eq('status', 'approved');
    final text = query?.trim();
    if (text != null && text.isNotEmpty) {
      final safe = text.replaceAll(RegExp(r'[,()%*]'), ' ');
      q = q.or('name.ilike.%$safe%,city.ilike.%$safe%,area.ilike.%$safe%');
    }
    final rows = await q.order('name');
    return rows.map(Mosque.fromJson).toList();
  }

  Future<Mosque> mosque(String id) async =>
      Mosque.fromJson(await _db.from('mosques').select().eq('id', id).single());

  Future<int> followerCount(String mosqueId) async => (await _db.rpc<int>(
    'mosque_follower_count',
    params: {'p_mosque': mosqueId},
  ));

  // ---------------------------------------------------------------- follows
  Future<Set<String>> followedMosqueIds() async {
    if (!signedIn) return {};
    final rows = await _db.from('follows').select('mosque_id');
    return rows.map((r) => r['mosque_id'] as String).toSet();
  }

  Future<void> follow(String mosqueId) =>
      _db.from('follows').upsert({'user_id': userId, 'mosque_id': mosqueId});

  Future<void> unfollow(String mosqueId) => _db
      .from('follows')
      .delete()
      .eq('user_id', userId!)
      .eq('mosque_id', mosqueId);

  // ---------------------------------------------------------------- prayer
  Future<List<JamaahRule>> jamaahRules(String mosqueId) async {
    final rows = await _db
        .from('jamaah_schedules')
        .select()
        .eq('mosque_id', mosqueId)
        .order('valid_from', ascending: false);
    return rows.map(JamaahRule.fromJson).toList();
  }

  Future<void> saveJamaahRule({
    required String mosqueId,
    required PrayerName prayer,
    required bool fixed,
    int? fixedMinutes,
    int? offsetMin,
  }) async {
    final today = DateTime.now();
    final from =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    await _db.from('jamaah_schedules').insert({
      'mosque_id': mosqueId,
      'prayer': prayer.name,
      'mode': fixed ? 'fixed' : 'offset',
      'fixed_time': fixed
          ? '${(fixedMinutes! ~/ 60).toString().padLeft(2, '0')}:'
                '${(fixedMinutes % 60).toString().padLeft(2, '0')}'
          : null,
      'offset_min': fixed ? null : offsetMin,
      'valid_from': from,
    });
  }

  // ---------------------------------------------------------------- events
  Future<List<MosqueEvent>> events({List<String>? mosqueIds}) async {
    var q = _db
        .from('events')
        .select('*, mosques(*)')
        .gte(
          'start_at',
          DateTime.now()
              .subtract(const Duration(hours: 3))
              .toUtc()
              .toIso8601String(),
        );
    if (mosqueIds != null) q = q.inFilter('mosque_id', mosqueIds);
    final rows = await q.order('start_at').limit(50);
    return rows.map(MosqueEvent.fromJson).toList();
  }

  Future<MosqueEvent> event(String id) async => MosqueEvent.fromJson(
    await _db.from('events').select('*, mosques(*)').eq('id', id).single(),
  );

  Future<RsvpCounts> rsvpCounts(String eventId) async {
    final rows = await _db.rpc<List<dynamic>>(
      'event_rsvp_counts',
      params: {'p_event': eventId},
    );
    if (rows.isEmpty) return const RsvpCounts();
    final r = rows.first as Map<String, dynamic>;
    return RsvpCounts(
      going: r['going'] as int? ?? 0,
      interested: r['interested'] as int? ?? 0,
      volunteers: r['volunteers'] as int? ?? 0,
    );
  }

  Future<RsvpStatus?> myRsvp(String eventId) async {
    if (!signedIn) return null;
    final row = await _db
        .from('event_rsvps')
        .select('status')
        .eq('event_id', eventId)
        .eq('user_id', userId!)
        .maybeSingle();
    return row == null
        ? null
        : RsvpStatus.values.byName(row['status'] as String);
  }

  Future<void> setRsvp(String eventId, RsvpStatus? status) async {
    if (status == null) {
      await _db
          .from('event_rsvps')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', userId!);
      return;
    }
    await _db.from('event_rsvps').upsert({
      'event_id': eventId,
      'user_id': userId,
      'status': status.name,
    });
  }

  Future<void> createEvent(Map<String, dynamic> values) =>
      _db.from('events').insert(values);

  // ---------------------------------------------------------------- feed
  Future<List<Announcement>> announcements({List<String>? mosqueIds}) async {
    var q = _db.from('announcements').select('*, mosques(*)');
    if (mosqueIds != null) q = q.inFilter('mosque_id', mosqueIds);
    final rows = await q
        .order('pinned', ascending: false)
        .order('published_at', ascending: false)
        .limit(50);
    return rows.map(Announcement.fromJson).toList();
  }

  Future<void> createAnnouncement(Map<String, dynamic> values) =>
      _db.from('announcements').insert(values);

  Future<List<Post>> posts({List<String>? mosqueIds}) async {
    var q = _db.from('posts').select('*, mosques(*)');
    if (mosqueIds != null) q = q.inFilter('mosque_id', mosqueIds);
    final rows = await q.order('created_at', ascending: false).limit(30);
    return rows.map(Post.fromJson).toList();
  }

  Future<void> createPost(Map<String, dynamic> values) =>
      _db.from('posts').insert(values);

  Future<List<FeaturedItem>> featured({List<String>? mosqueIds}) async {
    final now = DateTime.now().toUtc().toIso8601String();
    var q = _db
        .from('featured_items')
        .select('*, mosques(*)')
        .lte('starts_at', now)
        .or('ends_at.is.null,ends_at.gte.$now');
    if (mosqueIds != null) q = q.inFilter('mosque_id', mosqueIds);
    final rows = await q.order('starts_at', ascending: false);
    return rows.map(FeaturedItem.fromJson).toList();
  }

  // ---------------------------------------------------------------- campaigns
  Future<List<Campaign>> campaigns({List<String>? mosqueIds}) async {
    var q = _db
        .from('campaigns')
        .select('*, mosques(*)')
        .eq('status', 'active');
    if (mosqueIds != null) q = q.inFilter('mosque_id', mosqueIds);
    final rows = await q.order('ends_at');
    return rows.map(Campaign.fromJson).toList();
  }

  Future<Campaign> campaign(String id) async => Campaign.fromJson(
    await _db.from('campaigns').select('*, mosques(*)').eq('id', id).single(),
  );

  Future<void> createCampaign(Map<String, dynamic> values) =>
      _db.from('campaigns').insert(values);

  Future<void> updateCampaignRaised(String id, double raised) =>
      _db.from('campaigns').update({'raised_amount': raised}).eq('id', id);

  // ---------------------------------------------------------------- profile
  Future<List<Donation>> donations(String mosqueId) async {
    final rows = await _db
        .from('donations')
        .select()
        .eq('mosque_id', mosqueId)
        .order('donated_on', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Donation.fromJson).toList();
  }

  Future<void> addDonation({
    required String mosqueId,
    required double amount,
    required DateTime donatedOn,
    required DonationMethod method,
    String? campaignId,
    String? donorName,
    String? note,
  }) => _db.from('donations').insert({
    'mosque_id': mosqueId,
    'amount': amount,
    'donated_on': donatedOn.toIso8601String().substring(0, 10),
    'method': method.dbValue,
    'campaign_id': campaignId,
    'donor_name': donorName,
    'note': note,
  });

  Future<void> deleteDonation(String id) =>
      _db.from('donations').delete().eq('id', id);

  Future<UserProfile?> profile() async {
    if (!signedIn) return null;
    final row = await _db
        .from('profiles')
        .select()
        .eq('id', userId!)
        .maybeSingle();
    return row == null ? null : UserProfile.fromJson(row);
  }

  Future<void> updateProfile({String? fullName, String? city}) => _db
      .from('profiles')
      .update({'full_name': ?fullName, 'city': ?city})
      .eq('id', userId!);

  /// Mosques the signed-in user administers.
  Future<List<Mosque>> adminMosques() async {
    if (!signedIn) return [];
    final rows = await _db
        .from('mosque_admins')
        .select('mosques(*)')
        .eq('user_id', userId!);
    return rows
        .map((r) => r['mosques'])
        .whereType<Map<String, dynamic>>()
        .map(Mosque.fromJson)
        .toList();
  }

  Future<void> updateMosque(String id, Map<String, dynamic> values) =>
      _db.from('mosques').update(values).eq('id', id);

  Future<void> registerMosque(Map<String, dynamic> values) =>
      _db.from('mosques').insert({...values, 'created_by': userId});

  // ---------------------------------------------------------------- reminders
  Future<Set<PrayerName>?> prayerReminders() async {
    if (!signedIn) return null;
    final rows = await _db.from('prayer_reminders').select();
    if (rows.isEmpty) return null;
    return rows
        .where((r) => r['enabled'] == true)
        .map((r) => PrayerName.values.byName(r['prayer'] as String))
        .toSet();
  }

  Future<void> setPrayerReminder(PrayerName prayer, {required bool on}) => _db
      .from('prayer_reminders')
      .upsert({'user_id': userId, 'prayer': prayer.name, 'enabled': on});

  // ---------------------------------------------------------------- fasting
  Future<Set<int>> fastedDays(int hijriYear) async {
    if (!signedIn) return {};
    final rows = await _db
        .from('fasting_logs')
        .select('day')
        .eq('hijri_year', hijriYear)
        .eq('fasted', true);
    return rows.map((r) => r['day'] as int).toSet();
  }

  Future<void> setFasted(int hijriYear, int day, {required bool fasted}) =>
      _db.from('fasting_logs').upsert({
        'user_id': userId,
        'hijri_year': hijriYear,
        'day': day,
        'fasted': fasted,
      });
}
