import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../data/care_repository.dart';
import '../../data/models.dart';

/// Header bell with an unread badge; opens the in-app notification list (TRD §8).
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, required this.members});

  final List<Member> members;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(notificationsProvider).value ?? const <AppNotification>[];
    final unread = all.where((n) => n.readAt == null).length;
    return Badge(
      isLabelVisible: unread > 0,
      label: Text('$unread'),
      backgroundColor: AppColors.dangerSolid,
      child: Container(
        width: AppSize.buttonInline,
        height: AppSize.buttonInline,
        decoration: BoxDecoration(color: AppColors.headerButton, borderRadius: BorderRadius.circular(AppRadius.inner)),
        child: IconButton(
          onPressed: () => _open(context, ref, all),
          tooltip: S.notifications,
          icon: const Icon(Icons.notifications_none, color: AppColors.onPrimary),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref, List<AppNotification> all) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(AppSpacing.gutter),
          children: [
            Text(S.notifications, style: AppText.heading),
            const SizedBox(height: AppSpacing.md),
            if (all.isEmpty) Text(S.noNotifications, style: AppText.bodyRegular),
            for (final n in all.take(30))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_icon(n.type), color: n.readAt == null ? AppColors.primaryText : AppColors.inkMuted),
                title: Text(_text(n), style: n.readAt == null ? AppText.body : AppText.bodyRegular),
                subtitle: Text(S.relativeDayTime(n.createdAt, DateTime.now()), style: AppText.meta),
                onTap: _target(n) == null
                    ? null
                    : () {
                        Navigator.pop(sheet);
                        context.push(_target(n)!);
                      },
              ),
          ],
        ),
      ),
    );
    await ref.read(careRepositoryProvider).markNotificationsRead();
  }

  IconData _icon(String type) => switch (type) {
        'missed_dose' => Icons.medication_outlined,
        'deadline' => Icons.event_outlined,
        'handoff' => Icons.swap_horiz,
        _ => Icons.favorite_border,
      };

  String _text(AppNotification n) {
    final p = n.payload;
    return switch (n.type) {
      'task_claimed' => S.notifClaimed(
          members.where((m) => m.id == p['assignee_id']).firstOrNull?.name ?? '—', p['title'] as String? ?? ''),
      'deadline' => S.notifDeadline(p['title'] as String? ?? '', p['days'] as int? ?? 0),
      'handoff' => S.notifHandoff,
      'missed_dose' => S.notifMissedDose(
          p['scheduled_at'] == null ? '' : S.hhmm(DateTime.parse(p['scheduled_at']! as String).toLocal()),
          p['medication'] as String? ?? ''),
      _ => n.type,
    };
  }

  String? _target(AppNotification n) => switch (n.type) {
        'handoff' when n.payload['handoff_id'] != null => Routes.handoff(n.payload['handoff_id']! as String),
        'task_claimed' || 'deadline' when n.payload['task_id'] != null => Routes.task(n.payload['task_id']! as String),
        'missed_dose' => Routes.medications,
        _ => null,
      };
}
