import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mosque_art.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../home/home_widgets.dart';

class CampaignsScreen extends ConsumerWidget {
  const CampaignsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campaigns')),
      body: switch (ref.watch(campaignsProvider)) {
        AsyncData(:final value) when value.isEmpty => const MessageView(
          icon: Icons.volunteer_activism_outlined,
          title: 'No active campaigns',
        ),
        AsyncData(:final value) => ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: value.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => CampaignCard(campaign: value[i]),
        ),
        AsyncError(:final error) => MessageView.error(
          error,
          onRetry: () => ref.invalidate(campaignsProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class CampaignDetailScreen extends ConsumerWidget {
  const CampaignDetailScreen({required this.campaignId, super.key});

  final String campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: switch (ref.watch(campaignProvider(campaignId))) {
        AsyncData(:final value) => _Detail(campaign: value),
        AsyncError(:final error) => SafeArea(
          child: MessageView.error(
            error,
            onRetry: () => ref.invalidate(campaignProvider(campaignId)),
          ),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.campaign});

  final Campaign campaign;

  Future<void> _donate(BuildContext context) async {
    final url = campaign.donateUrl;
    if (url != null && campaign.bankDetails == null) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) => _DonateSheet(campaign: campaign),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = campaign;
    final daysLeft = c.endsAt?.difference(DateTime.now()).inDays;
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 250,
              pinned: true,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              flexibleSpace: FlexibleSpaceBar(
                background: MosqueImage(
                  url: c.imageUrl,
                  seed: c.mosque?.seed ?? 1,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.title,
                      style: t.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () => context.push('/mosque/${c.mosqueId}'),
                      child: InfoChip(
                        icon: Icons.mosque_outlined,
                        label: c.mosque?.name ?? '',
                      ),
                    ),
                    const SizedBox(height: 16),
                    RoundedCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CampaignProgress(campaign: c),
                          if (daysLeft != null) ...[
                            const SizedBox(height: 10),
                            InfoChip(
                              icon: Icons.hourglass_bottom,
                              label: daysLeft <= 0
                                  ? 'Ends today'
                                  : '$daysLeft days left',
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('The story', style: t.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      c.story ?? '',
                      style: t.bodyMedium?.copyWith(
                        height: 1.6,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Donations are made directly to the masjid. '
                      '${AppConfigText.noFees}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 24,
          child: SafeArea(
            child: PillButton(
              label: 'Donate',
              icon: Icons.volunteer_activism,
              expand: true,
              onPressed: () => _donate(context),
            ),
          ),
        ),
      ],
    );
  }
}

abstract final class AppConfigText {
  static const noFees = 'This app does not process or hold any payments.';
}

class _DonateSheet extends StatelessWidget {
  const _DonateSheet({required this.campaign});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Donate to ${campaign.mosque?.name ?? 'the masjid'}',
              style: t.titleMedium,
            ),
            const SizedBox(height: 14),
            if (campaign.donateUrl != null) ...[
              PillButton(
                label: 'Donate online',
                icon: Icons.open_in_new,
                expand: true,
                onPressed: () => launchUrl(
                  Uri.parse(campaign.donateUrl!),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (campaign.bankDetails != null) ...[
              Text('Bank transfer', style: t.titleSmall),
              const SizedBox(height: 8),
              RoundedCard(
                color: AppColors.surfaceMuted,
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        campaign.bankDetails!,
                        style: t.bodyMedium?.copyWith(height: 1.5),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy bank details',
                      icon: const Icon(Icons.copy, color: AppColors.primary),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: campaign.bankDetails!),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Bank details copied')),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Raised so far: ${money(campaign.raised, campaign.currency)}',
              style: t.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
