import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'donation_stats.dart';

const _monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthLong = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

String _full(double v, String currency) =>
    NumberFormat.currency(symbol: '$currency ', decimalDigits: 0).format(v);

/// Committee-only dashboard: what was donated per month and per year,
/// how it came in, and which campaigns it went to.
class DonationsDashboardScreen extends ConsumerStatefulWidget {
  const DonationsDashboardScreen({required this.mosqueId, super.key});

  final String mosqueId;

  @override
  ConsumerState<DonationsDashboardScreen> createState() =>
      _DonationsDashboardScreenState();
}

enum _Period { monthly, yearly }

class _DonationsDashboardScreenState
    extends ConsumerState<DonationsDashboardScreen> {
  int _year = DateTime.now().year;
  _Period _period = _Period.monthly;
  int? _selected;
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final mosque = ref.watch(mosqueProvider(widget.mosqueId)).value;
    final currency = mosque?.currency ?? 'USD';
    final donations = ref.watch(mosqueDonationsProvider(widget.mosqueId));
    final campaigns =
        ref.watch(mosqueCampaignsProvider(widget.mosqueId)).value ??
        const <Campaign>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Donations')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(campaigns, currency),
        icon: const Icon(Icons.add),
        label: const Text('Record donation'),
      ),
      body: switch (donations) {
        AsyncData(:final value) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () =>
              ref.refresh(mosqueDonationsProvider(widget.mosqueId).future),
          child: _buildBody(
            DonationStats.of(value, year: _year, today: DateTime.now()),
            currency,
            campaigns,
          ),
        ),
        AsyncError(:final error) => MessageView.error(
          error,
          onRetry: () =>
              ref.invalidate(mosqueDonationsProvider(widget.mosqueId)),
        ),
        _ => const LoadingView(),
      },
    );
  }

  Widget _buildBody(
    DonationStats s,
    String currency,
    List<Campaign> campaigns,
  ) {
    final t = Theme.of(context).textTheme;
    final campaignNames = {for (final c in campaigns) c.id: c.title};
    final recent = _showAll ? s.donations : s.donations.take(8).toList();
    final yearIndex = s.years.indexOf(_year);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous year',
              onPressed: yearIndex > 0
                  ? () => setState(() {
                      _year = s.years[yearIndex - 1];
                      _selected = null;
                    })
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text('$_year', style: t.titleLarge),
            IconButton(
              tooltip: 'Next year',
              onPressed: yearIndex >= 0 && yearIndex < s.years.length - 1
                  ? () => setState(() {
                      _year = s.years[yearIndex + 1];
                      _selected = null;
                    })
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
            const Spacer(),
            Text(
              'Recorded by the committee',
              style: t.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _KpiGrid(stats: s, currency: currency),
        const SizedBox(height: 16),
        _ChartCard(
          stats: s,
          currency: currency,
          period: _period,
          selected: _selected,
          onPeriod: (p) => setState(() {
            _period = p;
            _selected = null;
          }),
          onSelect: (i) =>
              setState(() => _selected = _selected == i ? null : i),
        ),
        const SizedBox(height: 16),
        _BreakdownCard(
          title: 'How it came in',
          total: s.total,
          currency: currency,
          rows: [for (final e in s.byMethod.entries) (e.key.label, e.value)],
        ),
        const SizedBox(height: 16),
        _BreakdownCard(
          title: 'Where it went',
          total: s.total,
          currency: currency,
          rows: [
            for (final e in s.byCampaign.entries)
              (
                e.key == null
                    ? 'General fund'
                    : campaignNames[e.key] ?? 'Ended campaign',
                e.value,
              ),
          ],
        ),
        const SizedBox(height: 22),
        SectionHeader(
          title: 'Donations in $_year',
          action: s.donations.length > 8
              ? (_showAll ? 'Show less' : 'Show all ${s.donations.length}')
              : null,
          onAction: () => setState(() => _showAll = !_showAll),
        ),
        const SizedBox(height: 8),
        if (s.donations.isEmpty)
          RoundedCard(
            child: Text(
              'No donations recorded for $_year yet. Tap "Record donation" '
              'to add the cash box count, a bank transfer or an online gift.',
              style: t.bodySmall,
            ),
          )
        else
          RoundedCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final (i, d) in recent.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 16),
                  _DonationTile(
                    donation: d,
                    currency: currency,
                    campaign: d.campaignId == null
                        ? null
                        : campaignNames[d.campaignId],
                    onDelete: () => _confirmDelete(d, currency),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _confirmDelete(Donation d, String currency) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this donation?'),
        content: Text(
          '${_full(d.amount, currency)} on '
          '${DateFormat('d MMM y').format(d.donatedOn)} will be removed'
          '${d.campaignId == null ? '' : ' and taken off its campaign total'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.live),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(repositoryProvider).deleteDonation(d.id);
      _refreshAfterChange();
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete. Try again.')),
      );
    }
  }

  void _refreshAfterChange() {
    ref
      ..invalidate(mosqueDonationsProvider(widget.mosqueId))
      ..invalidate(mosqueCampaignsProvider(widget.mosqueId))
      ..invalidate(campaignsProvider);
  }

  void _openForm(List<Campaign> campaigns, String currency) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: _DonationForm(
            mosqueId: widget.mosqueId,
            currency: currency,
            campaigns: campaigns,
            onSaved: _refreshAfterChange,
          ),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.stats, required this.currency});

  final DonationStats stats;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final change = s.change;
    final now = DateTime.now();
    final best = s.bestMonth;
    final tiles = [
      _Kpi(
        label: s.isYearToDate ? 'Total so far in ${s.year}' : 'Total ${s.year}',
        value: money(s.total, currency),
        note: change == null
            ? 'Nothing to compare with ${s.year - 1}'
            : '${change >= 0 ? '+' : ''}${(change * 100).round()}% vs '
                  '${s.isYearToDate ? 'same time ' : ''}${s.year - 1}',
        noteColor: change == null
            ? AppColors.textMuted
            : (change >= 0 ? AppColors.primary : AppColors.live),
        highlight: true,
      ),
      if (s.thisMonth != null)
        _Kpi(
          label: _monthLong[now.month - 1],
          value: money(s.thisMonth!, currency),
          note: 'This month',
        )
      else
        _Kpi(
          label: 'Best month',
          value: best == null ? '—' : _monthLong[best],
          note: best == null
              ? 'No donations'
              : money(s.monthly[best], currency),
        ),
      _Kpi(
        label: 'Donations',
        value: NumberFormat.decimalPattern().format(s.count),
        note: 'Recorded in ${s.year}',
      ),
      _Kpi(
        label: 'Average gift',
        value: money(s.average, currency),
        note: 'Per donation',
      ),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.55,
      children: tiles,
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.label,
    required this.value,
    required this.note,
    this.noteColor = AppColors.textMuted,
    this.highlight = false,
  });

  final String label;
  final String value;
  final String note;
  final Color noteColor;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final fg = highlight ? Colors.white : AppColors.text;
    return RoundedCard(
      color: highlight ? AppColors.primary : AppColors.surface,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall?.copyWith(
              color: highlight ? Colors.white70 : AppColors.textMuted,
            ),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: t.headlineSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.labelSmall?.copyWith(
              color: highlight ? Colors.white : noteColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.stats,
    required this.currency,
    required this.period,
    required this.selected,
    required this.onPeriod,
    required this.onSelect,
  });

  final DonationStats stats;
  final String currency;
  final _Period period;
  final int? selected;
  final ValueChanged<_Period> onPeriod;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final monthly = period == _Period.monthly;
    final years = stats.years;
    final values = monthly
        ? stats.monthly
        : [for (final y in years) stats.yearly[y] ?? 0];
    final labels = monthly ? _monthShort : [for (final y in years) '$y'];
    final highlightIndex = monthly ? null : years.indexOf(stats.year);
    final sel = selected;

    final String caption;
    if (sel != null && sel < values.length) {
      final name = monthly
          ? '${_monthLong[sel]} ${stats.year}'
          : '${years[sel]}';
      final share = monthly && stats.total > 0
          ? ' · ${(values[sel] / stats.total * 100).round()}% of the year'
          : '';
      caption = '$name: ${_full(values[sel], currency)}$share';
    } else {
      caption = 'Tap a bar to see its total';
    }

    return RoundedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  monthly ? 'Donated per month' : 'Donated per year',
                  style: t.titleMedium,
                ),
              ),
              _PeriodToggle(value: period, onChanged: onPeriod),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: t.bodySmall?.copyWith(
              color: sel == null ? AppColors.textMuted : AppColors.primary,
              fontWeight: sel == null ? FontWeight.w400 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          _BarChart(
            values: values,
            labels: labels,
            selected: sel,
            emphasis: highlightIndex,
            currency: currency,
            onSelect: onSelect,
          ),
        ],
      ),
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({required this.value, required this.onChanged});

  final _Period value;
  final ValueChanged<_Period> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(_Period p, String label) {
      final on = value == p;
      return GestureDetector(
        onTap: () => onChanged(p),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: on ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: on ? Colors.white : AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          chip(_Period.monthly, 'Monthly'),
          chip(_Period.yearly, 'Yearly'),
        ],
      ),
    );
  }
}

/// Simple tappable bar chart with two gridlines and compact axis labels.
class _BarChart extends StatelessWidget {
  const _BarChart({
    required this.values,
    required this.labels,
    required this.selected,
    required this.currency,
    required this.onSelect,
    this.emphasis,
  });

  final List<double> values;
  final List<String> labels;
  final int? selected;
  final int? emphasis;
  final String currency;
  final ValueChanged<int> onSelect;

  static const _height = 170.0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final top = _niceCeiling(values.fold<double>(0, math.max));
    final axis = t.labelSmall?.copyWith(color: AppColors.textFaint);

    return SizedBox(
      height: _height + 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            height: _height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: -6,
                  left: 0,
                  child: Text(_compact(top), style: axis),
                ),
                Positioned(
                  top: _height / 2 - 6,
                  left: 0,
                  child: Text(_compact(top / 2), style: axis),
                ),
                Positioned(bottom: -6, left: 0, child: Text('0', style: axis)),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                for (final f in [0.0, 0.5, 1.0])
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _height * f,
                    child: Container(height: 1, color: AppColors.divider),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < values.length; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelect(i),
                          child: Semantics(
                            button: true,
                            label:
                                '${labels[i]}: ${_full(values[i], currency)}',
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Center(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeOut,
                                    width: values.length > 6 ? 16 : 44,
                                    height: top == 0
                                        ? 0
                                        : math.max(
                                            values[i] > 0 ? 3 : 0,
                                            _height * values[i] / top,
                                          ),
                                    decoration: BoxDecoration(
                                      color: _barColor(i),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(5),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  labels[i],
                                  maxLines: 1,
                                  style: t.labelSmall?.copyWith(
                                    fontSize: 10,
                                    color: i == selected
                                        ? AppColors.primary
                                        : AppColors.textMuted,
                                    fontWeight: i == selected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _barColor(int i) {
    if (selected == i) return AppColors.primaryDark;
    if (selected == null && (emphasis == null || emphasis == i)) {
      return AppColors.primary;
    }
    return AppColors.primary.withValues(alpha: 0.35);
  }

  String _compact(double v) =>
      NumberFormat.compact().format(v).replaceAll(' ', '');

  static double _niceCeiling(double v) {
    if (v <= 0) return 0;
    final p = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    for (final m in [1, 2, 2.5, 5, 10]) {
      if (v <= m * p) return m * p;
    }
    return 10 * p;
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.title,
    required this.total,
    required this.currency,
    required this.rows,
  });

  final String title;
  final double total;
  final String currency;
  final List<(String, double)> rows;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return RoundedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleMedium),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            Text('Nothing recorded yet', style: t.bodySmall)
          else
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyMedium,
                          ),
                        ),
                        Text(
                          _full(value, currency),
                          style: t.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(
                          width: 46,
                          child: Text(
                            '${total == 0 ? 0 : (value / total * 100).round()}%',
                            textAlign: TextAlign.right,
                            style: t.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: total == 0 ? 0 : value / total,
                        minHeight: 6,
                        color: AppColors.primary,
                        backgroundColor: AppColors.primarySoft,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _DonationTile extends StatelessWidget {
  const _DonationTile({
    required this.donation,
    required this.currency,
    required this.campaign,
    required this.onDelete,
  });

  final Donation donation;
  final String currency;
  final String? campaign;
  final VoidCallback onDelete;

  IconData get _icon => switch (donation.method) {
    DonationMethod.cash => Icons.payments_outlined,
    DonationMethod.bankTransfer => Icons.account_balance_outlined,
    DonationMethod.online => Icons.language,
    DonationMethod.card => Icons.credit_card,
    DonationMethod.other => Icons.volunteer_activism_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final d = donation;
    final who = d.donorName?.trim().isNotEmpty ?? false
        ? d.donorName!
        : 'Anonymous';
    final details = [
      DateFormat('d MMM').format(d.donatedOn),
      d.method.label,
      campaign ?? 'General fund',
    ].join(' · ');
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      leading: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(_icon, color: AppColors.primary, size: 20),
      ),
      title: Text(
        who,
        style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        details,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: t.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _full(d.amount, currency),
            style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          IconButton(
            tooltip: 'Delete donation',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 20),
            color: AppColors.textFaint,
          ),
        ],
      ),
    );
  }
}

class _DonationForm extends ConsumerStatefulWidget {
  const _DonationForm({
    required this.mosqueId,
    required this.currency,
    required this.campaigns,
    required this.onSaved,
  });

  final String mosqueId;
  final String currency;
  final List<Campaign> campaigns;
  final VoidCallback onSaved;

  @override
  ConsumerState<_DonationForm> createState() => _DonationFormState();
}

class _DonationFormState extends ConsumerState<_DonationForm> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _donor = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  DonationMethod _method = DonationMethod.cash;
  String? _campaignId;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _donor.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(repositoryProvider)
          .addDonation(
            mosqueId: widget.mosqueId,
            amount: double.parse(_amount.text.trim().replaceAll(',', '')),
            donatedOn: _date,
            method: _method,
            campaignId: _campaignId,
            donorName: _donor.text.trim().isEmpty ? null : _donor.text.trim(),
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      widget.onSaved();
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Donation recorded')));
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save. Check the details and try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final active = widget.campaigns.where((c) => c.status == 'active').toList();
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Record a donation', style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            'For money already received: the cash box, a bank transfer, '
            'an online or card payment.',
            style: t.bodySmall,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '${widget.currency} ',
            ),
            validator: (v) {
              final n = double.tryParse((v ?? '').trim().replaceAll(',', ''));
              if (n == null || n <= 0) return 'Enter an amount above 0';
              return null;
            },
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Date received',
                suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
              ),
              child: Text(DateFormat('EEE, d MMM y').format(_date)),
            ),
          ),
          const SizedBox(height: 14),
          Text('How it came in', style: t.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in DonationMethod.values)
                ChoiceChip(
                  label: Text(m.label),
                  selected: _method == m,
                  selectedColor: AppColors.primarySoft,
                  onSelected: (_) => setState(() => _method = m),
                ),
            ],
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String?>(
            initialValue: _campaignId,
            decoration: const InputDecoration(labelText: 'Goes to'),
            items: [
              const DropdownMenuItem(child: Text('General fund')),
              for (final c in active)
                DropdownMenuItem(value: c.id, child: Text(c.title)),
            ],
            onChanged: (v) => setState(() => _campaignId = v),
          ),
          if (_campaignId != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                "Adds to the campaign's raised amount automatically.",
                style: t.bodySmall?.copyWith(color: AppColors.primary),
              ),
            ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _donor,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Donor name (optional)',
              hintText: 'Leave empty for anonymous',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _note,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'e.g. Friday collection box',
            ),
          ),
          const SizedBox(height: 20),
          PillButton(
            label: 'Save donation',
            expand: true,
            loading: _busy,
            onPressed: _busy ? null : _save,
          ),
        ],
      ),
    );
  }
}
