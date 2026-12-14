import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';

class AnnouncementTile extends StatelessWidget {
  const AnnouncementTile({required this.announcement, super.key});

  final Announcement announcement;

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    final t = Theme.of(context).textTheme;
    return RoundedCard(
      onTap: () => context.push('/mosque/${a.mosqueId}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: a.pinned ? const Color(0xFFFFF4D6) : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              a.pinned ? Icons.push_pin : Icons.campaign_outlined,
              size: 20,
              color: a.pinned ? const Color(0xFFB07D00) : AppColors.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.title,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (a.body != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    a.body!,
                    style: t.bodySmall?.copyWith(height: 1.45),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  '${a.mosque?.name ?? ''} · ${timeAgo(a.publishedAt)}',
                  style: t.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.textFaint,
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
