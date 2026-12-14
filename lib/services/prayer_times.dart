import 'package:adhan/adhan.dart' as adhan;
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';

/// One prayer for one day at a mosque.
///
/// All times are "mosque wall-clock" values: UTC-flagged [DateTime]s whose
/// fields read as the mosque's local time, so they display the same wherever
/// the phone is.
class PrayerSlot {
  const PrayerSlot({required this.prayer, required this.adhan, this.jamaah});

  final PrayerName prayer;
  final DateTime adhan;
  final DateTime? jamaah;
}

class DayPrayers {
  const DayPrayers({
    required this.date,
    required this.slots,
    required this.sunrise,
    required this.now,
    required this.next,
  });

  final DateTime date;
  final List<PrayerSlot> slots;
  final DateTime sunrise;

  /// Current time in the mosque's wall clock.
  final DateTime now;

  /// The next prayer to start (may be tomorrow's Fajr).
  final PrayerSlot next;

  PrayerSlot slot(PrayerName p) => slots.firstWhere(
    (s) =>
        s.prayer == p ||
        (p == PrayerName.dhuhr && s.prayer == PrayerName.jumuah),
  );

  /// The prayer whose time we are currently in, if any.
  PrayerSlot? get current {
    PrayerSlot? result;
    for (final s in slots) {
      if (!s.adhan.isAfter(now)) result = s;
    }
    // Fajr's time ends at sunrise; there is no prayer until Dhuhr.
    if (result?.prayer == PrayerName.fajr && !now.isBefore(sunrise)) {
      return null;
    }
    return result;
  }

  Duration get untilNext => next.adhan.difference(now);
}

/// Pure calculation of prayer + Jama'ah times. No I/O, easy to unit test.
class PrayerTimesCalculator {
  PrayerTimesCalculator() {
    if (!_tzReady) {
      tzdata.initializeTimeZones();
      _tzReady = true;
    }
  }

  static bool _tzReady = false;

  Duration utcOffset(String timezone, DateTime instant) {
    try {
      final loc = tz.getLocation(timezone);
      return loc.timeZone(instant.millisecondsSinceEpoch).offset;
    } on Object {
      return instant.timeZoneOffset;
    }
  }

  /// Mosque wall-clock "now".
  DateTime wallNow(Mosque mosque, {DateTime? clock}) {
    final utc = (clock ?? DateTime.now()).toUtc();
    return utc.add(utcOffset(mosque.timezone, utc));
  }

  DayPrayers forDay(
    Mosque mosque,
    List<JamaahRule> rules, {
    DateTime? day,
    DateTime? clock,
  }) {
    final now = wallNow(mosque, clock: clock);
    final d = day ?? now;
    final date = DateTime.utc(d.year, d.month, d.day);
    final today = _compute(mosque, rules, date);
    final upcoming = today.slots.where((s) => s.adhan.isAfter(now));
    final PrayerSlot next;
    if (upcoming.isNotEmpty) {
      next = upcoming.first;
    } else {
      final tomorrow = _compute(
        mosque,
        rules,
        date.add(const Duration(days: 1)),
      );
      next = tomorrow.slots.first;
    }
    return DayPrayers(
      date: date,
      slots: today.slots,
      sunrise: today.sunrise,
      now: now,
      next: next,
    );
  }

  ({List<PrayerSlot> slots, DateTime sunrise}) _compute(
    Mosque mosque,
    List<JamaahRule> rules,
    DateTime date,
  ) {
    final params = _method(mosque.calcMethod).getParameters()
      ..madhab = mosque.madhab == 'hanafi'
          ? adhan.Madhab.hanafi
          : adhan.Madhab.shafi;
    final noon = date.add(const Duration(hours: 12));
    final offset = utcOffset(mosque.timezone, noon);
    final pt = adhan.PrayerTimes(
      adhan.Coordinates(mosque.lat, mosque.lng),
      adhan.DateComponents(date.year, date.month, date.day),
      params,
      utcOffset: offset,
    );
    DateTime wall(DateTime t) =>
        DateTime.utc(t.year, t.month, t.day, t.hour, t.minute);
    final isFriday = date.weekday == DateTime.friday;
    final adhanTimes = <PrayerName, DateTime>{
      PrayerName.fajr: wall(pt.fajr),
      if (isFriday)
        PrayerName.jumuah: wall(pt.dhuhr)
      else
        PrayerName.dhuhr: wall(pt.dhuhr),
      PrayerName.asr: wall(pt.asr),
      PrayerName.maghrib: wall(pt.maghrib),
      PrayerName.isha: wall(pt.isha),
    };
    final slots = [
      for (final e in adhanTimes.entries)
        PrayerSlot(
          prayer: e.key,
          adhan: e.value,
          jamaah: jamaahFor(e.key, e.value, date, rules),
        ),
    ];
    return (slots: slots, sunrise: wall(pt.sunrise));
  }

  /// Jama'ah time for [prayer] given its adhan time, using the newest rule
  /// that applies on [date]. Jumu'ah falls back to the Dhuhr rule.
  DateTime? jamaahFor(
    PrayerName prayer,
    DateTime adhanTime,
    DateTime date,
    List<JamaahRule> rules,
  ) {
    JamaahRule? pick(PrayerName p) {
      final matching =
          rules.where((r) => r.prayer == p && r.appliesOn(date)).toList()
            ..sort((a, b) => b.validFrom.compareTo(a.validFrom));
      return matching.isEmpty ? null : matching.first;
    }

    final rule =
        pick(prayer) ??
        (prayer == PrayerName.jumuah ? pick(PrayerName.dhuhr) : null);
    if (rule == null) return null;
    if (rule.isFixed && rule.fixedMinutes != null) {
      final fixed = DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).add(Duration(minutes: rule.fixedMinutes!));
      // Never earlier than the adhan.
      return fixed.isBefore(adhanTime) ? adhanTime : fixed;
    }
    return adhanTime.add(Duration(minutes: rule.offsetMin ?? 0));
  }

  adhan.CalculationMethod _method(String name) {
    for (final m in adhan.CalculationMethod.values) {
      if (m.name == name) return m;
    }
    return adhan.CalculationMethod.muslim_world_league;
  }
}
