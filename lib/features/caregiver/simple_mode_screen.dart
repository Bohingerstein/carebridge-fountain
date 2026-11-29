import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/voice.dart';
import '../../core/widgets.dart';
import '../../data/care_repository.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// Mockup 4 (FR-18): today's work only, attention first, one tap "Yapıldı", no bottom navigation.
class SimpleModeScreen extends ConsumerWidget {
  const SimpleModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipProvider);
    return Scaffold(
      body: SafeArea(
        child: membership.when(
          loading: () => const AsyncStateView.loading(),
          error: (_, _) => AsyncStateView.error(onRetry: () => ref.invalidate(membershipForUserProvider)),
          data: (m) => m == null ? const AsyncStateView.loading() : _SimpleMode(membership: m),
        ),
      ),
    );
  }
}

/// A dose or a task, unified for the caregiver list.
class _Item {
  const _Item({required this.at, required this.title, required this.isDone, this.doneAt, this.detail, this.dose, this.task});

  final DateTime at;
  final String title;
  final bool isDone;
  final DateTime? doneAt;
  final String? detail;
  final DoseSlot? dose;
  final CareTask? task;
}

class _SimpleMode extends ConsumerWidget {
  const _SimpleMode({required this.membership});

  final Membership membership;

  static const _nowWindow = Duration(minutes: 30);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rid = membership.recipient.id;
    final attention = ref.watch(attentionItemsProvider(rid)).value ?? const <AttentionItem>[];
    final doses = ref.watch(todayDosesProvider(rid)).value ?? const <DoseSlot>[];
    final tasks = ref.watch(tasksProvider(rid)).value ?? const <CareTask>[];
    final now = DateTime.now();

    final items = <_Item>[
      for (final d in doses)
        _Item(
          at: d.scheduledAt,
          title: d.medication.name,
          isDone: d.status != null,
          doneAt: d.log?.markedAt,
          detail: [d.medication.purpose, d.medication.instructions].whereType<String>().join(' · '),
          dose: d,
        ),
      for (final t in tasks)
        if (t.dueAt != null && DateUtils.isSameDay(t.dueAt, now) && t.status != TaskStatus.cancelled)
          _Item(at: t.dueAt!, title: t.title, isDone: t.status == TaskStatus.done, doneAt: t.completedAt, detail: t.note, task: t),
    ]..sort((a, b) => a.at.compareTo(b.at));
    final current = items.where((i) => !i.isDone).firstOrNull;
    final doneCount = items.where((i) => i.isDone).length;

    Future<void> markDone(_Item item) async {
      final repo = ref.read(careRepositoryProvider);
      try {
        if (item.dose != null) await repo.markDose(rid, item.dose!, DoseStatus.given);
        if (item.task != null) await repo.completeTask(item.task!.id);
      } catch (_) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.genericError)));
      }
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppSize.simpleModeMaxTextScale,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.xl - 2, AppSpacing.gutter, AppSpacing.xl),
        children: [
          Row(
            children: [
              Semantics(
                label: S.todayCount(items.length, doneCount),
                child: ProgressRing(
                  value: items.isEmpty ? 0 : doneCount / items.length,
                  size: AppSize.ringSimple,
                  stroke: AppSize.ringSimpleStroke,
                  center: ExcludeSemantics(child: RingCount(done: doneCount, total: items.length, large: false)),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  '${S.greetingFor(now, '').trim()}\n${membership.profile.fullName}',
                  style: AppText.titleLg,
                ),
              ),
              PopupMenuButton<void>(
                tooltip: S.logout,
                child: MemberAvatar(name: membership.profile.fullName, colorHex: membership.profile.color),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    onTap: () => ref.read(authRepositoryProvider).signOut(),
                    child: const Text(S.logout),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (attention.isNotEmpty) _AttentionGrid(items: attention),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
              child: items[i] == current
                  ? TimelineRow(
                      isFirst: i == 0,
                      isLast: i == items.length - 1,
                      dotSize: AppSize.dotSimple,
                      alignTop: true,
                      dot: TimelineDot(kind: DotKind.now, icon: _iconFor(items[i]), size: AppSize.dotSimple),
                      child: _CurrentCard(
                        item: items[i],
                        label: items[i].at.isBefore(now.add(_nowWindow)) ? S.now : S.next,
                        onDone: () => markDone(items[i]),
                        onNote: () => _addNote(context, ref, rid),
                        onVoiceNote: () => _addNote(context, ref, rid, voice: true),
                      ),
                    )
                  : TimelineRow(
                      isFirst: i == 0,
                      isLast: i == items.length - 1,
                      dotSize: AppSize.dotSimple,
                      dot: TimelineDot(
                        kind: items[i].isDone ? DotKind.done : DotKind.upcoming,
                        icon: _iconFor(items[i]),
                        size: AppSize.dotSimple,
                      ),
                      child: _CompactRow(item: items[i]),
                    ),
            ),
          if (current == null && items.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lgx),
              decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(AppRadius.tile)),
              child: Text(
                S.allDone,
                textAlign: TextAlign.center,
                style: AppText.titleSm.copyWith(color: AppColors.successInk),
              ),
            ),
        ],
      ),
    );
  }

  static IconData _iconFor(_Item item) => item.dose != null
      ? Icons.medication_outlined
      : switch (item.task?.type) {
          TaskType.appointment => Icons.calendar_today_outlined,
          TaskType.supply => Icons.inventory_2_outlined,
          TaskType.observation => Icons.visibility_outlined,
          TaskType.reportDeadline => Icons.description_outlined,
          _ => Icons.check_circle_outline,
        };

  Future<void> _addNote(BuildContext context, WidgetRef ref, String rid, {bool voice = false}) async {
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
      builder: (_) => _NoteSheet(voice: voice),
    );
    if (text == null || text.isEmpty) return;
    try {
      await ref.read(careRepositoryProvider).addObservation(rid, text);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.noteSaved)));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.genericError)));
    }
  }
}

/// Owns its controller so it is disposed only after the sheet's closing animation.
/// With [voice] it starts dictating at once (FR-19); the text stays editable.
class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.voice});

  final bool voice;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  final _controller = TextEditingController();
  bool _listening = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_listening) await VoiceInput.instance.stop();
    if (mounted) Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        AppSpacing.xl,
        AppSpacing.gutter,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(S.note, style: AppText.heading),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  autofocus: !widget.voice,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  style: AppText.bodyRegular,
                  decoration: InputDecoration(hintText: _listening ? S.listening : S.noteHint),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              MicButton(
                controller: _controller,
                autoStart: widget.voice,
                size: AppSize.buttonInline,
                onListeningChanged: (v) => setState(() => _listening = v),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(onPressed: _save, child: const Text(S.save)),
        ],
      ),
    );
  }
}

/// Dikkat items as large amber tiles (mockup 04). Tiles size to their text and wrap,
/// so a long item takes a full row instead of breaking words in a half-width tile.
class _AttentionGrid extends StatelessWidget {
  const _AttentionGrid({required this.items});

  final List<AttentionItem> items;

  static IconData _icon(AttentionCategory c) => switch (c) {
        AttentionCategory.avoid => Icons.no_food_outlined,
        AttentionCategory.allergy => Icons.shield_outlined,
        AttentionCategory.noCombine => Icons.medication_outlined,
        _ => Icons.info_outline,
      };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: S.attentionList,
      container: true,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: AppSpacing.sm + 2,
          runSpacing: AppSpacing.sm + 2,
          children: [for (final item in items) _tile(item)],
        ),
      ),
    );
  }

  Widget _tile(AttentionItem item) => Container(
        constraints: const BoxConstraints(minHeight: AppSize.buttonSimpleMode),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdl, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.attention,
          borderRadius: BorderRadius.circular(AppRadius.tile - 2),
          border: Border.all(color: AppColors.attentionInk.withValues(alpha: 0.2), width: AppSize.lineWidth),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon(item.category), color: AppColors.attentionInk, size: AppSize.iconLarge),
            const SizedBox(width: AppSpacing.sm + 2),
            Flexible(child: Text(item.text, style: AppText.bodyLg.copyWith(color: AppColors.attentionInk))),
          ],
        ),
      );
}

/// Done or upcoming item next to its dot: "08:00  İlaç".
class _CompactRow extends StatelessWidget {
  const _CompactRow({required this.item});

  final _Item item;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: item.isDone
          ? '${item.title}, ${S.doneAt(item.doneAt == null ? S.hhmm(item.at) : S.hhmm(item.doneAt!))}'
          : '${S.hhmm(item.at)} ${item.title}',
      child: ExcludeSemantics(
        // Time stays in its own column; a long title wraps beside it, never under it.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.hhmm(item.at),
              style: AppText.bodyLg.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.inkMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: AppSpacing.mdl),
            Expanded(
              child: Text(item.title, style: AppText.bodyLg.copyWith(color: item.isDone ? AppColors.ink : AppColors.neutralInk)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentCard extends StatelessWidget {
  const _CurrentCard({
    required this.item,
    required this.label,
    required this.onDone,
    required this.onNote,
    required this.onVoiceNote,
  });

  final _Item item;
  final String label;
  final VoidCallback onDone;
  final VoidCallback onNote;
  final VoidCallback onVoiceNote;

  @override
  Widget build(BuildContext context) {
    final secondary = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(AppSize.buttonPrimary),
      side: const BorderSide(color: AppColors.outline, width: AppSize.lineWidth),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.inner)),
      textStyle: AppText.bodyLg.copyWith(fontWeight: FontWeight.w700),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: const [BoxShadow(color: AppColors.shadowCard, blurRadius: 28, offset: Offset(0, 12))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${S.hhmm(item.at)} · ${label.toLowerCase()}',
            style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w700, color: AppColors.primaryText),
          ),
          Text(item.title, style: AppText.title),
          if (item.detail != null && item.detail!.isNotEmpty)
            Text(item.detail!, style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w700, color: AppColors.attentionInk)),
          const SizedBox(height: AppSpacing.md),
          RaisedPrimaryButton(
            label: S.done,
            icon: Icons.check_rounded,
            height: AppSize.buttonSimpleMode,
            onPressed: onDone,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onNote,
                  style: secondary,
                  icon: const Icon(Icons.edit_outlined),
                  label: const FittedBox(fit: BoxFit.scaleDown, child: Text(S.note, maxLines: 1)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onVoiceNote,
                  style: secondary,
                  icon: const Icon(Icons.mic_none),
                  label: const FittedBox(fit: BoxFit.scaleDown, child: Text(S.voiceNoteButton, maxLines: 1)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
