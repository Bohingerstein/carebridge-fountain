import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/voice.dart';
import '../../core/widgets.dart';
import '../../data/care_repository.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// Mockup 2: write a message, review AI proposals, confirm. Nothing is saved
/// until the user confirms (FR-09).
class AddInfoScreen extends ConsumerStatefulWidget {
  const AddInfoScreen({super.key, this.startVoice = false});

  /// Opened from the panel's mic: start listening right away (FR-19).
  final bool startVoice;

  @override
  ConsumerState<AddInfoScreen> createState() => _AddInfoScreenState();
}

class _AddInfoScreenState extends ConsumerState<AddInfoScreen> {
  final _input = TextEditingController();
  CareMessage? _message;
  Extraction? _extraction;
  List<ProposalItem> _items = [];
  List<String> _questions = [];
  final Set<int> _accepted = {};
  bool _busy = false;
  bool _slow = false;
  bool _voice = false;
  bool _listening = false;
  String? _error;
  Timer? _slowTimer;

  @override
  void dispose() {
    _slowTimer?.cancel();
    _input.dispose();
    super.dispose();
  }

  Future<void> _send(Membership m) async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    if (_listening) await VoiceInput.instance.stop();
    setState(() {
      _busy = true;
      _slow = false;
      _error = null;
    });
    _slowTimer = Timer(const Duration(seconds: 6), () => mounted ? setState(() => _slow = true) : null);
    try {
      final (message, extraction) = await ref.read(careRepositoryProvider).sendMessage(m.recipient.id, text, voice: _voice);
      setState(() {
        _message = message;
        _extraction = extraction;
        _items = extraction.items;
        _questions = extraction.questions;
        _accepted.clear();
        _input.clear();
        _voice = false;
      });
    } catch (_) {
      setState(() => _error = S.aiFailed);
    } finally {
      _slowTimer?.cancel();
      if (mounted) setState(() => _busy = false);
    }
  }

  /// v2: the toggles select rows; the footer button saves the selection, or
  /// every row when nothing is selected ("Hepsini onayla").
  Future<void> _confirm() async {
    final extraction = _extraction;
    if (extraction == null || _busy) return;
    final all = _accepted.isEmpty || _accepted.length == _items.length;
    final chosen = all ? _items : [for (var i = 0; i < _items.length; i++) if (_accepted.contains(i)) _items[i]];
    setState(() => _busy = true);
    try {
      final repo = ref.read(careRepositoryProvider);
      if (chosen.isEmpty) {
        await repo.discardExtraction(extraction.id);
      } else {
        await repo.confirmExtraction(extraction.id, chosen);
        if (chosen.any((i) => i.isAttention)) ref.invalidate(attentionItemsProvider(ref.read(membershipProvider).value!.recipient.id));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.saved(chosen.length))));
      context.pop();
    } catch (_) {
      setState(() => _error = S.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toggle(int index) {
    setState(() => _accepted.contains(index) ? _accepted.remove(index) : _accepted.add(index));
  }

  Future<void> _edit(int index, List<Member> members) async {
    final result = await showModalBottomSheet<_EditResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
      builder: (_) => _EditSheet(item: _items[index], members: members),
    );
    if (result == null) return;
    setState(() {
      if (result.removed) {
        _items = [..._items]..removeAt(index);
        _accepted.clear();
      } else {
        _items = [..._items]..[index] = result.item!;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final membership = ref.watch(membershipProvider).value;
    if (membership == null) return const Scaffold(body: AsyncStateView.loading());
    final members = ref.watch(membersProvider(membership.recipient.id)).value ?? const <Member>[];
    final selected = _accepted.length;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xs),
              child: Row(
                children: [
                  PlainIconButton(icon: Icons.arrow_back, tooltip: S.back, onPressed: () => context.pop()),
                  Expanded(child: Text(S.addInfoTitle, style: AppText.heading.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center)),
                  const SizedBox(width: AppSize.buttonInline),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.sm, AppSpacing.gutter, AppSpacing.xl),
                children: [
                  if (_message != null) _Bubble(message: _message!, author: membership.profile.fullName),
                  if (_busy && _extraction == null) _Thinking(slow: _slow),
                  if (_extraction != null)
                    _ProposalCard(
                      items: _items,
                      members: members,
                      accepted: _accepted,
                      onToggle: _toggle,
                      onEdit: (i) => _edit(i, members),
                    ),
                  if (_extraction != null)
                    for (final q in _questions) _Question(text: q),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Text(_error!, style: AppText.meta.copyWith(color: AppColors.dangerInk)),
                    ),
                ],
              ),
            ),
            FooterBar(
              child: _extraction == null
                  ? _Composer(
                      controller: _input,
                      busy: _busy,
                      listening: _listening,
                      startVoice: widget.startVoice,
                      onVoice: () => _voice = true,
                      onListeningChanged: (v) => setState(() => _listening = v),
                      onSend: () => _send(membership),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.lock_outline, size: AppSize.iconSmall - 4, color: AppColors.inkMuted),
                            const SizedBox(width: AppSpacing.xs + 2),
                            Flexible(child: Text(S.lockNote, style: AppText.meta.copyWith(fontWeight: FontWeight.w600))),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        RaisedPrimaryButton(
                          label: selected == 0 || selected == _items.length ? S.confirmEverything : S.confirmSelected(selected),
                          busy: _busy,
                          onPressed: _items.isEmpty ? null : _confirm,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.author});

  final CareMessage message;
  final String author;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          margin: const EdgeInsets.only(left: AppSpacing.xxl * 2),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(AppRadius.cardLarge),
              topRight: Radius.circular(AppRadius.cardLarge),
              bottomLeft: Radius.circular(AppRadius.cardLarge),
              bottomRight: Radius.circular(AppSpacing.sm),
            ),
          ),
          child: Text(message.body, style: AppText.bodyRegular.copyWith(color: AppColors.onPrimary)),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(message.isVoice ? Icons.mic_none : Icons.edit_outlined, size: AppSpacing.lg, color: AppColors.inkMuted),
            const SizedBox(width: AppSpacing.xs),
            Text(S.messageMeta(author, message.isVoice, S.hhmm(message.createdAt)), style: AppText.meta),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking({required this.slow});

  final bool slow;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const SizedBox.square(dimension: AppSize.icon, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: AppSpacing.md),
          Text(slow ? S.slow : S.thinking, style: AppText.bodyRegular),
        ],
      ),
    );
  }
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({
    required this.items,
    required this.members,
    required this.accepted,
    required this.onToggle,
    required this.onEdit,
  });

  final List<ProposalItem> items;
  final List<Member> members;
  final Set<int> accepted;
  final ValueChanged<int> onToggle;
  final ValueChanged<int> onEdit;

  static String _categoryLabel(AttentionCategory c) => switch (c) {
        AttentionCategory.avoid => S.avoid,
        AttentionCategory.allergy => S.allergy,
        AttentionCategory.noCombine => S.noCombine,
        AttentionCategory.other => S.otherNote,
      };

  /// Small line above the title: when for appointments, type and state otherwise.
  (String, Color?) _meta(ProposalItem item) => switch (item.attentionOp) {
        AttentionOp.add => (
            S.attentionMeta(_categoryLabel(item.attentionCategory ?? AttentionCategory.other), item.attentionSource == AttentionSource.doctor),
            AppColors.attentionInk,
          ),
        AttentionOp.update => (S.attentionUpdate(item.note ?? ''), AppColors.attentionInk),
        AttentionOp.remove => (S.attentionRemove, AppColors.dangerInk),
        null => _taskMeta(item),
      };

  (String, Color?) _taskMeta(ProposalItem item) => switch (item.type) {
        TaskType.appointment => (
            item.dueAt == null ? S.typeAppointment : S.relativeDayTime(item.dueAt!, DateTime.now()).replaceFirst(', ', ' '),
            null,
          ),
        TaskType.supply || TaskType.task => ('${S.typeTask} · ${S.waiting}', AppColors.dangerInk),
        TaskType.observation => ('${S.todayWord} · ${S.typeObservation.toLowerCase()}', AppColors.attentionInk),
        TaskType.reportDeadline => (
            item.dueAt == null ? S.typeReport : '${S.typeReport} · ${S.dayMonthWeekday(item.dueAt!)}',
            AppColors.aiInk,
          ),
      };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppRadius.cardLarge,
      raised: true,
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.mdl, AppSpacing.mdl, AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AiBadge(label: S.aiSuggestion),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(items.isEmpty ? S.nothingFound : S.prepared(items.length), style: AppText.meta)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < items.length; i++)
            _Row(
              item: items[i],
              meta: _meta(items[i]),
              assignee: items[i].type == TaskType.observation || items[i].isAttention
                  ? null
                  : members.where((m) => m.id == items[i].assigneeId).firstOrNull,
              isFirst: i == 0,
              isLast: i == items.length - 1,
              accepted: accepted.contains(i),
              onEdit: () => onEdit(i),
              onToggle: () => onToggle(i),
            ),
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSize.dot + AppSpacing.mdl, AppSpacing.xs, 0, AppSpacing.sm),
              child: Text(S.tapToEdit, style: AppText.meta),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.item,
    required this.meta,
    required this.assignee,
    required this.isFirst,
    required this.isLast,
    required this.accepted,
    required this.onEdit,
    required this.onToggle,
  });

  final ProposalItem item;
  final (String, Color?) meta;
  final Member? assignee;
  final bool isFirst;
  final bool isLast;
  final bool accepted;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final (metaText, metaColor) = meta;
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: TimelineRow(
        isFirst: isFirst,
        isLast: isLast,
        minHeight: AppSize.buttonSimpleMode,
        dot: switch (item.attentionOp) {
          AttentionOp.add => const IconCircle(icon: Icons.shield_outlined, bg: AppColors.attention, fg: AppColors.attentionInk),
          AttentionOp.update => const IconCircle(icon: Icons.edit_outlined, bg: AppColors.attention, fg: AppColors.attentionInk),
          AttentionOp.remove => const IconCircle(icon: Icons.remove_moderator_outlined, bg: AppColors.danger, fg: AppColors.dangerInk),
          null => RecordIcon(type: item.type),
        },
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metaText,
                      style: AppText.timeMeta.copyWith(
                        color: metaColor ?? AppColors.inkMuted,
                        fontWeight: metaColor == null ? FontWeight.w600 : FontWeight.w700,
                      ),
                    ),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(item.title, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                        if (assignee != null) _PersonChip(member: assignee!),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            CheckCircleButton(
              checked: accepted,
              label: accepted ? S.approvedRow(item.title) : S.approveRow(item.title),
              onPressed: onToggle,
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar + name chip for the person an appointment is assigned to.
class _PersonChip extends StatelessWidget {
  const _PersonChip({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xxs, AppSpacing.xxs, AppSpacing.sm, AppSpacing.xxs),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MemberAvatar(name: member.name, colorHex: member.color, size: AppSize.icon - 2, textStyle: AppText.label),
          const SizedBox(width: AppSpacing.xs),
          Text(member.name, style: AppText.meta.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// A clarifying question from the AI; the answer goes into the next message.
class _Question extends StatelessWidget {
  const _Question({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xxs),
            child: Icon(Icons.auto_awesome, size: AppSize.iconSmall, color: AppColors.aiInk),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: AppText.bodyStrong)),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.busy,
    required this.listening,
    required this.startVoice,
    required this.onVoice,
    required this.onListeningChanged,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool busy;
  final bool listening;
  final bool startVoice;
  final VoidCallback onVoice;
  final ValueChanged<bool> onListeningChanged;
  final VoidCallback onSend;

  static final _pill = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.cardLarge),
    borderSide: BorderSide.none,
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            autofocus: !startVoice,
            minLines: 1,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: listening ? S.listening : S.messageHint,
              fillColor: AppColors.background,
              border: _pill,
              enabledBorder: _pill,
              focusedBorder: _pill.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        MicButton(
          controller: controller,
          autoStart: startVoice,
          onVoice: onVoice,
          onListeningChanged: onListeningChanged,
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox.square(
          dimension: AppSize.buttonPrimary,
          child: FilledButton(
            onPressed: busy ? null : onSend,
            style: FilledButton.styleFrom(minimumSize: Size.zero, padding: EdgeInsets.zero, shape: const CircleBorder()),
            child: const Icon(Icons.send_rounded),
          ),
        ),
      ],
    );
  }
}

class _EditResult {
  const _EditResult.updated(this.item) : removed = false;
  const _EditResult.removed() : item = null, removed = true;

  final ProposalItem? item;
  final bool removed;
}

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.item, required this.members});

  final ProposalItem item;
  final List<Member> members;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _title = TextEditingController(text: widget.item.title);
  late DateTime? _due = widget.item.dueAt;
  late String? _assignee = widget.item.assigneeId;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _due ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due ?? DateTime(date.year, date.month, date.day, 9)),
    );
    if (time == null) return;
    setState(() => _due = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final isObservation = widget.item.type == TaskType.observation || widget.item.isAttention;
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
          Text(S.editRecord, style: AppText.heading),
          const SizedBox(height: AppSpacing.lg),
          TextField(controller: _title, decoration: const InputDecoration(labelText: S.title)),
          if (!isObservation) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _pickDue,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(_due == null ? S.noDate : S.relativeDayTime(_due!, DateTime.now())),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String?>(
              initialValue: _assignee,
              decoration: const InputDecoration(labelText: S.typeAssignee),
              items: [
                const DropdownMenuItem(value: null, child: Text(S.noAssignee)),
                for (final m in widget.members) DropdownMenuItem(value: m.id, child: Text(m.name)),
              ],
              onChanged: (v) => setState(() => _assignee = v),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              _EditResult.updated(widget.item.copyWith(
                title: _title.text.trim().isEmpty ? null : _title.text.trim(),
                dueAt: _due,
                clearDue: _due == null,
                assigneeId: _assignee,
                clearAssignee: _assignee == null,
              )),
            ),
            child: const Text(S.save),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => Navigator.pop(context, const _EditResult.removed()),
            child: Text(S.remove, style: AppText.body.copyWith(color: AppColors.dangerInk)),
          ),
        ],
      ),
    );
  }
}
