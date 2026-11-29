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
        padding: const EdgeInsets.all(AppSpacing.gutter),
        children: [
          Text(S.tabCalendar, style: AppText.title),
          const SizedBox(height: AppSpacing.xs),
          Text(S.upcoming, style: AppText.meta),
          const SizedBox(height: AppSpacing.xl),
          if (tasks.isLoading) const AppCard(child: LinearProgressIndicator()),
          if (!tasks.isLoading && byDay.isEmpty) AppCard(child: Text(S.nothingUpcoming, style: AppText.bodyRegular)),
          for (final entry in byDay.entries) ...[
            Text(
              S.relativeDayTime(entry.key, now).split(',').first,
              style: AppText.heading.copyWith(color: entry.key == today ? AppColors.primaryText : AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.cardPadding),
              child: Column(
                children: [
                  for (var i = 0; i < entry.value.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    InkWell(
                      onTap: () => context.push(Routes.task(entry.value[i].id)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                        child: Row(
                          children: [
                            SizedBox(width: AppSize.buttonPrimary, child: Text(S.hhmm(entry.value[i].dueAt!), style: AppText.time)),
                            const SizedBox(width: AppSpacing.md),
                            RecordIcon(type: entry.value[i].type),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(entry.value[i].title, style: AppText.body),
                                  Text(
                                    '${typeLabel(entry.value[i].type)} · '
                                    '${members.where((x) => x.id == entry.value[i].assigneeId).firstOrNull?.name ?? S.noAssignee}',
                                    style: AppText.meta,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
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
