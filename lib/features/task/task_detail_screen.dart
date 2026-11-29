import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/care_repository.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// Mockup 3: who added it, how, the source message, history, and "Ben üstleniyorum".
class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipProvider).value;
    if (membership == null) return const Scaffold(body: AsyncStateView.loading());
    final rid = membership.recipient.id;
    final task = ref.watch(tasksProvider(rid)).value?.where((t) => t.id == taskId).firstOrNull;
    final members = ref.watch(membersProvider(rid)).value ?? const <Member>[];
    if (task == null) return const Scaffold(body: AsyncStateView.loading());
    return Scaffold(body: _TaskDetail(task: task, membership: membership, members: members));
  }
}

class _TaskDetail extends ConsumerStatefulWidget {
  const _TaskDetail({required this.task, required this.membership, required this.members});

  final CareTask task;
  final Membership membership;
  final List<Member> members;

  @override
  ConsumerState<_TaskDetail> createState() => _TaskDetailState();
}

class _TaskDetailState extends ConsumerState<_TaskDetail> {
  bool _busy = false;
  bool _sourceOpen = false;

  String _nameOfUser(String? userId) =>
      widget.members.where((m) => m.userId == userId).firstOrNull?.name ?? '—';

  Future<void> _run(Future<void> Function(CareRepository repo) action) async {
    setState(() => _busy = true);
    try {
      await action(ref.read(careRepositoryProvider));
      ref.invalidate(activityProvider(widget.task.id));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.genericError)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final me = widget.membership;
    final assignee = widget.members.where((m) => m.id == task.assigneeId).firstOrNull;
    final creator = widget.members.where((m) => m.userId == task.createdBy).firstOrNull;
    final notified = widget.members
        // Same rule as the notify_task_claimed trigger.
        .where((m) => m.id != me.memberId && !m.isProfessional)
        .map((m) => m.name)
        .toList();

    final done = task.status == TaskStatus.done;
    final owned = assignee != null || done;

    return Stack(
      children: [
        const GradientHeaderBackground(height: AppSize.headerTall, solidHeight: AppSize.headerTallSolid),
        SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.md, AppSpacing.gutter, AppSpacing.xl),
                  children: [
                    Row(
                      children: [
                        HeaderIconButton(icon: Icons.arrow_back, tooltip: S.back, onPressed: () => context.pop()),
                        const Spacer(),
                        Semantics(
                          label: S.viewingAs(me.profile.fullName),
                          child: MemberAvatar(name: me.profile.fullName, colorHex: me.profile.color, ring: true),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Center(child: _HeroIcon(type: task.type, owned: owned)),
                    const SizedBox(height: AppSpacing.md),
                    Text(task.title, textAlign: TextAlign.center, style: AppText.display.copyWith(color: AppColors.onPrimary)),
                    if (task.dueAt != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        S.relativeDayTime(task.dueAt!, DateTime.now()),
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(color: AppColors.headerSubtle),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: _OwnerPill(
                        done: done,
                        assignee: assignee?.name,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: InfoTile(
                            leading: MemberAvatar(name: creator?.name ?? '?', colorHex: creator?.color, size: AppSize.avatarMedium),
                            label: Text(S.addedByName(creator?.name ?? '—')),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md - 2),
                        Expanded(
                          child: InfoTile(
                            leading: const IconCircle(icon: Icons.schedule, bg: AppColors.primarySoft, fg: AppColors.primaryText),
                            label: Text(S.relativeDayTime(task.createdAt, DateTime.now()).replaceFirst(', ', ' ')),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md - 2),
                        Expanded(
                          child: InfoTile(
                            leading: task.aiGenerated
                                ? const IconCircle(icon: Icons.auto_awesome, bg: AppColors.ai, fg: AppColors.aiInk)
                                : const IconCircle(icon: Icons.edit_outlined, bg: AppColors.neutralSoft, fg: AppColors.neutralInk),
                            label: Semantics(
                              label: task.aiGenerated ? S.aiConfirmedBy(_nameOfUser(task.confirmedBy)) : S.manual,
                              child: ExcludeSemantics(child: Text(task.aiGenerated ? S.aiApproved : S.manual)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (task.note != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppCard(radius: AppRadius.tile, child: Text(task.note!, style: AppText.bodyRegular)),
                    ],
                    if (task.sourceMessageId != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      _SourceMessage(
                        messageId: task.sourceMessageId!,
                        open: _sourceOpen,
                        onToggle: () => setState(() => _sourceOpen = !_sourceOpen),
                        nameOfUser: _nameOfUser,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Text(S.updates, style: AppText.heading),
                    const SizedBox(height: AppSpacing.sm),
                    _History(taskId: task.id, nameOfUser: _nameOfUser),
                  ],
                ),
              ),
              if (me.canWrite && task.isPending)
                FooterBar(
                  child: assignee == null
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RaisedPrimaryButton(
                              label: S.claim,
                              icon: Icons.favorite_border,
                              height: AppSize.buttonSimpleMode,
                              radius: AppRadius.buttonLarge,
                              busy: _busy,
                              onPressed: () => _run((r) => r.claimTask(task.id, me.memberId)),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(S.claimNote(notified), style: AppText.meta, textAlign: TextAlign.center),
                          ],
                        )
                      : RaisedPrimaryButton(
                          label: S.complete,
                          icon: Icons.check_rounded,
                          height: AppSize.buttonSimpleMode,
                          radius: AppRadius.buttonLarge,
                          busy: _busy,
                          onPressed: () => _run((r) => r.completeTask(task.id)),
                        ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Large task icon: a tinted tile on a translucent disc, or a green check in a
/// lime ring once someone owns the task (mockup 03).
class _HeroIcon extends StatelessWidget {
  const _HeroIcon({required this.type, required this.owned});

  final TaskType type;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    const outer = AppSize.ring;
    const inner = AppSize.ring * 0.75;
    if (owned) {
      return Container(
        width: outer,
        height: outer,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.ringStart, width: AppSpacing.sm)),
        child: const IconCircle(icon: Icons.check_rounded, bg: AppColors.successSolid, fg: AppColors.onPrimary, size: inner),
      );
    }
    return Container(
      width: outer,
      height: outer,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.headerChip, shape: BoxShape.circle),
      child: Container(
        width: inner,
        height: inner,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.doneStart, AppColors.doneEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        ),
        child: Icon(_iconFor(type), color: AppColors.successInk, size: inner * 0.48),
      ),
    );
  }

  static IconData _iconFor(TaskType type) => switch (type) {
        TaskType.appointment => Icons.calendar_today_outlined,
        TaskType.supply => Icons.medication_outlined,
        TaskType.observation => Icons.visibility_outlined,
        TaskType.reportDeadline => Icons.description_outlined,
        TaskType.task => Icons.check_circle_outline,
      };
}

/// White pill under the title: "Sahibi yok" with a dashed ring, or who owns it.
class _OwnerPill extends StatelessWidget {
  const _OwnerPill({required this.done, required this.assignee});

  final bool done;
  final String? assignee;

  @override
  Widget build(BuildContext context) {
    final (Widget mark, String text, Color fg) = done
        ? (const Icon(Icons.check_rounded, size: AppSize.iconSmall, color: AppColors.successInk), S.statusDone, AppColors.successInk)
        : assignee == null
            ? (const DashedRing(size: AppSpacing.md), S.noOwner, AppColors.dangerInk)
            : (
                Container(
                  width: AppSpacing.md,
                  height: AppSpacing.md,
                  decoration: const BoxDecoration(color: AppColors.successSolid, shape: BoxShape.circle),
                ),
                S.ownerClaimed(assignee!),
                AppColors.successInk,
              );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdl, vertical: AppSpacing.sm),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(text, style: AppText.bodySm.copyWith(color: fg, fontWeight: FontWeight.w800))),
        ],
      ),
    );
  }
}

class _SourceMessage extends ConsumerWidget {
  const _SourceMessage({required this.messageId, required this.open, required this.onToggle, required this.nameOfUser});

  final String messageId;
  final bool open;
  final VoidCallback onToggle;
  final String Function(String?) nameOfUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = ref.watch(messageProvider(messageId)).value;
    return AppCard(
      radius: AppRadius.tile,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdl, vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AppRadius.inner),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.buttonInline),
              child: Row(
                children: [
                  IconCircle(
                    icon: message?.isVoice ?? false ? Icons.mic_none : Icons.chat_bubble_outline,
                    bg: AppColors.primarySoft,
                    fg: AppColors.primaryText,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: message == null
                        ? const SizedBox.shrink()
                        : Text(
                            S.sourceMeta(nameOfUser(message.authorId), message.isVoice, S.hhmm(message.createdAt)),
                            style: AppText.bodySm,
                          ),
                  ),
                  Text(S.source, style: AppText.caption.copyWith(color: AppColors.inkMuted, fontWeight: FontWeight.w700)),
                  Icon(open ? Icons.expand_less : Icons.expand_more, color: AppColors.inkMuted),
                ],
              ),
            ),
          ),
          if (open && message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(message.body, style: AppText.bodyRegular),
          ],
        ],
      ),
    );
  }
}

class _History extends ConsumerWidget {
  const _History({required this.taskId, required this.nameOfUser});

  final String taskId;
  final String Function(String?) nameOfUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(activityProvider(taskId)).value ?? const <ActivityEntry>[];
    final lines = <(String, DateTime)>[];
    for (final e in entries) {
      final who = nameOfUser(e.actorId);
      if (e.action == 'insert') lines.add((S.eventAdded(who), e.at));
      if (e.action == 'update' && e.changed('assignee_id') != null) lines.add((S.eventClaimed(who), e.at));
      if (e.action == 'update' && e.changed('status') == 'done') lines.add((S.eventDone(who), e.at));
    }
    return Column(
      children: [
        for (var i = 0; i < lines.length; i++)
          TimelineRow(
            isFirst: i == 0,
            isLast: i == lines.length - 1,
            dotSize: AppSize.dotStrip - AppSpacing.md,
            minHeight: AppSize.buttonInline - AppSpacing.sm,
            dot: Container(
              width: AppSpacing.md,
              height: AppSpacing.md,
              decoration: const BoxDecoration(color: AppColors.handle, shape: BoxShape.circle),
            ),
            child: Row(
              children: [
                Expanded(child: Text(lines[i].$1, style: AppText.bodyRegular)),
                Text(S.hhmm(lines[i].$2), style: AppText.timeMeta),
              ],
            ),
          ),
      ],
    );
  }
}
