import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/care_repository.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// Takvim tab (FR-17): appointments, report deadlines and tasks for the next 30 days,
/// grouped by day, using the medications screen's time-row pattern (DESIGN.md Ek E).
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  static const _horizon = Duration(days: 30);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(membershipProvider).value;
    if (m == null) return const AsyncStateView.loading();
    final rid = m.recipient.id;
    final tasks = ref.watch(tasksProvider(rid));
    final members = ref.watch(membersProvider(rid)).value ?? const <Member>[];
    ref.watch(todayProvider);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming = (tasks.value ?? const <CareTask>[])
        .where((t) => t.isPending && t.dueAt != null && !t.dueAt!.isBefore(today) && t.dueAt!.isBefore(today.add(_horizon)))
        .toList()
      ..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
    final byDay = <DateTime, List<CareTask>>{};
    for (final t in upcoming) {
      byDay.putIfAbsent(DateTime(t.dueAt!.year, t.dueAt!.month, t.dueAt!.day), () => []).add(t);
    }

    String typeLabel(TaskType t) => switch (t) {
          TaskType.appointment => S.typeAppointment,
          TaskType.reportDeadline => S.typeReport,
          TaskType.supply => S.typeSupply,
          _ => S.typeTask,
        };

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.lg, AppSpacing.gutter, AppSpacing.xl),
        children: [
          Text(S.tabCalendar, style: AppText.title),
          Text(S.upcoming, style: AppText.caption.copyWith(color: AppColors.inkMuted)),
          const SizedBox(height: AppSpacing.lg),
          if (tasks.isLoading) const AppCard(child: LinearProgressIndicator()),
          if (!tasks.isLoading && byDay.isEmpty) AppCard(child: Text(S.nothingUpcoming, style: AppText.bodyRegular)),
          for (final entry in byDay.entries) ...[
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
              child: Text(
                S.relativeDayTime(entry.key, now).split(',').first,
                style: AppText.heading.copyWith(
                  fontWeight: FontWeight.w800,
                  color: entry.key == today ? AppColors.primaryText : AppColors.ink,
                ),
              ),
            ),
            AppCard(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
              child: Column(
                children: [
                  for (var i = 0; i < entry.value.length; i++)
                    Builder(builder: (context) {
                      final t = entry.value[i];
                      final owner = members.where((x) => x.id == t.assigneeId).firstOrNull;
                      return InkWell(
                        onTap: () => context.push(Routes.task(t.id)),
                        child: TimelineRow(
                          isFirst: i == 0,
                          isLast: i == entry.value.length - 1,
                          dot: owner == null
                              ? const TimelineDot(kind: DotKind.unowned, icon: Icons.inventory_2_outlined)
                              : RecordIcon(type: t.type),
                          child: Row(
                            children: [
                              Expanded(
                                child: TimelineText(
                                  meta: '${S.hhmm(t.dueAt!)} · ${owner == null ? S.noAssignee : typeLabel(t.type)}',
                                  title: t.title,
                                  metaColor: owner == null ? AppColors.dangerInk : null,
                                ),
                              ),
                              if (owner != null)
                                Semantics(
                                  label: owner.name,
                                  child: MemberAvatar(name: owner.name, colorHex: owner.color, size: AppSize.avatarSmall),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ],
      ),
    );
  }
}
