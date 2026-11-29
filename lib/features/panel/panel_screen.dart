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
import '../notifications/notification_bell.dart';

/// Mockup 1: attention first, today's timeline, open work, and the message bar.
class PanelScreen extends ConsumerWidget {
  const PanelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipProvider);
    return membership.when(
      loading: () => const AsyncStateView.loading(),
      error: (_, _) => AsyncStateView.error(onRetry: () => ref.invalidate(membershipProvider)),
      data: (m) => m == null ? const AsyncStateView.loading() : _Panel(membership: m),
    );
  }
}

class _Panel extends ConsumerWidget {
  const _Panel({required this.membership});

  final Membership membership;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipient = membership.recipient;
    final rid = recipient.id;
    final relation = recipient.relationLabel ?? recipient.name;
    final attention = ref.watch(attentionItemsProvider(rid));
    final members = ref.watch(membersProvider(rid)).value ?? const <Member>[];
    final schedule = ref.watch(scheduleProvider(rid)).value ?? const <Handover>[];
    // Re-evaluated every minute: the responsible member changes at handover times.
    final responsible = responsibleNow(schedule, members, ref.watch(minuteClockProvider).value ?? DateTime.now());

    return Stack(
      children: [
        const GradientHeaderBackground(height: AppSize.header, solidHeight: AppSize.headerSolid),
        SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(medicationsProvider(rid));
              ref.invalidate(membersProvider(rid));
              ref.invalidate(attentionItemsProvider(rid));
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.lg, AppSpacing.gutter, AppSpacing.xxl * 3),
              children: [
                _Header(membership: membership, relation: relation, members: members),
                const SizedBox(height: AppSpacing.xl),
                _HandoffBanner(membership: membership, members: members),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          MemberAvatar(name: recipient.name, color: AppColors.recipientAvatar, size: AppSize.avatarLarge),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('$relation · ${recipient.name}', style: AppText.heading),
                                if (responsible != null) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(AppRadius.pill),
                                    ),
                                    child: Text(
                                      S.thisWeek(responsible.name),
                                      style: AppText.label.copyWith(color: AppColors.primaryText),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      attention.when(
                        data: (items) => AttentionCard(items: items, compact: true),
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) => Text(S.genericError, style: AppText.meta),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(child: Text(S.today, style: AppText.heading)),
                    Text(S.dayMonthWeekday(DateTime.now()), style: AppText.meta),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _Today(recipientId: rid, members: members),
                const SizedBox(height: AppSpacing.xl),
                Text(S.pending, style: AppText.heading),
                const SizedBox(height: AppSpacing.md),
                _Pending(recipientId: rid, members: members),
              ],
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.gutter,
          right: AppSpacing.gutter,
          bottom: AppSpacing.md,
          child: membership.canWrite ? _MessageBar(
                  onTap: () => context.push(Routes.addInfo),
                  onMic: () => context.push(Routes.addInfoVoice),
                ) : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Shown to the receiving member until they accept the handoff (mockup 5 entry point).
class _HandoffBanner extends ConsumerWidget {
  const _HandoffBanner({required this.membership, required this.members});

  final Membership membership;
  final List<Member> members;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handoffs = ref.watch(handoffsProvider(membership.recipient.id)).value ?? const <Handoff>[];
    final mine = handoffs
        .where((h) => h.toMember == membership.memberId && h.status != HandoffStatus.accepted)
        .firstOrNull;
    if (mine == null) return const SizedBox.shrink();
    final giver = members.where((x) => x.id == mine.fromMember).firstOrNull?.name;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
      child: Material(
        color: AppColors.success,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.inner),
          onTap: () => context.push(Routes.handoff(mine.id)),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Row(
              children: [
                const Icon(Icons.swap_horiz, color: AppColors.successInk),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.handoffReady, style: AppText.body.copyWith(color: AppColors.successInk)),
                      if (giver != null) Text(S.handoffFrom(giver), style: AppText.meta),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.successInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.membership, required this.relation, required this.members});

  final Membership membership;
  final String relation;
  final List<Member> members;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.greeting(membership.profile.fullName), style: AppText.titleSm.copyWith(color: AppColors.onPrimary)),
              const SizedBox(height: AppSpacing.sm),
              Text(S.panelSubtitle(relation), style: AppText.bodyRegular.copyWith(color: AppColors.onPrimary)),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        NotificationBell(members: members),
        const SizedBox(width: AppSpacing.sm),
        MemberAvatar(name: membership.profile.fullName, colorHex: membership.profile.color),
      ],
    );
  }
}

/// One row in the "Bugün" list: time, title, who/when, status.
class _TimelineEntry {
  const _TimelineEntry({required this.at, required this.title, required this.meta, required this.pill, this.taskId, this.metaDanger = false});

  final DateTime at;
  final String title;
  final String meta;
  final StatusPill pill;
  final String? taskId;
  final bool metaDanger;
}

class _Today extends ConsumerWidget {
  const _Today({required this.recipientId, required this.members});

  final String recipientId;
  final List<Member> members;

  String _byUser(String? userId) => members.where((m) => m.userId == userId).firstOrNull?.name ?? '—';
  String _byMember(String? memberId) => members.where((m) => m.id == memberId).firstOrNull?.name ?? S.noAssignee;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doses = ref.watch(todayDosesProvider(recipientId));
    final tasks = ref.watch(tasksProvider(recipientId));
    if (doses.isLoading || tasks.isLoading) return const AppCard(child: LinearProgressIndicator());
    if (doses.hasError || tasks.hasError) return AppCard(child: Text(S.genericError, style: AppText.meta));

    final now = DateTime.now();
    final entries = <_TimelineEntry>[
      for (final d in doses.value!)
        _TimelineEntry(
          at: d.scheduledAt,
          title: d.medication.name,
          meta: d.log?.markedAt != null
              ? S.byAt(_byUser(d.log!.markedBy), S.hhmm(d.log!.markedAt!))
              : [d.medication.doseText, d.medication.instructions].whereType<String>().join(' · '),
          pill: switch (d.status) {
            DoseStatus.given => const StatusPill(kind: PillKind.success, label: S.statusGiven),
            DoseStatus.notGiven => const StatusPill(kind: PillKind.danger, label: S.statusNotGiven),
            DoseStatus.skipped => const StatusPill(kind: PillKind.neutral, label: S.statusSkipped),
            null => const StatusPill(kind: PillKind.pending, label: S.statusPending),
          },
        ),
      for (final t in tasks.value!)
        if (t.dueAt != null && DateUtils.isSameDay(t.dueAt, now) && t.status != TaskStatus.cancelled)
          _TimelineEntry(
            at: t.dueAt!,
            title: t.title,
            taskId: t.id,
            meta: t.status == TaskStatus.done && t.completedAt != null
                ? S.byAt(_byUser(t.completedBy), S.hhmm(t.completedAt!))
                : _byMember(t.assigneeId),
            metaDanger: t.isPending && t.assigneeId == null,
            pill: t.status == TaskStatus.done
                ? const StatusPill(kind: PillKind.success, label: S.statusDone)
                : const StatusPill(kind: PillKind.pending, label: S.statusPending),
          ),
    ]..sort((a, b) => a.at.compareTo(b.at));

    if (entries.isEmpty) return AppCard(child: Text(S.nothingToday, style: AppText.bodyRegular));
    return _EntryList(entries: entries);
  }
}

class _Pending extends ConsumerWidget {
  const _Pending({required this.recipientId, required this.members});

  final String recipientId;
  final List<Member> members;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider(recipientId)).value ?? const <CareTask>[];
    ref.watch(todayProvider);
    final now = DateTime.now();
    final open = tasks.where((t) => t.isPending && (t.dueAt == null || !DateUtils.isSameDay(t.dueAt, now))).toList()
      ..sort((a, b) {
        if ((a.assigneeId == null) != (b.assigneeId == null)) return a.assigneeId == null ? -1 : 1;
        return (a.dueAt ?? DateTime(9999)).compareTo(b.dueAt ?? DateTime(9999));
      });
    if (open.isEmpty) return AppCard(child: Text(S.nothingPending, style: AppText.bodyRegular));

    return _EntryList(
      showTime: false,
      entries: [
        for (final t in open)
          _TimelineEntry(
            at: t.dueAt ?? t.createdAt,
            title: t.title,
            taskId: t.id,
            meta: [
              members.where((m) => m.id == t.assigneeId).firstOrNull?.name ?? S.noAssignee,
              if (t.dueAt != null) S.relativeDayTime(t.dueAt!, now),
            ].join(' · '),
            metaDanger: t.assigneeId == null,
            pill: const StatusPill(kind: PillKind.pending, label: S.statusPending),
          ),
      ],
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({required this.entries, this.showTime = true});

  final List<_TimelineEntry> entries;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.cardPadding),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            InkWell(
              onTap: entries[i].taskId == null ? null : () => context.push(Routes.task(entries[i].taskId!)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Row(
                  children: [
                    if (showTime) ...[
                      SizedBox(width: AppSize.buttonPrimary, child: Text(S.hhmm(entries[i].at), style: AppText.time)),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(entries[i].title, style: AppText.body),
                          if (entries[i].meta.isNotEmpty)
                            Text(
                              entries[i].meta,
                              style: entries[i].metaDanger ? AppText.meta.copyWith(color: AppColors.dangerInk) : AppText.meta,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    entries[i].pill,
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Floating "Mesaj yaz ya da konuş" bar; opens mockup 2. The mic opens it listening.
class _MessageBar extends StatelessWidget {
  const _MessageBar({required this.onTap, required this.onMic});

  final VoidCallback onTap;
  final VoidCallback onMic;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Text(S.messageHint, style: AppText.bodyRegular.copyWith(color: AppColors.inkMuted)),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                child: IconButton(onPressed: onMic, icon: const Icon(Icons.mic_none, color: AppColors.onPrimary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
