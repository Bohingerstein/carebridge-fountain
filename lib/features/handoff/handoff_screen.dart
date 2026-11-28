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
import 'handoff_pdf.dart';

/// Mockup 5: Dikkat Listesi first, then completed, pending, notes; every line links to its source.
class HandoffScreen extends ConsumerStatefulWidget {
  const HandoffScreen({super.key, required this.handoffId});

  final String handoffId;

  @override
  ConsumerState<HandoffScreen> createState() => _HandoffScreenState();
}

class _HandoffScreenState extends ConsumerState<HandoffScreen> {
  bool _requested = false;
  bool _failed = false;
  bool _busy = false;

  Future<void> _generate() async {
    setState(() {
      _requested = true;
      _failed = false;
    });
    try {
      await ref.read(careRepositoryProvider).generateHandoff(widget.handoffId);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _sharePdf(Handoff handoff, Membership m, List<Member> members, List<CareTask> tasks) async {
    setState(() => _busy = true);
    try {
      final bytes = await HandoffPdf.build(
        handoff: handoff,
        summary: handoff.summary!,
        recipient: m.recipient,
        members: members,
        tasks: tasks,
      );
      await HandoffPdf.share(bytes, handoff.summary!.headline);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.genericError)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _accept() async {
    setState(() => _busy = true);
    try {
      await ref.read(careRepositoryProvider).acceptHandoff(widget.handoffId);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.genericError)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(membershipProvider).value;
    if (m == null) return const Scaffold(body: AsyncStateView.loading());
    final rid = m.recipient.id;
    final handoff = ref.watch(handoffsProvider(rid)).value?.where((h) => h.id == widget.handoffId).firstOrNull;
    final members = ref.watch(membersProvider(rid)).value ?? const <Member>[];
    final tasks = ref.watch(tasksProvider(rid)).value ?? const <CareTask>[];
    if (handoff == null) return const Scaffold(body: AsyncStateView.loading());

    final summary = handoff.summary;
    if (summary == null && !_requested) WidgetsBinding.instance.addPostFrameCallback((_) => _generate());

    final from = members.where((x) => x.id == handoff.fromMember).firstOrNull;
    final to = members.where((x) => x.id == handoff.toMember).firstOrNull;
    final isReceiver = to?.userId == m.profile.id;

    return Scaffold(
      body: Stack(
        children: [
          const GradientHeaderBackground(height: AppSize.header, solidHeight: AppSize.headerSolid),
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
                          const SizedBox(width: AppSpacing.md),
                          if (from != null) MemberAvatar(name: from.name, colorHex: from.color, size: AppSize.icon + AppSpacing.sm),
                          if (from != null)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                              child: Icon(Icons.arrow_forward, color: AppColors.onPrimary, size: AppSpacing.lg),
                            ),
                          if (to != null) MemberAvatar(name: to.name, colorHex: to.color, size: AppSize.icon + AppSpacing.sm),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '${S.dayMonthWeekday(handoff.scheduledAt).split(' ').last} ${S.hhmm(handoff.scheduledAt)}',
                            style: AppText.body.copyWith(color: AppColors.onPrimary),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (summary == null)
                        _failed
                            ? AsyncStateView.error(onRetry: _generate)
                            : AppCard(
                                child: Row(
                                  children: [
                                    const SizedBox.square(
                                      dimension: AppSize.icon,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Text(S.handoffPreparing, style: AppText.bodyRegular),
                                  ],
                                ),
                              )
                      else
                        ..._content(context, summary, members, tasks),
                    ],
                  ),
                ),
                if (summary != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, 0, AppSpacing.gutter, AppSpacing.lg),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : () => _sharePdf(handoff, m, members, tasks),
                            icon: const Icon(Icons.ios_share),
                            label: const FittedBox(child: Text(S.shareAsPdf)),
                          ),
                        ),
                        if (isReceiver || handoff.status == HandoffStatus.accepted) const SizedBox(width: AppSpacing.md),
                        if (handoff.status == HandoffStatus.accepted)
                          const Expanded(child: Center(child: StatusPill(kind: PillKind.success, label: S.handoffAccepted)))
                        else if (isReceiver)
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _busy ? null : _accept,
                              icon: const Icon(Icons.check),
                              label: const FittedBox(child: Text(S.acceptHandoff)),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, HandoffSummary s, List<Member> members, List<CareTask> tasks) {
    String? metaFor(SummaryLine line) {
      final task = tasks.where((t) => line.refIds.contains(t.id)).firstOrNull;
      if (task == null) return null;
      final owner = members.where((x) => x.id == task.assigneeId).firstOrNull?.name ?? S.noAssignee;
      final creator = members.where((x) => x.userId == task.createdBy).firstOrNull?.name;
      final added = '${S.dayMonthWeekday(task.createdAt).split(' ').last.substring(0, 3)} ${S.hhmm(task.createdAt)}';
      return [owner, if (creator != null) '$creator, $added'].join(' · ');
    }

    String? taskFor(SummaryLine line) => tasks.where((t) => line.refIds.contains(t.id)).firstOrNull?.id;

    final pending = [...s.pending, ...s.unowned];
    return [
      Text(s.headline, style: AppText.title.copyWith(color: AppColors.onPrimary)),
      if (s.giver != null) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(S.handoffFrom(s.giver!), style: AppText.bodyRegular.copyWith(color: AppColors.onPrimary)),
      ],
      const SizedBox(height: AppSpacing.xl),
      AttentionCard(items: s.attention),
      const SizedBox(height: AppSpacing.cardGap),
      Container(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(AppRadius.inner)),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: const BoxDecoration(color: AppColors.successSolid, shape: BoxShape.circle),
              child: const Icon(Icons.check, color: AppColors.onPrimary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.completedTitle, style: AppText.label.copyWith(color: AppColors.successInk)),
                  Text(S.completedThisPeriod(s.completedCount), style: AppText.body),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.cardGap),
      _Section(
        icon: Icons.schedule,
        title: S.pendingCount(pending.length),
        color: AppColors.dangerInk,
        tint: AppColors.danger,
        children: [
          for (final line in pending)
            _Line(
              text: line.text,
              meta: metaFor(line),
              metaDanger: s.unowned.contains(line),
              onTap: taskFor(line) == null ? null : () => context.push(Routes.task(taskFor(line)!)),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.cardGap),
      _Section(
        icon: Icons.description_outlined,
        title: S.importantNotes,
        color: AppColors.attentionInk,
        tint: AppColors.attention,
        children: [for (final line in s.notes) _Line(text: line.text)],
      ),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.color, required this.tint, required this.children});

  final IconData icon;
  final String title;
  final Color color;
  final Color tint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(AppRadius.pill)),
                child: Icon(icon, color: color, size: AppSpacing.lg),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: AppText.body.copyWith(color: color)),
            ],
          ),
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(S.nothingToReport, style: AppText.meta),
            ),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: AppSpacing.lg),
            if (i == 0) const SizedBox(height: AppSpacing.md),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.text, this.meta, this.metaDanger = false, this.onTap});

  final String text;
  final String? meta;
  final bool metaDanger;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: AppText.body),
                if (meta != null)
                  Text(meta!, style: metaDanger ? AppText.meta.copyWith(color: AppColors.dangerInk) : AppText.meta),
              ],
            ),
          ),
          if (onTap != null) const Icon(Icons.link, color: AppColors.primaryText),
        ],
      ),
    );
  }
}
