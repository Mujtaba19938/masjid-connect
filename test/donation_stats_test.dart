import 'package:flutter_test/flutter_test.dart';
import 'package:mosque_app/data/models.dart';
import 'package:mosque_app/features/donations/donation_stats.dart';

Donation _d(
  String date,
  double amount, {
  DonationMethod method = DonationMethod.cash,
  String? campaign,
}) => Donation(
  id: '$date-$amount',
  mosqueId: 'm1',
  amount: amount,
  donatedOn: DateTime.parse(date),
  method: method,
  campaignId: campaign,
);

void main() {
  final today = DateTime(2026, 3, 15);
  final all = [
    _d('2025-01-10', 100),
    _d('2025-03-15', 50), // last year, on the cutoff day: counts
    _d('2025-03-16', 999), // last year, after the cutoff: not year to date
    _d('2025-11-01', 400),
    _d('2026-01-05', 200, method: DonationMethod.online),
    _d('2026-03-01', 30, campaign: 'roof'),
    _d('2026-03-14', 70, method: DonationMethod.bankTransfer),
  ];

  test('monthly and yearly totals', () {
    final s = DonationStats.of(all, year: 2026, today: today);
    expect(s.total, 300);
    expect(s.count, 3);
    expect(s.monthly[0], 200);
    expect(s.monthly[2], 100);
    expect(s.monthly[1], 0);
    expect(s.yearly, {2025: 1549, 2026: 300});
    expect(s.years, [2025, 2026]);
    expect(s.average, 100);
    expect(s.bestMonth, 0);
  });

  test('current year compares with last year to the same date', () {
    final s = DonationStats.of(all, year: 2026, today: today);
    expect(s.isYearToDate, isTrue);
    expect(s.previousTotal, 150);
    expect(s.change, closeTo(1.0, 1e-9));
    expect(s.thisMonth, 100);
  });

  test('a past year compares whole years and has no current month', () {
    final s = DonationStats.of(all, year: 2025, today: today);
    expect(s.total, 1549);
    expect(s.previousTotal, 0);
    expect(s.change, isNull);
    expect(s.thisMonth, isNull);
    expect(s.donations.first.donatedOn, DateTime(2025, 11));
  });

  test('breakdowns are sorted largest first', () {
    final s = DonationStats.of(all, year: 2026, today: today);
    expect(s.byMethod.keys.first, DonationMethod.online);
    expect(s.byMethod[DonationMethod.cash], 30);
    expect(s.byCampaign, {null: 270, 'roof': 30});
  });

  test('no donations at all', () {
    final s = DonationStats.of(const [], year: 2026, today: today);
    expect(s.total, 0);
    expect(s.average, 0);
    expect(s.bestMonth, isNull);
    expect(s.years, [2026]);
  });

  test('method database values round-trip', () {
    for (final m in DonationMethod.values) {
      expect(DonationMethod.fromDb(m.dbValue), m);
    }
  });
}
