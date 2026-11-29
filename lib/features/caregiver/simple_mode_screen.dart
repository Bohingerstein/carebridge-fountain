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
          error: (_, _) => AsyncStateView.error(onRetry: () => ref.invalidate(membershipProvider)),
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
          detail: [d.medication.doseText, d.medication.instructions].whereType<String>().join(' · '),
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

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.gutter),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.greetingFor(now, membership.profile.fullName), style: AppText.title),
                  const SizedBox(height: AppSpacing.xs),
                  Text(S.todayCount(items.length, doneCount), style: AppText.meta),
                ],
              ),
            ),
            PopupMenuButton<void>(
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
        const SizedBox(height: AppSpacing.xl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          decoration: BoxDecoration(
            color: AppColors.attention,
            borderRadius: BorderRadius.circular(AppRadius.inner),
            border: Border.all(color: AppColors.attentionInk.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.shield_outlined, color: AppColors.attentionInk),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.attentionShort, style: AppText.body.copyWith(color: AppColors.attentionInk)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(attention.map((i) => i.text).join(' · '),
                        style: AppText.bodyRegular.copyWith(color: AppColors.attentionInk)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.cardGap),
        if (current == null && items.isNotEmpty) AppCard(child: Text(S.allDone, style: AppText.body)),
        for (final item in items) ...[
          if (item == current)
            _CurrentCard(
              item: item,
              label: item.at.isBefore(now.add(_nowWindow)) ? S.now : S.next,
              onDone: () => markDone(item),
              onNote: () => _addNote(context, ref, rid),
              onVoiceNote: () => _addNote(context, ref, rid, voice: true),
            )
          else
            _CompactCard(item: item),
          const SizedBox(height: AppSpacing.cardGap),
        ],
      ],
    );
  }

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

class _CompactCard extends StatelessWidget {
  const _CompactCard({required this.item});

  final _Item item;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: AppSize.iconBadge,
            height: AppSize.iconBadge,
            decoration: BoxDecoration(
              color: item.isDone ? AppColors.success : AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(item.isDone ? Icons.check : Icons.schedule,
                color: item.isDone ? AppColors.successInk : AppColors.primaryText),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: AppText.heading),
                Text(
                  item.isDone ? S.doneAt(item.doneAt == null ? '' : S.hhmm(item.doneAt!)) : S.hhmm(item.at),
                  style: AppText.body.copyWith(color: item.isDone ? AppColors.successInk : AppColors.primaryText),
                ),
              ],
            ),
          ),
        ],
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
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${S.hhmm(item.at)} · $label', style: AppText.body.copyWith(color: AppColors.primaryText)),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              RecordIcon(type: item.dose != null ? TaskType.supply : TaskType.task, size: AppSize.avatarLarge),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(item.title, style: AppText.titleSm)),
            ],
          ),
          if (item.detail != null && item.detail!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(item.detail!, style: AppText.bodyRegular.copyWith(color: AppColors.inkMuted)),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: AppSize.buttonSimpleMode,
            child: FilledButton.icon(
              onPressed: onDone,
              icon: const Icon(Icons.check),
              label: Text(S.done, style: AppText.heading.copyWith(color: AppColors.onPrimary)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onNote,
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(AppSize.buttonInline)),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text(S.note),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onVoiceNote,
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(AppSize.buttonInline)),
                  icon: const Icon(Icons.mic_none),
                  label: const Text(S.voiceNoteButton),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
