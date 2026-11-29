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
                    padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.md, AppSpacing.gutter, AppSpacing.xl),
                    children: [
                      Row(
                        children: [
                          HeaderIconButton(icon: Icons.arrow_back, tooltip: S.back, onPressed: () => context.pop()),
                          const Spacer(),
                          Semantics(
                            label: from == null || to == null ? null : S.handoffBetween(from.name, to.name),
                            child: ExcludeSemantics(
                              child: Row(
                                children: [
                                  if (from != null) MemberAvatar(name: from.name, colorHex: from.color, size: AppSize.avatarMedium, ring: true),
                                  if (from != null)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                                      child: Icon(Icons.arrow_forward, color: AppColors.onPrimary, size: AppSize.icon),
                                    ),
                                  if (to != null) MemberAvatar(name: to.name, colorHex: to.color, size: AppSize.avatarMedium, ring: true),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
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
                        ..._content(context, summary, handoff, members, tasks),
                    ],
                  ),
                ),
                if (summary != null)
                  FooterBar(
                    child: Row(
                      children: [
                        if (isReceiver || handoff.status == HandoffStatus.accepted)
                          Tooltip(
                            message: S.shareAsPdf,
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : () => _sharePdf(handoff, m, members, tasks),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(AppSize.ring * 0.72, AppSize.buttonPrimary),
                                side: const BorderSide(color: AppColors.outline, width: AppSize.lineWidth),
                                textStyle: AppText.caption.copyWith(fontWeight: FontWeight.w800),
                              ),
                              icon: const Icon(Icons.ios_share, size: AppSize.iconSmall),
                              label: const Text(S.pdf, semanticsLabel: S.shareAsPdf),
                            ),
                          )
                        else
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy ? null : () => _sharePdf(handoff, m, members, tasks),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.outline, width: AppSize.lineWidth),
                              ),
                              icon: const Icon(Icons.ios_share),
                              label: const Text(S.shareAsPdf),
                            ),
                          ),
                        if (isReceiver || handoff.status == HandoffStatus.accepted) const SizedBox(width: AppSpacing.sm + 2),
                        if (handoff.status == HandoffStatus.accepted)
                          const Expanded(child: DoneBanner(label: S.handoffAccepted))
                        else if (isReceiver)
                          Expanded(
                            child: RaisedPrimaryButton(
                              label: S.acceptHandoff,
                              icon: Icons.check_rounded,
                              busy: _busy,
                              onPressed: _accept,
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

  List<Widget> _content(BuildContext context, HandoffSummary s, Handoff h, List<Member> members, List<CareTask> tasks) {
    CareTask? taskFor(SummaryLine line) => tasks.where((t) => line.refIds.contains(t.id)).firstOrNull;
    Member? byUser(String? userId) => members.where((x) => x.userId == userId).firstOrNull;

    String pendingMeta(CareTask? task) {
      if (task == null) return S.statusPending;
      final owner = members.where((x) => x.id == task.assigneeId).firstOrNull?.name;
      final due = task.dueAt == null ? null : S.relativeDayTime(task.dueAt!, DateTime.now()).replaceFirst(', ', ' ');
      return [?due, ?owner].join(' · ').ifEmpty(S.statusPending);
    }

    // Work lines carry the due time in their text (for the PDF); on screen it is already in the meta line.
    String workTitle(SummaryLine line) => taskFor(line)?.title ?? line.text;

    final rows = <_FlowItem>[
      for (final line in s.pending)
        _FlowItem(
          kind: DotKind.next,
          icon: Icons.schedule,
          meta: pendingMeta(taskFor(line)),
          text: workTitle(line),
          task: taskFor(line),
        ),
      for (final line in s.notes)
        _FlowItem(
          kind: DotKind.note,
          icon: Icons.description_outlined,
          meta: S.note,
          metaColor: AppColors.attentionInk,
          text: line.text,
          task: taskFor(line),
        ),
      for (final line in s.unowned)
        _FlowItem(
          kind: DotKind.unowned,
          icon: Icons.inventory_2_outlined,
          meta: S.unowned,
          metaColor: AppColors.dangerInk,
          text: line.text,
          task: taskFor(line),
        ),
    ];
    final when = '${S.dayMonthWeekday(h.scheduledAt).split(' ').last} ${S.hhmm(h.scheduledAt)}';

    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.headline, style: AppText.titleLg.copyWith(color: AppColors.onPrimary)),
            if (s.giver != null)
              Text(S.handoffFromAt(s.giver!, when), style: AppText.bodySm.copyWith(color: AppColors.headerSubtle, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      AttentionStrip(items: s.attention),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        raised: true,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.mdl, horizontal: AppSpacing.xs + 2),
        child: IntrinsicHeight(
          child: Row(
            children: [
              _Count(
                icon: const _DoneSquare(),
                text: S.countDone(s.completedCount),
                count: s.completedCount,
              ),
              const VerticalDivider(width: 1, color: AppColors.divider),
              _Count(
                icon: const IconCircle(icon: Icons.schedule, bg: AppColors.danger, fg: AppColors.dangerInk, radius: AppRadius.buttonSmall),
                text: S.countWaiting(s.pending.length + s.unowned.length),
                count: s.pending.length + s.unowned.length,
              ),
              const VerticalDivider(width: 1, color: AppColors.divider),
              _Count(
                icon: const IconCircle(icon: Icons.description_outlined, bg: AppColors.attention, fg: AppColors.attentionInk, radius: AppRadius.buttonSmall),
                text: S.countNotes(s.notes.length),
                count: s.notes.length,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
        child: rows.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(S.nothingToReport, style: AppText.meta),
              )
            : Column(
                children: [
                  for (var i = 0; i < rows.length; i++)
                    _FlowRow(
                      item: rows[i],
                      source: byUser(rows[i].task?.createdBy),
                      isFirst: i == 0,
                      isLast: i == rows.length - 1,
                      onOpen: rows[i].task == null ? null : () => context.push(Routes.task(rows[i].task!.id)),
                    ),
                ],
              ),
      ),
    ];
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

class _DoneSquare extends StatelessWidget {
  const _DoneSquare();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSize.iconBadge,
      height: AppSize.iconBadge,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.doneStart, AppColors.doneEnd], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(AppRadius.buttonSmall),
      ),
      child: const Icon(Icons.check_rounded, color: AppColors.doneInk, size: AppSize.icon - 2),
    );
  }
}

/// One column of the handoff summary: icon over "12 tamam".
class _Count extends StatelessWidget {
  const _Count({required this.icon, required this.text, required this.count});

  final Widget icon;
  final String text;
  final int count;

  @override
  Widget build(BuildContext context) {
    final rest = text.substring('$count'.length);
    return Expanded(
      child: Semantics(
        label: text,
        child: ExcludeSemantics(
          child: Column(
            children: [
              icon,
              const SizedBox(height: AppSpacing.xs + 2),
              Text.rich(
                TextSpan(
                  text: '$count',
                  style: AppText.bodySm.copyWith(fontWeight: FontWeight.w800),
                  children: [TextSpan(text: rest, style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500))],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlowItem {
  const _FlowItem({required this.kind, required this.icon, required this.meta, required this.text, this.metaColor, this.task});

  final DotKind kind;
  final IconData icon;
  final String meta;
  final Color? metaColor;
  final String text;
  final CareTask? task;
}

/// Timeline row with the source person on the right; tapping opens the record.
class _FlowRow extends StatelessWidget {
  const _FlowRow({required this.item, required this.source, required this.isFirst, required this.isLast, required this.onOpen});

  final _FlowItem item;
  final Member? source;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return TimelineRow(
      isFirst: isFirst,
      isLast: isLast,
      dotSize: AppSize.dotStrip,
      gap: AppSpacing.md,
      minHeight: AppSize.buttonPrimary - 4,
      dot: TimelineDot(kind: item.kind, icon: item.icon, size: AppSize.dotStrip),
      child: Row(
        children: [
          Expanded(child: TimelineText(meta: item.meta, title: item.text, metaColor: item.metaColor)),
          if (source != null)
            Tooltip(
              message: S.sourceOf(source!.name),
              child: InkResponse(
                onTap: onOpen,
                radius: AppSize.buttonInline / 2,
                child: SizedBox.square(
                  dimension: AppSize.buttonInline,
                  child: Center(child: MemberAvatar(name: source!.name, colorHex: source!.color, size: AppSize.iconLarge)),
                ),
              ),
            )
          else if (onOpen != null)
            IconButton(onPressed: onOpen, tooltip: S.source, icon: const Icon(Icons.link, color: AppColors.primaryText)),
        ],
      ),
    );
  }
}
