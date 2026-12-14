/// Immutable models mapped from Supabase rows.
library;

DateTime? _date(Object? v) =>
    v == null ? null : DateTime.parse(v as String).toLocal();

class Mosque {
  const Mosque({
    required this.id,
    required this.name,
    required this.slug,
    required this.lat,
    required this.lng,
    required this.timezone,
    required this.calcMethod,
    required this.madhab,
    this.address,
    this.area,
    this.city,
    this.country,
    this.logoUrl,
    this.coverUrl,
    this.phone,
    this.email,
    this.website,
    this.about,
    this.isLive = false,
    this.currency = 'USD',
    this.liveUrl,
    this.status = 'approved',
  });

  factory Mosque.fromJson(Map<String, dynamic> j) => Mosque(
    id: j['id'] as String,
    name: j['name'] as String,
    slug: j['slug'] as String,
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    timezone: j['timezone'] as String? ?? 'UTC',
    calcMethod: j['calc_method'] as String? ?? 'muslim_world_league',
    madhab: j['madhab'] as String? ?? 'shafi',
    address: j['address'] as String?,
    area: j['area'] as String?,
    city: j['city'] as String?,
    country: j['country'] as String?,
    logoUrl: j['logo_url'] as String?,
    coverUrl: j['cover_url'] as String?,
    phone: j['phone'] as String?,
    email: j['email'] as String?,
    website: j['website'] as String?,
    about: j['about'] as String?,
    isLive: j['is_live'] as bool? ?? false,
    currency: j['currency'] as String? ?? 'USD',
    liveUrl: j['live_url'] as String?,
    status: j['status'] as String? ?? 'approved',
  );

  final String id;
  final String name;
  final String slug;
  final double lat;
  final double lng;
  final String timezone;
  final String calcMethod;
  final String madhab;
  final String? address;
  final String? area;
  final String? city;
  final String? country;

  /// Currency the committee keeps its donation records in (ISO code).
  final String currency;
  final String? logoUrl;
  final String? coverUrl;
  final String? phone;
  final String? email;
  final String? website;
  final String? about;
  final bool isLive;
  final String? liveUrl;
  final String status;

  /// Stable number used to vary the placeholder illustration.
  int get seed => slug.codeUnits.fold(0, (a, b) => a + b);

  String get areaLabel =>
      [area, city].whereType<String>().where((s) => s.isNotEmpty).join(', ');
}

enum PrayerName { fajr, dhuhr, asr, maghrib, isha, jumuah }

extension PrayerNameX on PrayerName {
  String get label => switch (this) {
    PrayerName.fajr => 'Fajr',
    PrayerName.dhuhr => 'Dhuhr',
    PrayerName.asr => 'Asr',
    PrayerName.maghrib => 'Maghrib',
    PrayerName.isha => 'Isha',
    PrayerName.jumuah => "Jumu'ah",
  };
}

class JamaahRule {
  const JamaahRule({
    required this.prayer,
    required this.isFixed,
    required this.validFrom,
    this.fixedMinutes,
    this.offsetMin,
    this.validTo,
    this.id,
  });

  factory JamaahRule.fromJson(Map<String, dynamic> j) {
    final t = j['fixed_time'] as String?;
    int? minutes;
    if (t != null) {
      final parts = t.split(':');
      minutes = int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }
    return JamaahRule(
      id: j['id'] as String?,
      prayer: PrayerName.values.byName(j['prayer'] as String),
      isFixed: j['mode'] == 'fixed',
      fixedMinutes: minutes,
      offsetMin: j['offset_min'] as int?,
      validFrom: DateTime.parse(j['valid_from'] as String),
      validTo: j['valid_to'] == null
          ? null
          : DateTime.parse(j['valid_to'] as String),
    );
  }

  final String? id;
  final PrayerName prayer;
  final bool isFixed;

  /// Minutes after midnight (mosque local time) when [isFixed].
  final int? fixedMinutes;
  final int? offsetMin;
  final DateTime validFrom;
  final DateTime? validTo;

  bool appliesOn(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    if (d.isBefore(validFrom)) return false;
    return validTo == null || !d.isAfter(validTo!);
  }
}

class MosqueEvent {
  const MosqueEvent({
    required this.id,
    required this.mosqueId,
    required this.title,
    required this.category,
    required this.startAt,
    this.endAt,
    this.description,
    this.recurrenceRule,
    this.location,
    this.imageUrl,
    this.needsVolunteers = false,
    this.capacity,
    this.liveUrl,
    this.mosque,
  });

  factory MosqueEvent.fromJson(Map<String, dynamic> j) => MosqueEvent(
    id: j['id'] as String,
    mosqueId: j['mosque_id'] as String,
    title: j['title'] as String,
    category: j['category'] as String? ?? 'general',
    startAt: _date(j['start_at'])!,
    endAt: _date(j['end_at']),
    description: j['description'] as String?,
    recurrenceRule: j['recurrence_rule'] as String?,
    location: j['location'] as String?,
    imageUrl: j['image_url'] as String?,
    needsVolunteers: j['needs_volunteers'] as bool? ?? false,
    capacity: j['capacity'] as int?,
    liveUrl: j['live_url'] as String?,
    mosque: j['mosques'] is Map<String, dynamic>
        ? Mosque.fromJson(j['mosques'] as Map<String, dynamic>)
        : null,
  );

  final String id;
  final String mosqueId;
  final String title;
  final String category;
  final DateTime startAt;
  final DateTime? endAt;
  final String? description;
  final String? recurrenceRule;
  final String? location;
  final String? imageUrl;
  final bool needsVolunteers;
  final int? capacity;
  final String? liveUrl;
  final Mosque? mosque;

  String? get recurrenceLabel => switch (recurrenceRule) {
    'FREQ=WEEKLY' => 'Every week',
    'FREQ=MONTHLY' => 'Every month',
    'FREQ=DAILY' => 'Every day',
    _ => null,
  };
}

enum RsvpStatus { going, interested, volunteer }

class RsvpCounts {
  const RsvpCounts({this.going = 0, this.interested = 0, this.volunteers = 0});
  final int going;
  final int interested;
  final int volunteers;
}

class Announcement {
  const Announcement({
    required this.id,
    required this.mosqueId,
    required this.title,
    required this.publishedAt,
    this.body,
    this.imageUrl,
    this.pinned = false,
    this.mosque,
  });

  factory Announcement.fromJson(Map<String, dynamic> j) => Announcement(
    id: j['id'] as String,
    mosqueId: j['mosque_id'] as String,
    title: j['title'] as String,
    publishedAt: _date(j['published_at'])!,
    body: j['body'] as String?,
    imageUrl: j['image_url'] as String?,
    pinned: j['pinned'] as bool? ?? false,
    mosque: j['mosques'] is Map<String, dynamic>
        ? Mosque.fromJson(j['mosques'] as Map<String, dynamic>)
        : null,
  );

  final String id;
  final String mosqueId;
  final String title;
  final DateTime publishedAt;
  final String? body;
  final String? imageUrl;
  final bool pinned;
  final Mosque? mosque;
}

class Post {
  const Post({
    required this.id,
    required this.mosqueId,
    required this.type,
    required this.createdAt,
    this.authorName,
    this.authorAvatarUrl,
    this.caption,
    this.mediaUrls = const [],
    this.locationLabel,
    this.mosque,
  });

  factory Post.fromJson(Map<String, dynamic> j) => Post(
    id: j['id'] as String,
    mosqueId: j['mosque_id'] as String,
    type: j['type'] as String? ?? 'photo',
    createdAt: _date(j['created_at'])!,
    authorName: j['author_name'] as String?,
    authorAvatarUrl: j['author_avatar_url'] as String?,
    caption: j['caption'] as String?,
    mediaUrls: (j['media_urls'] as List<dynamic>? ?? const [])
        .cast<String>()
        .toList(growable: false),
    locationLabel: j['location_label'] as String?,
    mosque: j['mosques'] is Map<String, dynamic>
        ? Mosque.fromJson(j['mosques'] as Map<String, dynamic>)
        : null,
  );

  final String id;
  final String mosqueId;
  final String type;
  final DateTime createdAt;
  final String? authorName;
  final String? authorAvatarUrl;
  final String? caption;
  final List<String> mediaUrls;
  final String? locationLabel;
  final Mosque? mosque;
}

class Campaign {
  const Campaign({
    required this.id,
    required this.mosqueId,
    required this.title,
    required this.goal,
    required this.raised,
    required this.currency,
    this.story,
    this.imageUrl,
    this.endsAt,
    this.donateUrl,
    this.bankDetails,
    this.status = 'active',
    this.mosque,
  });

  factory Campaign.fromJson(Map<String, dynamic> j) => Campaign(
    id: j['id'] as String,
    mosqueId: j['mosque_id'] as String,
    title: j['title'] as String,
    goal: (j['goal_amount'] as num).toDouble(),
    raised: (j['raised_amount'] as num).toDouble(),
    currency: j['currency'] as String? ?? 'USD',
    story: j['story'] as String?,
    imageUrl: j['image_url'] as String?,
    endsAt: _date(j['ends_at']),
    donateUrl: j['donate_url'] as String?,
    bankDetails: j['bank_details'] as String?,
    status: j['status'] as String? ?? 'active',
    mosque: j['mosques'] is Map<String, dynamic>
        ? Mosque.fromJson(j['mosques'] as Map<String, dynamic>)
        : null,
  );

  final String id;
  final String mosqueId;
  final String title;
  final double goal;
  final double raised;
  final String currency;
  final String? story;
  final String? imageUrl;
  final DateTime? endsAt;
  final String? donateUrl;
  final String? bankDetails;
  final String status;
  final Mosque? mosque;

  double get progress => goal <= 0 ? 0 : (raised / goal).clamp(0, 1);
}

class FeaturedItem {
  const FeaturedItem({
    required this.id,
    required this.mosqueId,
    required this.title,
    required this.targetType,
    required this.season,
    this.body,
    this.ctaLabel,
    this.targetId,
    this.linkUrl,
    this.imageUrl,
    this.mosque,
  });

  factory FeaturedItem.fromJson(Map<String, dynamic> j) => FeaturedItem(
    id: j['id'] as String,
    mosqueId: j['mosque_id'] as String,
    title: j['title'] as String,
    targetType: j['target_type'] as String? ?? 'none',
    season: j['season'] as String? ?? 'always',
    body: j['body'] as String?,
    ctaLabel: j['cta_label'] as String?,
    targetId: j['target_id'] as String?,
    linkUrl: j['link_url'] as String?,
    imageUrl: j['image_url'] as String?,
    mosque: j['mosques'] is Map<String, dynamic>
        ? Mosque.fromJson(j['mosques'] as Map<String, dynamic>)
        : null,
  );

  final String id;
  final String mosqueId;
  final String title;
  final String targetType;
  final String season;
  final String? body;
  final String? ctaLabel;
  final String? targetId;
  final String? linkUrl;
  final String? imageUrl;
  final Mosque? mosque;
}

class UserProfile {
  const UserProfile({
    required this.id,
    this.fullName,
    this.avatarUrl,
    this.city,
    this.primaryMosqueId,
    this.isPlatformAdmin = false,
  });

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    id: j['id'] as String,
    fullName: j['full_name'] as String?,
    avatarUrl: j['avatar_url'] as String?,
    city: j['city'] as String?,
    primaryMosqueId: j['primary_mosque_id'] as String?,
    isPlatformAdmin: j['platform_role'] == 'platform_admin',
  );

  final String id;
  final String? fullName;
  final String? avatarUrl;
  final String? city;
  final String? primaryMosqueId;
  final bool isPlatformAdmin;
}

/// How a recorded donation reached the masjid.
enum DonationMethod {
  cash('Cash'),
  bankTransfer('Bank transfer'),
  online('Online'),
  card('Card'),
  other('Other');

  const DonationMethod(this.label);
  final String label;

  String get dbValue => this == bankTransfer ? 'bank_transfer' : name;

  static DonationMethod fromDb(String? v) => switch (v) {
    'bank_transfer' => bankTransfer,
    'online' => online,
    'card' => card,
    'other' => other,
    _ => cash,
  };
}

/// One donation recorded by the committee (money never moves in the app).
class Donation {
  const Donation({
    required this.id,
    required this.mosqueId,
    required this.amount,
    required this.donatedOn,
    this.method = DonationMethod.cash,
    this.campaignId,
    this.donorName,
    this.note,
  });

  factory Donation.fromJson(Map<String, dynamic> j) => Donation(
    id: j['id'] as String,
    mosqueId: j['mosque_id'] as String,
    amount: (j['amount'] as num).toDouble(),
    donatedOn: DateTime.parse(j['donated_on'] as String),
    method: DonationMethod.fromDb(j['method'] as String?),
    campaignId: j['campaign_id'] as String?,
    donorName: j['donor_name'] as String?,
    note: j['note'] as String?,
  );

  final String id;
  final String mosqueId;
  final double amount;

  /// Calendar date of the donation (no time part).
  final DateTime donatedOn;
  final DonationMethod method;
  final String? campaignId;
  final String? donorName;
  final String? note;
}
