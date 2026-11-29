import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/care_repository.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

enum _MedsView { program, medications }

/// Mockup 6: today's doses; Verildi / Verilmedi / Atlandı on the doses that are due (FR-12).
/// A second view lists the medications themselves (DESIGN.md Ek E).
class MedicationsScreen extends ConsumerStatefulWidget {
  const MedicationsScreen({super.key});

  @override
  ConsumerState<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends ConsumerState<MedicationsScreen> {
  /// Doses due within this window show the three marking buttons inline.
  static const _dueWindow = Duration(minutes: 60);

  _MedsView _view = _MedsView.program;

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(membershipProvider).value;
    if (m == null) return const AsyncStateView.loading();
    final rid = m.recipient.id;
    final doses = ref.watch(todayDosesProvider(rid));
    ref.watch(minuteClockProvider);
    final missed = missedCriticalDoses(doses.value ?? const [], DateTime.now());
    final members = ref.watch(membersProvider(rid)).value ?? const <Member>[];

    final now = DateTime.now();
    final attention = ref.watch(attentionItemsProvider(rid)).value ?? const <AttentionItem>[];
    Member? memberOf(String? userId) => members.where((x) => x.userId == userId).firstOrNull;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => ref.invalidate(medicationsProvider(rid)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.lg, AppSpacing.gutter, AppSpacing.xl),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.tabMedications, style: AppText.title),
                      Text(
                        S.medsSubtitle(m.recipient.relationLabel ?? m.recipient.name, now),
                        style: AppText.caption.copyWith(color: AppColors.inkMuted),
                      ),
                    ],
                  ),
                ),
                if (m.isOrganizer)
                  PlainIconButton(
                    icon: Icons.add,
                    tooltip: S.addMedication,
                    color: AppColors.primaryText,
                    onPressed: () => _addMedication(rid),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _ViewSelector(value: _view, warnings: missed.length, onChanged: (v) => setState(() => _view = v)),
            const SizedBox(height: AppSpacing.md),
            if (_view == _MedsView.medications) ...[
              for (final slot in missed) ...[
                _MissedDoseBanner(slot: slot),
                const SizedBox(height: AppSpacing.sm + 2),
              ],
              if (attention.isNotEmpty) ...[
                AttentionStrip(items: attention),
                const SizedBox(height: AppSpacing.sm + 2),
              ],
              ref.watch(medicationsProvider(rid)).when(
                    loading: () => const AppCard(child: LinearProgressIndicator()),
                    error: (_, _) => AsyncStateView.error(onRetry: () => ref.invalidate(medicationsProvider(rid))),
                    data: (meds) => _MedicationList(
                      meds: meds,
                      onRemove: m.isOrganizer ? (med) => _removeMedication(rid, med) : null,
                    ),
                  ),
              const SizedBox(height: AppSpacing.md),
              const _Footnote(text: S.medsEnteredBy),
            ] else
              doses.when(
                loading: () => const AppCard(child: LinearProgressIndicator()),
                error: (_, _) => AsyncStateView.error(onRetry: () => ref.invalidate(medicationsProvider(rid))),
                data: (slots) {
                  final missedIds = {for (final s in missed) '${s.medication.id}${s.scheduledAt}'};
                  bool isMissed(DoseSlot s) => missedIds.contains('${s.medication.id}${s.scheduledAt}');
                  final firstDue = slots.indexWhere((s) => s.status == null && !isMissed(s));
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DayRing(slots: slots, missed: missed, isMissed: isMissed),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.mdl, AppSpacing.sm),
                        child: slots.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                                child: Text(S.noMedications, style: AppText.bodyRegular),
                              )
                            : Column(
                                children: [
                                  for (var i = 0; i < slots.length; i++)
                                    _DoseRow(
                                      slot: slots[i],
                                      isFirst: i == 0,
                                      isLast: i == slots.length - 1,
                                      missed: isMissed(slots[i]),
                                      isNext: i == firstDue,
                                      canWrite: m.canWrite,
                                      marker: memberOf(slots[i].log?.markedBy),
                                      showButtons: m.canWrite &&
                                          slots[i].status == null &&
                                          slots[i].scheduledAt.isBefore(now.add(_dueWindow)),
                                      onMark: (status) async {
                                        try {
                                          await ref.read(careRepositoryProvider).markDose(rid, slots[i], status);
                                        } catch (_) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(const SnackBar(content: Text(S.genericError)));
                                          }
                                        }
                                      },
                                    ),
                                ],
                              ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const _Footnote(text: S.dosesEnteredBy),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _removeMedication(String rid, Medication med) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(S.removeMedication, style: AppText.heading),
        content: Text(S.removeMedicationConfirm(med.name), style: AppText.bodyRegular),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text(S.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(S.remove, style: AppText.body.copyWith(color: AppColors.dangerInk)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(careRepositoryProvider).removeMedication(med.id);
      ref.invalidate(medicationsProvider(rid));
      messenger.showSnackBar(const SnackBar(content: Text(S.medicationRemoved)));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text(S.genericError)));
    }
  }

  Future<void> _addMedication(String rid) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
      builder: (_) => _AddMedicationSheet(recipientId: rid),
    );
    if (added == true) ref.invalidate(medicationsProvider(rid));
  }
}

/// Mockup 6: calm, non-blaming notice for a critical dose not yet marked (FR-20).
class _MissedDoseBanner extends StatelessWidget {
  const _MissedDoseBanner({required this.slot});

  final DoseSlot slot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.mdl),
      decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(AppRadius.tile)),
      child: Row(
        children: [
          const IconCircle(
            icon: Icons.notifications_none,
            bg: AppColors.surface,
            fg: AppColors.dangerInk,
            radius: AppRadius.buttonSmall,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.missedDoseBanner(S.hhmm(slot.scheduledAt), slot.medication.name, slot.medication.purpose),
                  style: AppText.bodyStrong,
                ),
                Text(
                  '${S.familyNotified} · ${S.hhmm(slot.scheduledAt.add(missedDoseGrace))}',
                  style: AppText.meta.copyWith(color: AppColors.dangerInk, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Day ring of doses, one segment per dose, with the open warning beside it.
class _DayRing extends StatelessWidget {
  const _DayRing({required this.slots, required this.missed, required this.isMissed});

  final List<DoseSlot> slots;
  final List<DoseSlot> missed;
  final bool Function(DoseSlot) isMissed;

  @override
  Widget build(BuildContext context) {
    final given = slots.where((s) => s.status == DoseStatus.given).length;
    final segments = [
      for (final s in slots)
        switch (s.status) {
          DoseStatus.given => AppColors.ringEnd,
          DoseStatus.notGiven => AppColors.segmentNotGiven,
          DoseStatus.skipped => AppColors.segmentSkipped,
          null => isMissed(s) ? AppColors.dangerSolid : AppColors.line,
        },
    ];
    final first = missed.firstOrNull;
    return AppCard(
      radius: AppRadius.cardLarge,
      raised: true,
      child: Row(
        children: [
          Semantics(
            label: S.givenCount(given, slots.length),
            child: ProgressRing(
              segments: segments.isEmpty ? null : segments,
              center: ExcludeSemantics(child: RingCount(done: given, total: slots.length, caption: S.givenLower)),
            ),
          ),
          const SizedBox(width: AppSpacing.lgx),
          Expanded(
            child: first != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const IconCircle(
                        icon: Icons.notifications_none,
                        bg: AppColors.danger,
                        fg: AppColors.dangerInk,
                        radius: AppRadius.buttonSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs + 2),
                      Text(first.medication.purpose ?? first.medication.name, style: AppText.bodyStrong),
                      Text(
                        '${S.hhmm(first.scheduledAt)} · ${S.unmarkedFor(missedDoseGrace.inMinutes)}',
                        style: AppText.caption.copyWith(color: AppColors.dangerInk, fontWeight: FontWeight.w700),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _legend(AppColors.ringEnd, S.statusGiven),
                      const SizedBox(height: AppSpacing.sm + 2),
                      _legend(AppColors.line, S.queued),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String text) => Row(
        children: [
          Container(width: AppSpacing.md, height: AppSpacing.md, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: AppSpacing.sm),
          Text(text, style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500)),
        ],
      );
}

class _Footnote extends StatelessWidget {
  const _Footnote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.info_outline, size: AppSize.iconSmall - 4, color: AppColors.inkMuted),
        const SizedBox(width: AppSpacing.xs + 2),
        Flexible(child: Text(text, style: AppText.meta)),
      ],
    );
  }
}

/// Two-part selector on a grey track; the selected part is a white raised tile.
class _ViewSelector extends StatelessWidget {
  const _ViewSelector({required this.value, required this.warnings, required this.onChanged});

  final _MedsView value;
  final int warnings;
  final ValueChanged<_MedsView> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget part(_MedsView v, String label, IconData icon, {int badge = 0}) {
      final selected = v == value;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: Material(
            color: selected ? AppColors.surface : AppColors.segmentTrack,
            borderRadius: BorderRadius.circular(AppRadius.buttonSmall),
            elevation: 0,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.buttonSmall),
              onTap: selected ? null : () => onChanged(v),
              child: Container(
                constraints: const BoxConstraints(minHeight: AppSize.buttonInline),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.buttonSmall),
                  boxShadow: selected ? softShadow : null,
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: AppSize.iconSmall, color: selected ? AppColors.primaryText : AppColors.neutralInk),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        label,
                        style: AppText.bodySm.copyWith(
                          color: selected ? AppColors.primaryText : AppColors.neutralInk,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                        ),
                      ),
                    ),
                    if (badge > 0 && !selected) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Semantics(
                        label: S.warnings(badge),
                        child: Container(
                          constraints: const BoxConstraints(minWidth: AppSpacing.gutter),
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs + 2, vertical: AppSpacing.xxs),
                          decoration: BoxDecoration(color: AppColors.dangerSolid, borderRadius: BorderRadius.circular(AppRadius.pill)),
                          child: Text('$badge', textAlign: TextAlign.center, style: AppText.label.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(color: AppColors.segmentTrack, borderRadius: BorderRadius.circular(AppRadius.button)),
      child: Row(
        children: [
          part(_MedsView.program, S.viewProgram, Icons.schedule),
          const SizedBox(width: AppSpacing.xs),
          part(_MedsView.medications, S.viewMedications, Icons.medication_outlined, badge: warnings),
        ],
      ),
    );
  }
}

/// "İlaçlar" view: name, purpose, usage and times of every active medication.
class _MedicationList extends StatelessWidget {
  const _MedicationList({required this.meds, this.onRemove});

  final List<Medication> meds;

  /// Organizers only; null hides the remove action.
  final ValueChanged<Medication>? onRemove;

  @override
  Widget build(BuildContext context) {
    final sorted = [...meds]..sort((a, b) => (a.times.firstOrNull ?? '').compareTo(b.times.firstOrNull ?? ''));
    if (sorted.isEmpty) return AppCard(child: Text(S.noMedications, style: AppText.bodyRegular));
    return Column(
      children: [
        for (final med in sorted)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            child: _MedicationCard(med: med, onRemove: onRemove == null ? null : () => onRemove!(med)),
          ),
      ],
    );
  }
}

class _MedicationCard extends StatelessWidget {
  const _MedicationCard({required this.med, this.onRemove});

  final Medication med;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final sub = [med.purpose, med.doseText].whereType<String>().join(' · ');
    return AppCard(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.mdl, AppSpacing.sm, AppSpacing.mdl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconCircle(
                icon: Icons.medication_outlined,
                bg: AppColors.primarySoft,
                fg: AppColors.primaryText,
                size: AppSize.avatar,
                radius: AppRadius.buttonSmall,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(med.name, style: AppText.bodyStrong),
                    if (sub.isNotEmpty) Text(sub, style: AppText.caption.copyWith(color: AppColors.inkMuted, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  tooltip: S.removeMedication,
                  icon: const Icon(Icons.delete_outline, color: AppColors.inkMuted),
                ),
            ],
          ),
          if (med.instructions != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Text.rich(
                TextSpan(
                  text: '${S.usage}: ',
                  style: AppText.meta.copyWith(fontWeight: FontWeight.w700),
                  children: [TextSpan(text: med.instructions, style: AppText.meta.copyWith(color: AppColors.ink))],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm + 2),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: Wrap(
              spacing: AppSpacing.xs + 2,
              runSpacing: AppSpacing.xs + 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final t in med.times)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2, vertical: AppSpacing.xs),
                    decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.pill)),
                    child: Text(t, style: AppText.meta.copyWith(color: AppColors.primaryText, fontWeight: FontWeight.w800)),
                  ),
                if (med.isCritical)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(Icons.notifications_none, size: AppSize.iconSmall - 2, color: AppColors.dangerInk),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(S.criticalMed, style: AppText.meta.copyWith(color: AppColors.dangerInk, fontWeight: FontWeight.w800)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DoseRow extends StatelessWidget {
  const _DoseRow({
    required this.slot,
    required this.isFirst,
    required this.isLast,
    required this.missed,
    required this.isNext,
    required this.canWrite,
    required this.marker,
    required this.showButtons,
    required this.onMark,
  });

  final DoseSlot slot;
  final bool isFirst;
  final bool isLast;
  final bool missed;
  final bool isNext;
  final bool canWrite;
  final Member? marker;
  final bool showButtons;
  final Future<void> Function(DoseStatus) onMark;

  @override
  Widget build(BuildContext context) {
    final med = slot.medication;
    final meta = [S.hhmm(slot.scheduledAt), ?med.doseText].join(' · ');
    final kind = switch (slot.status) {
      DoseStatus.given => DotKind.done,
      DoseStatus.notGiven => DotKind.notGiven,
      DoseStatus.skipped => DotKind.skipped,
      null when missed => DotKind.missed,
      null when isNext => DotKind.next,
      null => DotKind.upcoming,
    };
    final icon = switch (slot.status) {
      DoseStatus.notGiven => Icons.close_rounded,
      DoseStatus.skipped => Icons.skip_next_rounded,
      null when missed => Icons.notifications_none,
      _ => Icons.medication_outlined,
    };
    final statusLabel = switch (slot.status) {
      DoseStatus.given => S.statusGiven,
      DoseStatus.notGiven => S.statusNotGiven,
      DoseStatus.skipped => S.statusSkipped,
      null => null,
    };

    return Column(
      children: [
        TimelineRow(
          isFirst: isFirst,
          isLast: isLast && !showButtons,
          dot: TimelineDot(kind: kind, icon: icon),
          child: Row(
            children: [
              Expanded(
                child: TimelineText(
                  meta: meta,
                  title: med.name,
                  metaColor: missed ? AppColors.dangerInk : null,
                ),
              ),
              if (statusLabel != null) ...[
                if (marker != null)
                  Tooltip(
                    message: S.byAt(marker!.name, slot.log?.markedAt == null ? '' : S.hhmm(slot.log!.markedAt!)),
                    child: MemberAvatar(name: marker!.name, colorHex: marker!.color, size: AppSize.avatarSmall),
                  ),
                const SizedBox(width: AppSpacing.sm),
                Text(statusLabel, style: AppText.caption.copyWith(color: AppColors.neutralInk, fontWeight: FontWeight.w700)),
                if (canWrite)
                  IconButton(
                    onPressed: () => _pickStatus(context),
                    tooltip: S.changeMark,
                    icon: const Icon(Icons.edit_outlined, size: AppSize.iconSmall, color: AppColors.primaryText),
                  ),
              ] else if (canWrite && !showButtons)
                IconButton(
                  onPressed: () => _pickStatus(context),
                  tooltip: S.markDose,
                  icon: const Icon(Icons.more_horiz, color: AppColors.inkMuted),
                ),
            ],
          ),
        ),
        if (showButtons)
          Padding(
            padding: const EdgeInsets.only(left: AppSize.dot + AppSpacing.mdl, top: AppSpacing.xs, bottom: AppSpacing.sm),
            child: _MarkButtons(onMark: onMark),
          ),
      ],
    );
  }

  Future<void> _pickStatus(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
        builder: (sheet) => Padding(
          padding: const EdgeInsets.all(AppSpacing.gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${S.markDose} · ${slot.medication.name}', style: AppText.heading),
              const SizedBox(height: AppSpacing.lg),
              _MarkButtons(onMark: (s) async {
                Navigator.pop(sheet);
                await onMark(s);
              }),
            ],
          ),
        ),
      );
}

class _MarkButtons extends StatelessWidget {
  const _MarkButtons({required this.onMark});

  final Future<void> Function(DoseStatus) onMark;

  @override
  Widget build(BuildContext context) {
    Widget button(DoseStatus s, String label, IconData icon, Color bg, Color fg) => Expanded(
          child: Material(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadius.inner),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.inner),
              onTap: () => onMark(s),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.buttonSimpleMode),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: AppSize.icon, color: fg),
                    const SizedBox(height: AppSpacing.xs),
                    Text(label, textAlign: TextAlign.center, style: AppText.meta.copyWith(color: fg, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ),
        );
    return Row(
      children: [
        button(DoseStatus.given, S.statusGiven, Icons.check_rounded, AppColors.success, AppColors.successInk),
        const SizedBox(width: AppSpacing.sm),
        button(DoseStatus.notGiven, S.statusNotGiven, Icons.close_rounded, AppColors.danger, AppColors.dangerInk),
        const SizedBox(width: AppSpacing.sm),
        button(DoseStatus.skipped, S.statusSkipped, Icons.skip_next_rounded, AppColors.neutralSoft, AppColors.neutralInk),
      ],
    );
  }
}

class _AddMedicationSheet extends ConsumerStatefulWidget {
  const _AddMedicationSheet({required this.recipientId});

  final String recipientId;

  @override
  ConsumerState<_AddMedicationSheet> createState() => _AddMedicationSheetState();
}

class _AddMedicationSheetState extends ConsumerState<_AddMedicationSheet> {
  final _name = TextEditingController();
  final _purpose = TextEditingController();
  final _dose = TextEditingController();
  final _instructions = TextEditingController();
  final _times = TextEditingController();
  bool _critical = false;
  bool _busy = false;
  String? _error;

  static final _timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  @override
  void dispose() {
    for (final c in [_name, _purpose, _dose, _instructions, _times]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final times = _times.text.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();
    if (_name.text.trim().isEmpty) return setState(() => _error = S.fieldRequired);
    if (times.isEmpty || !times.every(_timePattern.hasMatch)) return setState(() => _error = S.invalidTimes);
    setState(() => _busy = true);
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    try {
      await ref.read(careRepositoryProvider).addMedication(
            widget.recipientId,
            name: _name.text.trim(),
            purpose: text(_purpose),
            doseText: text(_dose),
            instructions: text(_instructions),
            times: times,
            isCritical: _critical,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      setState(() => _error = S.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
          Text(S.addMedication, style: AppText.heading),
          const SizedBox(height: AppSpacing.lg),
          TextField(controller: _name, decoration: const InputDecoration(labelText: S.medName)),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _purpose, decoration: const InputDecoration(labelText: S.medPurpose)),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _dose, decoration: const InputDecoration(labelText: S.medDose)),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _instructions, decoration: const InputDecoration(labelText: S.medInstructions)),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _times,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(labelText: S.medTimes),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _critical,
            onChanged: (v) => setState(() => _critical = v),
            title: Text(S.medCritical, style: AppText.bodyRegular),
          ),
          if (_error != null) Text(_error!, style: AppText.meta.copyWith(color: AppColors.dangerInk)),
          const SizedBox(height: AppSpacing.md),
          FilledButton(onPressed: _busy ? null : _save, child: const Text(S.save)),
        ],
      ),
    );
  }
}
