import '../../data/models.dart';

/// Totals behind the committee's donations dashboard, for one calendar year.
///
/// Pure Dart so it can be tested without Supabase or Flutter.
class DonationStats {
  const DonationStats._({
    required this.year,
    required this.years,
    required this.monthly,
    required this.yearly,
    required this.total,
    required this.count,
    required this.previousTotal,
    required this.isYearToDate,
    required this.thisMonth,
    required this.byMethod,
    required this.byCampaign,
    required this.donations,
  });

  /// Builds the stats for [year]. [today] decides the year-to-date
  /// comparison and the "this month" figure.
  factory DonationStats.of(
    List<Donation> all, {
    required int year,
    required DateTime today,
  }) {
    final monthly = List<double>.filled(12, 0);
    final yearly = <int, double>{};
    final byMethod = <DonationMethod, double>{};
    final byCampaign = <String?, double>{};
    final inYear = <Donation>[];
    final isYearToDate = year == today.year;
    // Same point last year: up to and including today's month and day.
    final cutoff = DateTime(year - 1, today.month, today.day);
    var total = 0.0;
    var previous = 0.0;
    var thisMonth = 0.0;

    for (final d in all) {
      final y = d.donatedOn.year;
      yearly[y] = (yearly[y] ?? 0) + d.amount;
      if (y == year - 1 && (!isYearToDate || !d.donatedOn.isAfter(cutoff))) {
        previous += d.amount;
      }
      if (y != year) continue;
      inYear.add(d);
      total += d.amount;
      monthly[d.donatedOn.month - 1] += d.amount;
      byMethod[d.method] = (byMethod[d.method] ?? 0) + d.amount;
      byCampaign[d.campaignId] = (byCampaign[d.campaignId] ?? 0) + d.amount;
      if (isYearToDate && d.donatedOn.month == today.month) {
        thisMonth += d.amount;
      }
    }
    inYear.sort((a, b) => b.donatedOn.compareTo(a.donatedOn));

    final years = {...yearly.keys, today.year}.toList()..sort();
    return DonationStats._(
      year: year,
      years: years,
      monthly: monthly,
      yearly: {for (final y in years) y: yearly[y] ?? 0},
      total: total,
      count: inYear.length,
      previousTotal: previous,
      isYearToDate: isYearToDate,
      thisMonth: isYearToDate ? thisMonth : null,
      byMethod: _sorted(byMethod),
      byCampaign: _sorted(byCampaign),
      donations: inYear,
    );
  }

  final int year;

  /// Every year with donations, plus the current year, oldest first.
  final List<int> years;

  /// Totals for January to December of [year].
  final List<double> monthly;

  /// Totals per year for [years].
  final Map<int, double> yearly;
  final double total;
  final int count;

  /// Last year's total over the same period (year to date for the current year).
  final double previousTotal;

  /// Whether [year] is still running, so comparisons are year to date.
  final bool isYearToDate;

  /// Total for the current month, or null when [year] is not the current year.
  final double? thisMonth;

  /// Largest first.
  final Map<DonationMethod, double> byMethod;

  /// Largest first; a null key is the general fund (no campaign).
  final Map<String?, double> byCampaign;

  /// Donations in [year], newest first.
  final List<Donation> donations;

  double get average => count == 0 ? 0 : total / count;

  /// Change against [previousTotal] as a fraction (0.12 = +12%), or null
  /// when there is nothing to compare with.
  double? get change =>
      previousTotal == 0 ? null : (total - previousTotal) / previousTotal;

  /// Index (0 = January) of the month with the most donated, or null.
  int? get bestMonth {
    var best = -1;
    for (var i = 0; i < 12; i++) {
      if (monthly[i] > 0 && (best < 0 || monthly[i] > monthly[best])) best = i;
    }
    return best < 0 ? null : best;
  }

  static Map<K, double> _sorted<K>(Map<K, double> m) => Map.fromEntries(
    m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
  );
}
