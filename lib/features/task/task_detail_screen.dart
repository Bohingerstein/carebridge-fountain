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

    final (pillKind, pillText) = switch (task.status) {
      TaskStatus.done => (PillKind.success, S.statusDone),
      _ when assignee == null => (PillKind.danger, S.pendingNoOwner),
      _ => (PillKind.pending, S.pendingOwner(assignee.name)),
    };

    return Stack(
      children: [
        const GradientHeaderBackground(height: AppSize.headerTall, solidHeight: AppSize.headerTallSolid),
        SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.gutter),
                  children: [
                    Row(
                      children: [
                        Material(
                          color: AppColors.headerButton,
                          borderRadius: BorderRadius.circular(AppRadius.button),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppRadius.button),
                            onTap: () => context.pop(),
                            child: const SizedBox.square(
                              dimension: AppSize.buttonInline,
                              child: Icon(Icons.arrow_back, color: AppColors.onPrimary),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            S.taskTitle,
                            textAlign: TextAlign.center,
                            style: AppText.body.copyWith(color: AppColors.onPrimary),
                          ),
                        ),
                        MemberAvatar(name: me.profile.fullName, colorHex: me.profile.color),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Align(alignment: Alignment.centerLeft, child: RecordIcon(type: task.type, size: AppSize.avatarLarge)),
                    const SizedBox(height: AppSpacing.lg),
                    Text(task.title, style: AppText.display.copyWith(color: AppColors.onPrimary)),
                    const SizedBox(height: AppSpacing.md),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: StatusPill(kind: pillKind, label: pillText),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(
                            label: S.addedBy,
                            child: Row(
                              children: [
                                MemberAvatar(name: creator?.name ?? '?', colorHex: creator?.color, size: AppSize.icon + AppSpacing.sm),
                                const SizedBox(width: AppSpacing.sm),
                                Text(creator?.name ?? '—', style: AppText.body),
                              ],
                            ),
                          ),
                          const Divider(height: AppSpacing.xl),
                          _InfoRow(
                            label: S.when,
                            child: Text(S.relativeDayTime(task.createdAt, DateTime.now()), style: AppText.body),
                          ),
                          const Divider(height: AppSpacing.xl),
                          _InfoRow(
                            label: S.how,
                            child: task.aiGenerated
                                ? Row(
                                    children: [
                                      const Icon(Icons.auto_awesome, size: AppSpacing.lg, color: AppColors.aiInk),
                                      const SizedBox(width: AppSpacing.xs),
                                      Flexible(child: Text(S.aiConfirmedBy(_nameOfUser(task.confirmedBy)), style: AppText.body)),
                                    ],
                                  )
                                : Text(S.manual, style: AppText.body),
                          ),
                          if (task.dueAt != null) ...[
                            const Divider(height: AppSpacing.xl),
                            _InfoRow(label: S.date, child: Text(S.relativeDayTime(task.dueAt!, DateTime.now()), style: AppText.body)),
                          ],
                          if (task.note != null) ...[
                            const Divider(height: AppSpacing.xl),
                            Text(task.note!, style: AppText.bodyRegular),
                          ],
                        ],
                      ),
                    ),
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
                    const SizedBox(height: AppSpacing.md),
                    _History(taskId: task.id, nameOfUser: _nameOfUser),
                  ],
                ),
              ),
              if (me.canWrite && task.isPending)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, 0, AppSpacing.gutter, AppSpacing.lg),
                  child: assignee == null
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton.icon(
                              onPressed: _busy ? null : () => _run((r) => r.claimTask(task.id, me.memberId)),
                              icon: const Icon(Icons.favorite_border),
                              label: const Text(S.claim),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(S.claimNote(notified), style: AppText.meta, textAlign: TextAlign.center),
                          ],
                        )
                      : FilledButton.icon(
                          onPressed: _busy ? null : () => _run((r) => r.completeTask(task.id)),
                          icon: const Icon(Icons.check),
                          label: const Text(S.complete),
                        ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: AppSize.labelColumn, child: Text(label, style: AppText.meta)),
        Expanded(child: child),
      ],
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            child: Row(
              children: [
                const RecordIcon(type: TaskType.appointment),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.sourceMessage, style: AppText.body),
                      if (message != null)
                        Text(
                          S.sourceMeta(nameOfUser(message.authorId), message.isVoice, S.hhmm(message.createdAt)),
                          style: AppText.meta,
                        ),
                    ],
                  ),
                ),
                Icon(open ? Icons.expand_less : Icons.expand_more, color: AppColors.inkMuted),
              ],
            ),
          ),
          if (open && message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.inner)),
              child: Text(message.body, style: AppText.bodyRegular),
            ),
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
        for (final (text, at) in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              children: [
                const Icon(Icons.circle, size: AppSpacing.sm, color: AppColors.inkMuted),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(text, style: AppText.bodyRegular)),
                Text(S.hhmm(at), style: AppText.meta),
              ],
            ),
          ),
      ],
    );
  }
}
