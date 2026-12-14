import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mosque_art.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Lists the mosques this user administers.
class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Masjid admin')),
      body: switch (ref.watch(adminMosquesProvider)) {
        AsyncData(:final value) when value.isEmpty => MessageView(
          icon: Icons.admin_panel_settings_outlined,
          title: 'No masjid to manage yet',
          message: 'Register your masjid to start posting times and events.',
          actionLabel: 'Register a masjid',
          onAction: () => context.push('/admin/register'),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (final m in value) ...[
              RoundedCard(
                onTap: () => context.push('/admin/${m.id}'),
                child: Row(
                  children: [
                    MosqueAvatar(seed: m.seed, url: m.logoUrl, size: 54),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.name, style: t.titleSmall),
                          Text(
                            m.status == 'approved'
                                ? 'Live in the app'
                                : 'Awaiting approval',
                            style: t.bodySmall?.copyWith(
                              color: m.status == 'approved'
                                  ? AppColors.primary
                                  : const Color(0xFFB07D00),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextButton.icon(
              onPressed: () => context.push('/admin/register'),
              icon: const Icon(Icons.add),
              label: const Text('Register another masjid'),
            ),
          ],
        ),
        AsyncError(:final error) => MessageView.error(
          error,
          onRetry: () => ref.invalidate(adminMosquesProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

/// Dashboard for one mosque: quick actions as cards.
class AdminMosqueScreen extends ConsumerWidget {
  const AdminMosqueScreen({required this.mosqueId, super.key});

  final String mosqueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mosque = ref.watch(mosqueProvider(mosqueId));
    return Scaffold(
      appBar: AppBar(title: Text(mosque.value?.name ?? 'Manage masjid')),
      body: switch (mosque) {
        AsyncData(:final value) => _Dashboard(mosque: value),
        AsyncError(:final error) => MessageView.error(error),
        _ => const LoadingView(),
      },
    );
  }
}

class _Dashboard extends ConsumerWidget {
  const _Dashboard({required this.mosque});

  final Mosque mosque;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = [
      (
        Icons.access_time,
        "Jama'ah times",
        () => _openSheet(context, _JamaahForm(mosque: mosque)),
      ),
      (
        Icons.campaign_outlined,
        'Announcement',
        () => _openSheet(context, _AnnouncementForm(mosque: mosque)),
      ),
      (
        Icons.event_outlined,
        'New event',
        () => _openSheet(context, _EventForm(mosque: mosque)),
      ),
      (
        Icons.photo_library_outlined,
        'Feed post',
        () => _openSheet(context, _PostForm(mosque: mosque)),
      ),
      (
        Icons.volunteer_activism_outlined,
        'Campaign',
        () => _openSheet(context, _CampaignForm(mosque: mosque)),
      ),
      (
        Icons.insights_outlined,
        'Donations',
        () => context.push('/admin/${mosque.id}/donations'),
      ),
      (
        Icons.visibility_outlined,
        'View page',
        () => context.push('/mosque/${mosque.id}'),
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (mosque.status != 'approved')
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: RoundedCard(
              color: const Color(0xFFFFF8E5),
              child: Text(
                'Your masjid is awaiting approval. You can prepare content now; '
                'it becomes visible once approved.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        RoundedCard(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.primary,
            title: const Text('Live now'),
            subtitle: const Text('Shows a red Live badge on your masjid'),
            value: mosque.isLive,
            onChanged: (v) async {
              await ref.read(repositoryProvider).updateMosque(mosque.id, {
                'is_live': v,
              });
              ref
                ..invalidate(mosqueProvider(mosque.id))
                ..invalidate(mosqueSearchProvider);
            },
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.35,
          children: [
            for (final (icon, label, onTap) in actions)
              RoundedCard(
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: AppColors.primary),
                    ),
                    const Spacer(),
                    Text(label, style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _openSheet(BuildContext context, Widget form) {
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
          child: form,
        ),
      ),
    );
  }
}

/// Shared save/validate scaffolding for admin forms.
mixin _FormSave<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final formKey = GlobalKey<FormState>();
  bool busy = false;

  Future<void> save(Future<void> Function() action, String done) async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() => busy = true);
    try {
      await action();
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save. Check the details and try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

String? _required(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Required' : null;

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    this.validator,
    this.lines = 1,
    this.keyboard,
  });

  final TextEditingController controller;
  final String hint;
  final String? Function(String?)? validator;
  final int lines;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      validator: validator,
      minLines: lines,
      maxLines: lines,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: hint),
    ),
  );
}

class _AnnouncementForm extends ConsumerStatefulWidget {
  const _AnnouncementForm({required this.mosque});
  final Mosque mosque;

  @override
  ConsumerState<_AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends ConsumerState<_AnnouncementForm>
    with _FormSave {
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _pinned = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'New announcement',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _Field(controller: _title, hint: 'Title', validator: _required),
          _Field(controller: _body, hint: 'Message', lines: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.primary,
            title: const Text('Pin to top'),
            value: _pinned,
            onChanged: (v) => setState(() => _pinned = v),
          ),
          const SizedBox(height: 8),
          PillButton(
            label: 'Publish',
            expand: true,
            loading: busy,
            onPressed: () => save(() async {
              await ref.read(repositoryProvider).createAnnouncement({
                'mosque_id': widget.mosque.id,
                'title': _title.text.trim(),
                'body': _body.text.trim(),
                'pinned': _pinned,
              });
              ref
                ..invalidate(announcementsProvider)
                ..invalidate(mosqueAnnouncementsProvider(widget.mosque.id));
            }, 'Announcement published'),
          ),
        ],
      ),
    );
  }
}

class _PostForm extends ConsumerStatefulWidget {
  const _PostForm({required this.mosque});
  final Mosque mosque;

  @override
  ConsumerState<_PostForm> createState() => _PostFormState();
}

class _PostFormState extends ConsumerState<_PostForm> with _FormSave {
  final _caption = TextEditingController();
  final _author = TextEditingController();
  final _photos = TextEditingController();

  @override
  void dispose() {
    _caption.dispose();
    _author.dispose();
    _photos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New feed post', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _Field(
            controller: _author,
            hint: 'Posted by (e.g. Imam Yusuf)',
            validator: _required,
          ),
          _Field(
            controller: _caption,
            hint: 'What did you add? (e.g. Community Iftar)',
            validator: _required,
          ),
          _Field(
            controller: _photos,
            hint: 'Photo links, one per line (optional)',
            lines: 3,
            keyboard: TextInputType.url,
          ),
          PillButton(
            label: 'Post',
            expand: true,
            loading: busy,
            onPressed: () => save(() async {
              final urls = _photos.text
                  .split('\n')
                  .map((s) => s.trim())
                  .where((s) => s.startsWith('https://'))
                  .toList();
              await ref.read(repositoryProvider).createPost({
                'mosque_id': widget.mosque.id,
                'author_id': ref.read(repositoryProvider).userId,
                'author_name': _author.text.trim(),
                'caption': _caption.text.trim(),
                'media_urls': urls,
                'location_label': widget.mosque.area ?? widget.mosque.city,
              });
              ref
                ..invalidate(homePostsProvider)
                ..invalidate(mosquePostsProvider(widget.mosque.id));
            }, 'Posted'),
          ),
        ],
      ),
    );
  }
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({required this.mosque});
  final Mosque mosque;

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm> with _FormSave {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _location = TextEditingController(text: 'Main prayer hall');
  DateTime _start = DateTime.now().add(const Duration(days: 1));
  String _category = 'class';
  String? _repeat;
  bool _volunteers = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: _start,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
    );
    if (time == null) return;
    setState(
      () => _start = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New event', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _Field(controller: _title, hint: 'Title', validator: _required),
          _Field(controller: _desc, hint: 'Description', lines: 3),
          _Field(controller: _location, hint: 'Location'),
          RoundedCard(
            onTap: _pickDate,
            child: InfoChip(
              icon: Icons.calendar_today,
              label: dateTimeLabel(_start),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: const [
              DropdownMenuItem(value: 'class', child: Text('Class / Halaqa')),
              DropdownMenuItem(value: 'youth', child: Text('Youth')),
              DropdownMenuItem(value: 'family', child: Text('Family')),
              DropdownMenuItem(value: 'sisters', child: Text('Sisters')),
              DropdownMenuItem(value: 'volunteer', child: Text('Volunteering')),
              DropdownMenuItem(value: 'general', child: Text('General')),
            ],
            onChanged: (v) => setState(() => _category = v ?? 'general'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _repeat,
            decoration: const InputDecoration(labelText: 'Repeats'),
            items: const [
              DropdownMenuItem(value: null, child: Text('One-off')),
              DropdownMenuItem(value: 'FREQ=WEEKLY', child: Text('Weekly')),
              DropdownMenuItem(value: 'FREQ=MONTHLY', child: Text('Monthly')),
            ],
            onChanged: (v) => setState(() => _repeat = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.primary,
            title: const Text('Needs volunteers'),
            value: _volunteers,
            onChanged: (v) => setState(() => _volunteers = v),
          ),
          PillButton(
            label: 'Create event',
            expand: true,
            loading: busy,
            onPressed: () => save(() async {
              await ref.read(repositoryProvider).createEvent({
                'mosque_id': widget.mosque.id,
                'title': _title.text.trim(),
                'description': _desc.text.trim(),
                'location': _location.text.trim(),
                'category': _category,
                'start_at': _start.toUtc().toIso8601String(),
                'end_at': _start
                    .add(const Duration(minutes: 90))
                    .toUtc()
                    .toIso8601String(),
                'recurrence_rule': _repeat,
                'needs_volunteers': _volunteers,
              });
              ref
                ..invalidate(upcomingEventsProvider)
                ..invalidate(mosqueEventsProvider(widget.mosque.id));
            }, 'Event created'),
          ),
        ],
      ),
    );
  }
}

class _CampaignForm extends ConsumerStatefulWidget {
  const _CampaignForm({required this.mosque});
  final Mosque mosque;

  @override
  ConsumerState<_CampaignForm> createState() => _CampaignFormState();
}

class _CampaignFormState extends ConsumerState<_CampaignForm> with _FormSave {
  final _title = TextEditingController();
  final _story = TextEditingController();
  final _goal = TextEditingController();
  final _currency = TextEditingController(text: 'AED');
  final _url = TextEditingController();
  final _bank = TextEditingController();

  @override
  void dispose() {
    for (final c in [_title, _story, _goal, _currency, _url, _bank]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New campaign', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _Field(controller: _title, hint: 'Title', validator: _required),
          _Field(
            controller: _story,
            hint: 'Why are you raising funds?',
            lines: 3,
          ),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _Field(
                  controller: _goal,
                  hint: 'Goal amount',
                  keyboard: TextInputType.number,
                  validator: (v) => (double.tryParse(v ?? '') ?? 0) > 0
                      ? null
                      : 'Enter an amount',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Field(controller: _currency, hint: 'Currency'),
              ),
            ],
          ),
          _Field(
            controller: _url,
            hint: 'Donation page link (https://…)',
            keyboard: TextInputType.url,
            validator: (v) =>
                (v == null || v.isEmpty || v.startsWith('https://'))
                ? null
                : 'Must start with https://',
          ),
          _Field(controller: _bank, hint: 'Bank details (optional)', lines: 2),
          PillButton(
            label: 'Launch campaign',
            expand: true,
            loading: busy,
            onPressed: () => save(() async {
              await ref.read(repositoryProvider).createCampaign({
                'mosque_id': widget.mosque.id,
                'title': _title.text.trim(),
                'story': _story.text.trim(),
                'goal_amount': double.parse(_goal.text),
                'currency': _currency.text.trim().toUpperCase(),
                'donate_url': _url.text.trim().isEmpty
                    ? null
                    : _url.text.trim(),
                'bank_details': _bank.text.trim().isEmpty
                    ? null
                    : _bank.text.trim(),
              });
              ref
                ..invalidate(campaignsProvider)
                ..invalidate(mosqueCampaignsProvider(widget.mosque.id));
            }, 'Campaign launched'),
          ),
          const SizedBox(height: 18),
          _RaisedUpdater(mosque: widget.mosque),
        ],
      ),
    );
  }
}

/// Lets admins update the "raised so far" figure of existing campaigns.
class _RaisedUpdater extends ConsumerWidget {
  const _RaisedUpdater({required this.mosque});
  final Mosque mosque;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaigns =
        ref.watch(mosqueCampaignsProvider(mosque.id)).value ?? const [];
    if (campaigns.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Update amount raised',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final c in campaigns)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(c.title),
            subtitle: Text(
              '${money(c.raised, c.currency)} of ${money(c.goal, c.currency)}',
            ),
            trailing: const Icon(Icons.edit_outlined, color: AppColors.primary),
            onTap: () async {
              final ctl = TextEditingController(
                text: c.raised.toStringAsFixed(0),
              );
              final value = await showDialog<double>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(c.title),
                  content: TextField(
                    controller: ctl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Raised (${c.currency})',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(context, double.tryParse(ctl.text)),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              );
              ctl.dispose();
              if (value == null || value < 0) return;
              await ref
                  .read(repositoryProvider)
                  .updateCampaignRaised(c.id, value);
              ref
                ..invalidate(mosqueCampaignsProvider(mosque.id))
                ..invalidate(campaignsProvider)
                ..invalidate(campaignProvider(c.id));
            },
          ),
      ],
    );
  }
}

class _JamaahForm extends ConsumerStatefulWidget {
  const _JamaahForm({required this.mosque});
  final Mosque mosque;

  @override
  ConsumerState<_JamaahForm> createState() => _JamaahFormState();
}

class _JamaahFormState extends ConsumerState<_JamaahForm> with _FormSave {
  PrayerName _prayer = PrayerName.fajr;
  bool _fixed = false;
  TimeOfDay _time = const TimeOfDay(hour: 13, minute: 30);
  final _offset = TextEditingController(text: '15');

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Jama'ah times", style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Changes apply from today. Adhan times are calculated automatically.',
            style: t.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in PrayerName.values)
                PillButton(
                  label: p.label,
                  dense: true,
                  style: p == _prayer ? PillStyle.filled : PillStyle.soft,
                  onPressed: () => setState(() => _prayer = p),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('After adhan')),
              ButtonSegment(value: true, label: Text('Fixed time')),
            ],
            selected: {_fixed},
            onSelectionChanged: (s) => setState(() => _fixed = s.first),
          ),
          const SizedBox(height: 16),
          if (_fixed)
            RoundedCard(
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: _time,
                );
                if (picked != null) setState(() => _time = picked);
              },
              child: InfoChip(
                icon: Icons.schedule,
                label: _time.format(context),
              ),
            )
          else
            _Field(
              controller: _offset,
              hint: 'Minutes after adhan',
              keyboard: TextInputType.number,
              validator: (v) {
                final n = int.tryParse(v ?? '');
                return n != null && n >= 0 && n <= 120 ? null : '0–120 minutes';
              },
            ),
          const SizedBox(height: 16),
          PillButton(
            label: 'Save ${_prayer.label} time',
            expand: true,
            loading: busy,
            onPressed: () => save(() async {
              await ref
                  .read(repositoryProvider)
                  .saveJamaahRule(
                    mosqueId: widget.mosque.id,
                    prayer: _prayer,
                    fixed: _fixed,
                    fixedMinutes: _time.hour * 60 + _time.minute,
                    offsetMin: int.tryParse(_offset.text),
                  );
              ref.invalidate(jamaahRulesProvider(widget.mosque.id));
            }, "${_prayer.label} Jama'ah updated"),
          ),
        ],
      ),
    );
  }
}

/// Register a new masjid (goes to platform approval).
class RegisterMosqueScreen extends ConsumerStatefulWidget {
  const RegisterMosqueScreen({super.key});

  @override
  ConsumerState<RegisterMosqueScreen> createState() =>
      _RegisterMosqueScreenState();
}

class _RegisterMosqueScreenState extends ConsumerState<RegisterMosqueScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _area = TextEditingController();
  final _city = TextEditingController();
  final _country = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _tz = TextEditingController(text: 'Asia/Dubai');
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _address,
      _area,
      _city,
      _country,
      _lat,
      _lng,
      _tz,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _coord(String? v, double max) {
    final d = double.tryParse(v ?? '');
    return d != null && d.abs() <= max ? null : 'Invalid';
  }

  Future<void> _submit() async {
    if (ref.read(currentUserProvider) == null) {
      context.push('/login');
      return;
    }
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final slug =
        '${_name.text.trim().toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}'
        '-${DateTime.now().millisecondsSinceEpoch % 100000}';
    try {
      await ref.read(repositoryProvider).registerMosque({
        'name': _name.text.trim(),
        'slug': slug,
        'address': _address.text.trim(),
        'area': _area.text.trim(),
        'city': _city.text.trim(),
        'country': _country.text.trim(),
        'lat': double.parse(_lat.text),
        'lng': double.parse(_lng.text),
        'timezone': _tz.text.trim(),
      });
      ref.invalidate(adminMosquesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Submitted — we will review your masjid shortly.'),
        ),
      );
      context.pushReplacement('/admin');
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register your masjid')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Imams and committee members can register their masjid. '
              'After approval you can post Jama\'ah times, events and campaigns.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _Field(
              controller: _name,
              hint: 'Masjid name',
              validator: _required,
            ),
            _Field(controller: _address, hint: 'Street address'),
            _Field(controller: _area, hint: 'Area / neighbourhood'),
            _Field(controller: _city, hint: 'City', validator: _required),
            _Field(controller: _country, hint: 'Country', validator: _required),
            Row(
              children: [
                Expanded(
                  child: _Field(
                    controller: _lat,
                    hint: 'Latitude',
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    validator: (v) => _coord(v, 90),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Field(
                    controller: _lng,
                    hint: 'Longitude',
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    validator: (v) => _coord(v, 180),
                  ),
                ),
              ],
            ),
            _Field(
              controller: _tz,
              hint: 'Time zone (e.g. Asia/Dubai)',
              validator: _required,
            ),
            const SizedBox(height: 8),
            PillButton(
              label: 'Submit for approval',
              expand: true,
              loading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
