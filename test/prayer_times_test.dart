import 'package:flutter_test/flutter_test.dart';
import 'package:mosque_app/data/models.dart';
import 'package:mosque_app/services/prayer_times.dart';

const _mosque = Mosque(
  id: 'm1',
  name: 'Test Masjid',
  slug: 'test',
  lat: 25.1865,
  lng: 55.2380,
  timezone: 'Asia/Dubai',
  calcMethod: 'dubai',
  madhab: 'shafi',
);

JamaahRule _offset(PrayerName p, int min) => JamaahRule(
  prayer: p,
  isFixed: false,
  offsetMin: min,
  validFrom: DateTime.utc(2020),
);

JamaahRule _fixed(PrayerName p, int h, int m, {DateTime? from}) => JamaahRule(
  prayer: p,
  isFixed: true,
  fixedMinutes: h * 60 + m,
  validFrom: from ?? DateTime.utc(2020),
);

void main() {
  final calc = PrayerTimesCalculator();
  // 14 Dec 2026, 08:00 in Dubai (UTC+4) = 04:00 UTC. A Monday.
  final clock = DateTime.utc(2026, 12, 14, 4);

  test('uses the mosque time zone, not the device one', () {
    final day = calc.forDay(_mosque, const [], clock: clock);
    expect(day.now.hour, 8);
    final fajr = day.slot(PrayerName.fajr).adhan;
    // Dubai Fajr in December is around 05:30.
    expect(fajr.hour, 5);
    expect(day.slots.map((s) => s.prayer), [
      PrayerName.fajr,
      PrayerName.dhuhr,
      PrayerName.asr,
      PrayerName.maghrib,
      PrayerName.isha,
    ]);
  });

  test("offset and fixed Jama'ah rules", () {
    final day = calc.forDay(_mosque, [
      _offset(PrayerName.fajr, 30),
      _fixed(PrayerName.dhuhr, 13, 30),
    ], clock: clock);
    final fajr = day.slot(PrayerName.fajr);
    expect(fajr.jamaah, fajr.adhan.add(const Duration(minutes: 30)));
    final dhuhr = day.slot(PrayerName.dhuhr);
    expect(dhuhr.jamaah!.hour, 13);
    expect(dhuhr.jamaah!.minute, 30);
    expect(day.slot(PrayerName.asr).jamaah, isNull);
  });

  test("fixed Jama'ah is never earlier than adhan", () {
    final day = calc.forDay(_mosque, [
      _fixed(PrayerName.fajr, 3, 0),
    ], clock: clock);
    final fajr = day.slot(PrayerName.fajr);
    expect(fajr.jamaah, fajr.adhan);
  });

  test('newest applicable rule wins', () {
    final day = calc.forDay(_mosque, [
      _fixed(PrayerName.isha, 20, 0),
      _fixed(PrayerName.isha, 20, 15, from: DateTime.utc(2026, 12, 1)),
      _fixed(PrayerName.isha, 21, 0, from: DateTime.utc(2027)),
    ], clock: clock);
    final isha = day.slot(PrayerName.isha).jamaah!;
    expect((isha.hour, isha.minute), (20, 15));
  });

  test("Friday shows Jumu'ah instead of Dhuhr, falling back to Dhuhr rule", () {
    // 18 Dec 2026 is a Friday.
    final friday = DateTime.utc(2026, 12, 18, 4);
    final day = calc.forDay(_mosque, [
      _fixed(PrayerName.dhuhr, 13, 30),
    ], clock: friday);
    expect(day.slots[1].prayer, PrayerName.jumuah);
    expect(day.slot(PrayerName.dhuhr).jamaah!.hour, 13);
  });

  test('after sunrise there is no current prayer and next is Dhuhr', () {
    final day = calc.forDay(_mosque, const [], clock: clock);
    expect(day.current, isNull);
    expect(day.next.prayer, PrayerName.dhuhr);
  });

  test("after Isha the next prayer is tomorrow's Fajr", () {
    final late = DateTime.utc(2026, 12, 14, 19, 30); // 23:30 Dubai
    final day = calc.forDay(_mosque, const [], clock: late);
    expect(day.current?.prayer, PrayerName.isha);
    expect(day.next.prayer, PrayerName.fajr);
    expect(day.next.adhan.day, 15);
    expect(day.untilNext.isNegative, isFalse);
  });
}
