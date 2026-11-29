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

/// Mockup sade/01: day ring summary, attention strip, next item, message bar
/// and the "Bugünün planı" drawer with today's timeline.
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

enum _State { done, pending, unowned, missed, skipped }

/// One item of today's plan: a dose or a task.
class _Entry {
  const _Entry({
    required this.at,
    required this.title,
    required this.state,
    required this.icon,
    this.person,
    this.personLabel,
    this.task,
  });

  /// Null for open tasks without a date (shown last, "Sahipsiz").
  final DateTime? at;
  final String title;
  final _State state;
  final IconData icon;
  final Member? person;
  final String? personLabel;
  final CareTask? task;

  bool get isOpen => state == _State.pending || state == _State.unowned;
}

class _Panel extends ConsumerStatefulWidget {
  const _Panel({required this.membership});

  final Membership membership;

  @override
  ConsumerState<_Panel> createState() => _PanelState();
}

class _PanelState extends ConsumerState<_Panel> {
  bool _open = false;

  static IconData _taskIcon(TaskType t) => switch (t) {
        TaskType.appointment => Icons.calendar_today_outlined,
        TaskType.supply => Icons.inventory_2_outlined,
        TaskType.observation => Icons.description_outlined,
        TaskType.reportDeadline => Icons.description_outlined,
        TaskType.task => Icons.check_circle_outline,
      };

  @override
  Widget build(BuildContext context) {
    final membership = widget.membership;
    final recipient = membership.recipient;
    final rid = recipient.id;
    final relation = recipient.relationLabel ?? recipient.name;
    final attention = ref.watch(attentionItemsProvider(rid)).value ?? const <AttentionItem>[];
    final members = ref.watch(membersProvider(rid)).value ?? const <Member>[];
    final schedule = ref.watch(scheduleProvider(rid)).value ?? const <Handover>[];
    final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
    ref.watch(todayProvider);
    // Re-evaluated every minute: the responsible member changes at handover times.
    final responsible = responsibleNow(schedule, members, now);
    final doses = ref.watch(todayDosesProvider(rid));
    final tasks = ref.watch(tasksProvider(rid));

    Member? byUser(String? id) => members.where((m) => m.userId == id).firstOrNull;
    Member? byMember(String? id) => members.where((m) => m.id == id).firstOrNull;

    final today = <_Entry>[];
    final later = <_Entry>[];
    for (final d in doses.value ?? const <DoseSlot>[]) {
      final marker = byUser(d.log?.markedBy);
      today.add(_Entry(
        at: d.scheduledAt,
        title: d.medication.purpose ?? d.medication.name,
        icon: Icons.medication_outlined,
        state: switch (d.status) {
          DoseStatus.given => _State.done,
          DoseStatus.notGiven => _State.missed,
          DoseStatus.skipped => _State.skipped,
          null => _State.pending,
        },
        person: marker,
        personLabel: marker == null ? null : S.did(marker.name),
      ));
    }
    for (final t in tasks.value ?? const <CareTask>[]) {
      if (t.status == TaskStatus.cancelled) continue;
      final isToday = t.dueAt != null && DateUtils.isSameDay(t.dueAt, now);
      final owner = byMember(t.assigneeId);
      final entry = _Entry(
        at: t.dueAt,
        title: t.title,
        icon: _taskIcon(t.type),
        task: t,
        state: t.status == TaskStatus.done
            ? _State.done
            : owner == null
                ? _State.unowned
                : _State.pending,
        person: t.status == TaskStatus.done ? byUser(t.completedBy) : owner,
        personLabel: t.status == TaskStatus.done
            ? (byUser(t.completedBy) == null ? null : S.did(byUser(t.completedBy)!.name))
            : (owner == null ? null : S.willDo(owner.name)),
      );
      if (isToday) {
        today.add(entry);
      } else if (t.isPending && owner == null) {
        // Unowned work belongs to today's plan until someone takes it.
        today.add(entry);
      } else if (t.isPending) {
        later.add(entry);
      }
    }
    int byTime(_Entry a, _Entry b) => (a.at ?? DateTime(9999)).compareTo(b.at ?? DateTime(9999));
    today.sort(byTime);
    later.sort(byTime);

    final done = today.where((e) => !e.isOpen).length;
    final waiting = today.where((e) => e.state == _State.pending).length;
    final unowned = today.where((e) => e.state == _State.unowned).length;
    final next = today.where((e) => e.state == _State.pending && e.at != null && !e.at!.isBefore(now)).firstOrNull ??
        today.where((e) => e.state == _State.pending).firstOrNull;
    final loading = doses.isLoading || tasks.isLoading;

    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          const GradientHeaderBackground(height: AppSize.header + AppSpacing.lg, solidHeight: AppSize.headerSolid),
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(medicationsProvider(rid));
                ref.invalidate(membersProvider(rid));
                ref.invalidate(attentionItemsProvider(rid));
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.lg, AppSpacing.gutter, _Drawer.collapsedHeight + AppSpacing.xl),
                children: [
                  _Header(recipient: recipient, relation: relation, responsible: responsible, members: members),
                  const SizedBox(height: AppSpacing.mdl),
                  _HandoffBanner(membership: membership, members: members),
                  AppCard(
                    radius: AppRadius.cardLarge,
                    raised: true,
                    padding: const EdgeInsets.all(AppSpacing.lgx),
                    child: Column(
                      children: [
                        if (loading)
                          const LinearProgressIndicator()
                        else
                          Row(
                            children: [
                              Semantics(
                                label: S.todaySummary(done, today.length),
                                child: ProgressRing(
                                  value: today.isEmpty ? 0 : done / today.length,
                                  center: ExcludeSemantics(
                                    child: RingCount(done: done, total: today.length, caption: S.todayLower),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.lg + 4),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _Legend(mark: const _SolidDot(), count: done, word: S.countDone(done)),
                                    const SizedBox(height: AppSpacing.md),
                                    _Legend(mark: const _RingDot(), count: waiting, word: S.countWaiting(waiting)),
                                    const SizedBox(height: AppSpacing.md),
                                    _Legend(mark: const DashedRing(), count: unowned, word: S.countUnowned(unowned)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: AppSpacing.mdl),
                        AttentionStrip(items: attention, onTap: () => _showAttention(context, attention)),
                      ],
                    ),
                  ),
                  if (next != null) ...[
                    const SizedBox(height: AppSpacing.mdl),
                    _NextCard(entry: next),
                  ],
                  if (membership.canWrite) ...[
                    const SizedBox(height: AppSpacing.mdl),
                    _MessageBar(
                      onTap: () => context.push(Routes.addInfo),
                      onMic: () => context.push(Routes.addInfoVoice),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_open)
            Positioned.fill(
              child: Semantics(
                button: true,
                label: S.closeDrawer,
                child: GestureDetector(
                  onTap: () => setState(() => _open = false),
                  child: const ColoredBox(color: AppColors.scrim),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            top: _open ? constraints.maxHeight * 0.14 : null,
            child: _Drawer(
              open: _open,
              entries: today,
              later: later,
              now: now,
              canClaim: membership.canWrite,
              onToggle: () => setState(() => _open = !_open),
              onClaim: (t) => _claim(t),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _claim(CareTask task) async {
    try {
      await ref.read(careRepositoryProvider).claimTask(task.id, widget.membership.memberId);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.genericError)));
    }
  }

  Future<void> _showAttention(BuildContext context, List<AttentionItem> items) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.cardLarge))),
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.gutter),
            child: AttentionCard(items: items),
          ),
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.recipient, required this.relation, required this.responsible, required this.members});

  final CareRecipient recipient;
  final String relation;
  final Member? responsible;
  final List<Member> members;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.buttonPrimary - 4),
      child: Row(
        children: [
          MemberAvatar(name: recipient.name, color: AppColors.recipientAvatar, size: AppSize.avatarLarge - 4),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(relation, style: AppText.titleSm.copyWith(color: AppColors.onPrimary)),
                if (responsible != null)
                  Row(
                    children: [
                      const Icon(Icons.swap_horiz, size: AppSize.iconSmall - 4, color: AppColors.headerSubtle),
                      const SizedBox(width: AppSpacing.xs + 2),
                      Flexible(
                        child: Text(S.thisWeekAt(responsible!.name), style: AppText.caption.copyWith(color: AppColors.headerSubtle)),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          NotificationBell(members: members),
        ],
      ),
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
      padding: const EdgeInsets.only(bottom: AppSpacing.mdl),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: () => context.push(Routes.handoff(mine.id)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.mdl),
            child: Row(
              children: [
                const IconCircle(icon: Icons.swap_horiz, bg: AppColors.success, fg: AppColors.successInk, size: AppSize.buttonInline),
                const SizedBox(width: AppSpacing.mdl),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.handoffReady, style: AppText.bodyStrong.copyWith(color: AppColors.successInk)),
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

class _SolidDot extends StatelessWidget {
  const _SolidDot();

  @override
  Widget build(BuildContext context) => Container(
        width: AppSize.legendDot,
        height: AppSize.legendDot,
        decoration: const BoxDecoration(color: AppColors.ringEnd, shape: BoxShape.circle),
      );
}

class _RingDot extends StatelessWidget {
  const _RingDot();

  @override
  Widget build(BuildContext context) => Container(
        width: AppSize.legendDot,
        height: AppSize.legendDot,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.primary, width: 3)),
      );
}

/// "● 3 tamam" next to the ring: shape + number + word, never color alone.
class _Legend extends StatelessWidget {
  const _Legend({required this.mark, required this.count, required this.word});

  final Widget mark;
  final int count;
  final String word;

  @override
  Widget build(BuildContext context) {
    final rest = word.substring('$count'.length);
    return Row(
      children: [
        mark,
        const SizedBox(width: AppSpacing.sm + 2),
        Flexible(
          child: Text.rich(
            TextSpan(
              text: '$count',
              style: AppText.bodyStrong,
              children: [TextSpan(text: rest, style: AppText.bodyRegular.copyWith(color: AppColors.inkMuted))],
            ),
          ),
        ),
      ],
    );
  }
}

class _NextCard extends StatelessWidget {
  const _NextCard({required this.entry});

  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    final task = entry.task;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.primary, width: AppSize.lineWidth),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: task == null ? null : () => context.push(Routes.task(task.id)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.mdl),
          child: Row(
            children: [
              IconCircle(icon: entry.icon, bg: AppColors.primarySoft, fg: AppColors.primaryText, size: AppSize.buttonInline),
              const SizedBox(width: AppSpacing.mdl),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.at == null ? S.nextUp : '${S.nextUp} · ${S.hhmm(entry.at!)}',
                      style: AppText.meta.copyWith(color: AppColors.primaryText, fontWeight: FontWeight.w800),
                    ),
                    Text(entry.title, style: AppText.heading.copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              if (entry.person != null)
                Semantics(
                  label: entry.personLabel,
                  child: MemberAvatar(name: entry.person!.name, colorHex: entry.person!.color, size: AppSize.dotStrip - 2),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Konuş ya da yaz" pill; opens the AI screen. The mic opens it listening.
class _MessageBar extends StatelessWidget {
  const _MessageBar({required this.onTap, required this.onMic});

  final VoidCallback onTap;
  final VoidCallback onMic;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.pill), boxShadow: softShadow),
      child: Material(
        color: AppColors.surface,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.xs + 2, AppSpacing.xs + 2, AppSpacing.xs + 2),
            child: Row(
              children: [
                Expanded(child: Text(S.talkOrWrite, style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: AppColors.inkMuted))),
                Container(
                  width: AppSize.buttonInline,
                  height: AppSize.buttonInline,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: AppColors.primaryHalo, spreadRadius: AppSize.halo)],
                  ),
                  child: IconButton(
                    onPressed: onMic,
                    tooltip: S.speak,
                    icon: const Icon(Icons.mic_none, color: AppColors.onPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom drawer: collapsed shows a 5-dot strip, open shows the whole day.
class _Drawer extends StatelessWidget {
  const _Drawer({
    required this.open,
    required this.entries,
    required this.later,
    required this.now,
    required this.canClaim,
    required this.onToggle,
    required this.onClaim,
  });

  static const collapsedHeight = 176.0;

  final bool open;
  final List<_Entry> entries;
  final List<_Entry> later;
  final DateTime now;
  final bool canClaim;
  final VoidCallback onToggle;
  final ValueChanged<CareTask> onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.cardLarge)),
        boxShadow: [BoxShadow(color: AppColors.shadowCard, blurRadius: 30, offset: Offset(0, -10))],
      ),
      padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, 0, AppSpacing.gutter, AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm + 2, bottom: AppSpacing.xs),
                child: Column(
                  children: [
                    Container(
                      width: AppSize.handleWidth,
                      height: AppSize.handleHeight,
                      decoration: BoxDecoration(color: AppColors.handle, borderRadius: BorderRadius.circular(AppRadius.pill)),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppSize.iconLarge + 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(S.todaysPlan, style: AppText.heading.copyWith(fontWeight: FontWeight.w800))),
                          Text(open ? S.close : S.open, style: AppText.caption.copyWith(color: AppColors.primaryText, fontWeight: FontWeight.w700)),
                          Icon(open ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up, color: AppColors.primaryText, size: AppSize.iconSmall + 2),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!open)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
              child: entries.isEmpty
                  ? Text(S.nothingToday, style: AppText.meta)
                  : _Strip(entries: _window(entries), now: now),
            )
          else
            Expanded(child: _FullPlan(entries: entries, later: later, now: now, canClaim: canClaim, onClaim: onClaim)),
        ],
      ),
    );
  }

  /// Five items around now: what just happened and what comes next.
  static List<_Entry> _window(List<_Entry> all) {
    if (all.length <= 5) return all;
    final firstOpen = all.indexWhere((e) => e.isOpen);
    final start = (firstOpen < 0 ? all.length - 5 : firstOpen - 2).clamp(0, all.length - 5);
    return all.sublist(start, start + 5);
  }
}

DotKind _kindFor(_Entry e, bool isNext) => switch (e.state) {
      _State.done => DotKind.done,
      _State.missed => DotKind.notGiven,
      _State.skipped => DotKind.skipped,
      _State.unowned => DotKind.unowned,
      _State.pending => isNext ? DotKind.next : DotKind.upcoming,
    };

class _Strip extends StatelessWidget {
  const _Strip({required this.entries, required this.now});

  final List<_Entry> entries;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final firstPending = entries.indexWhere((e) => e.state == _State.pending);
    final lastDone = entries.lastIndexWhere((e) => !e.isOpen);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, c) {
          final cell = c.maxWidth / entries.length;
          final lineStart = cell / 2;
          final lineEnd = c.maxWidth - cell / 2;
          final doneEnd = lastDone < 0 ? lineStart : lineStart + cell * lastDone;
          return Stack(
            children: [
              Positioned(
                left: lineStart,
                width: (lineEnd - lineStart).clamp(0, double.infinity),
                top: AppSize.dotStrip / 2 - 1,
                height: AppSize.lineWidth,
                child: const ColoredBox(color: AppColors.line),
              ),
              Positioned(
                left: lineStart,
                width: (doneEnd - lineStart).clamp(0, double.infinity),
                top: AppSize.dotStrip / 2 - 1,
                height: AppSize.lineWidth,
                child: const ColoredBox(color: AppColors.ringEnd),
              ),
              Row(
                children: [
                  for (var i = 0; i < entries.length; i++)
                    Expanded(
                      child: Column(
                        children: [
                          TimelineDot(kind: _kindFor(entries[i], i == firstPending), icon: entries[i].icon, size: AppSize.dotStrip),
                          const SizedBox(height: AppSpacing.xs + 2),
                          Text(
                            entries[i].state == _State.unowned && entries[i].at == null
                                ? S.unowned
                                : entries[i].at == null
                                    ? '—'
                                    : S.hhmm(entries[i].at!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.timeMeta.copyWith(
                              color: i == firstPending
                                  ? AppColors.primaryText
                                  : entries[i].state == _State.unowned
                                      ? AppColors.dangerInk
                                      : AppColors.inkMuted,
                              fontWeight: i == firstPending ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FullPlan extends StatelessWidget {
  const _FullPlan({required this.entries, required this.later, required this.now, required this.canClaim, required this.onClaim});

  final List<_Entry> entries;
  final List<_Entry> later;
  final DateTime now;
  final bool canClaim;
  final ValueChanged<CareTask> onClaim;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    final firstPending = entries.indexWhere((e) => e.state == _State.pending);
    var nowShown = false;
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      if (!nowShown && (e.at == null || e.at!.isAfter(now))) {
        rows.add(const _NowLine());
        nowShown = true;
      }
      rows.add(_PlanRow(
        entry: e,
        kind: _kindFor(e, i == firstPending),
        isFirst: i == 0,
        isLast: i == entries.length - 1,
        onClaim: canClaim && e.state == _State.unowned && e.task != null ? () => onClaim(e.task!) : null,
      ));
    }
    if (!nowShown && entries.isNotEmpty) rows.add(const _NowLine());

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(S.nothingToday, style: AppText.meta),
          ),
        ...rows,
        if (later.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs),
            child: Divider(height: AppSpacing.lg, color: AppColors.divider),
          ),
          for (final e in later) _LaterRow(entry: e, now: now),
        ],
      ],
    );
  }
}

class _NowLine extends StatelessWidget {
  const _NowLine();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: S.now,
      child: ExcludeSemantics(
        child: SizedBox(
          height: AppSize.iconLarge,
          child: Row(
            children: [
              SizedBox(
                width: AppSize.dot,
                child: Center(
                  child: Container(
                    width: AppSize.legendDot,
                    height: AppSize.legendDot,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: AppColors.primaryHalo, spreadRadius: AppSize.halo)],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.mdl),
              Expanded(
                child: Container(
                  height: AppSize.lineWidth,
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppRadius.pill)),
                ),
              ),
              const SizedBox(width: AppSpacing.mdl),
              Text(S.now, style: AppText.meta.copyWith(color: AppColors.primaryText, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.entry, required this.kind, required this.isFirst, required this.isLast, this.onClaim});

  final _Entry entry;
  final DotKind kind;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final (String meta, Color? metaColor) = switch (e.state) {
      _State.unowned => (e.at == null ? S.unowned : '${S.hhmm(e.at!)} · ${S.unowned.toLowerCase()}', AppColors.dangerInk),
      _State.missed => ('${S.hhmm(e.at!)} · ${S.statusNotGiven.toLowerCase()}', AppColors.dangerInk),
      _State.skipped => ('${S.hhmm(e.at!)} · ${S.statusSkipped.toLowerCase()}', null),
      _ => (e.at == null ? '—' : S.hhmm(e.at!), null),
    };
    return InkWell(
      onTap: e.task == null ? null : () => context.push(Routes.task(e.task!.id)),
      child: TimelineRow(
        isFirst: isFirst,
        isLast: isLast,
        dot: TimelineDot(kind: kind, icon: e.icon),
        child: Row(
          children: [
            Expanded(child: TimelineText(meta: meta, title: e.title, metaColor: metaColor)),
            if (onClaim != null)
              FilledButton(
                onPressed: onClaim,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.dangerSolid,
                  minimumSize: const Size(0, AppSize.buttonInline),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.buttonSmall)),
                  textStyle: AppText.bodySm.copyWith(fontWeight: FontWeight.w800),
                ),
                child: const Text(S.claimShort),
              )
            else if (e.person != null)
              Semantics(
                label: e.personLabel,
                child: MemberAvatar(name: e.person!.name, colorHex: e.person!.color, size: AppSize.avatarSmall),
              ),
          ],
        ),
      ),
    );
  }
}

/// Owned work after today: "Yarın 10:00 Doktor (M)".
class _LaterRow extends StatelessWidget {
  const _LaterRow({required this.entry, required this.now});

  final _Entry entry;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    return InkWell(
      onTap: e.task == null ? null : () => context.push(Routes.task(e.task!.id)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.buttonInline),
        child: Row(
          children: [
            IconCircle(icon: e.icon, bg: AppColors.primarySoft, fg: AppColors.primaryText, size: AppSize.iconLarge),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Text(
                e.at == null ? e.title : '${S.relativeDayTime(e.at!, now).replaceFirst(', ', ' ')} · ${e.title}',
                style: AppText.bodySm,
              ),
            ),
            if (e.person != null)
              Semantics(
                label: e.personLabel,
                child: MemberAvatar(name: e.person!.name, colorHex: e.person!.color, size: AppSize.iconLarge),
              ),
          ],
        ),
      ),
    );
  }
}
