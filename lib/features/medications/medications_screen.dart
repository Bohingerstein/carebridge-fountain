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
    String nameOf(String? userId) => members.where((x) => x.userId == userId).firstOrNull?.name ?? '—';

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => ref.invalidate(medicationsProvider(rid)),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.gutter),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.tabMedications, style: AppText.title),
                      const SizedBox(height: AppSpacing.xs),
                      Text(S.medsSubtitle(m.recipient.relationLabel ?? m.recipient.name, DateTime.now()), style: AppText.meta),
                    ],
                  ),
                ),
                if (m.isOrganizer)
                  OutlinedButton.icon(
                    onPressed: () => _addMedication(rid),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, AppSize.buttonInline)),
                    icon: const Icon(Icons.add),
                    label: const Text(S.addMedication),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            for (final slot in missed) ...[
              _MissedDoseBanner(slot: slot),
              const SizedBox(height: AppSpacing.cardGap),
            ],
            if (missed.isNotEmpty) const SizedBox(height: AppSpacing.md),
            _ViewSelector(value: _view, onChanged: (v) => setState(() => _view = v)),
            const SizedBox(height: AppSpacing.xl),
            if (_view == _MedsView.medications)
              ref.watch(medicationsProvider(rid)).when(
                    loading: () => const AppCard(child: LinearProgressIndicator()),
                    error: (_, _) => AsyncStateView.error(onRetry: () => ref.invalidate(medicationsProvider(rid))),
                    data: (meds) => _MedicationList(
                      meds: meds,
                      onRemove: m.isOrganizer ? (med) => _removeMedication(rid, med) : null,
                    ),
                  )
            else
            doses.when(
              loading: () => const AppCard(child: LinearProgressIndicator()),
              error: (_, _) => AsyncStateView.error(onRetry: () => ref.invalidate(medicationsProvider(rid))),
              data: (slots) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(S.todaysProgram, style: AppText.heading)),
                      Text(S.doseCount(slots.length), style: AppText.meta),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.cardPadding),
                    child: Column(
                      children: [
                        for (var i = 0; i < slots.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _DoseRow(
                            slot: slots[i],
                            canWrite: m.canWrite,
                            nameOf: nameOf,
                            showButtons: m.canWrite &&
                                slots[i].status == null &&
                                slots[i].scheduledAt.isBefore(DateTime.now().add(_dueWindow)),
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
                      ],
                    ),
                  ),
                ],
              ),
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSize.iconBadge,
            height: AppSize.iconBadge,
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.button)),
            child: const Icon(Icons.notifications_none, color: AppColors.dangerInk),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.missedDoseBanner(S.hhmm(slot.scheduledAt), slot.medication.name, slot.medication.purpose),
                  style: AppText.heading,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${S.familyNotified} · ${S.hhmm(slot.scheduledAt.add(missedDoseGrace))}',
                  style: AppText.meta.copyWith(color: AppColors.dangerInk),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewSelector extends StatelessWidget {
  const _ViewSelector({required this.value, required this.onChanged});

  final _MedsView value;
  final ValueChanged<_MedsView> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<_MedsView>(
      segments: const [
        ButtonSegment(value: _MedsView.program, label: Text(S.viewProgram), icon: Icon(Icons.schedule)),
        ButtonSegment(value: _MedsView.medications, label: Text(S.viewMedications), icon: Icon(Icons.medication_outlined)),
      ],
      selected: {value},
      showSelectedIcon: false,
      onSelectionChanged: (s) => onChanged(s.first),
      style: SegmentedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSize.buttonInline),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.inkMuted,
        selectedBackgroundColor: AppColors.primarySoft,
        selectedForegroundColor: AppColors.primaryText,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        textStyle: AppText.body,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(S.viewMedications, style: AppText.heading)),
            Text(S.medCount(meds.length), style: AppText.meta),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.cardPadding),
          child: sorted.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Text(S.noMedications, style: AppText.bodyRegular),
                )
              : Column(
                  children: [
                    for (var i = 0; i < sorted.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _MedicationRow(
                        med: sorted[i],
                        onRemove: onRemove == null ? null : () => onRemove!(sorted[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _MedicationRow extends StatelessWidget {
  const _MedicationRow({required this.med, this.onRemove});

  final Medication med;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RecordIcon(type: TaskType.supply),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(med.name, style: AppText.body),
                if (med.purpose != null) Text(med.purpose!, style: AppText.meta),
                if (med.instructions != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(S.usage, style: AppText.meta),
                  Text(med.instructions!, style: AppText.bodyRegular),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(med.times.join(' · '), style: AppText.time),
                if (med.isCritical) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(Icons.notifications_none, size: AppSpacing.lg, color: AppColors.dangerInk),
                      const SizedBox(width: AppSpacing.xs),
                      Text(S.criticalMed, style: AppText.meta.copyWith(color: AppColors.dangerInk)),
                    ],
                  ),
                ],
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
    );
  }
}

class _DoseRow extends StatelessWidget {
  const _DoseRow({
    required this.slot,
    required this.canWrite,
    required this.nameOf,
    required this.showButtons,
    required this.onMark,
  });

  final DoseSlot slot;
  final bool canWrite;
  final String Function(String?) nameOf;
  final bool showButtons;
  final Future<void> Function(DoseStatus) onMark;

  @override
  Widget build(BuildContext context) {
    final med = slot.medication;
    final log = slot.log;
    final meta = log?.markedAt != null
        ? S.byAt(nameOf(log!.markedBy), S.hhmm(log.markedAt!))
        : [med.purpose, med.doseText, if (med.createdBy != null) S.enteredBy(nameOf(med.createdBy))]
            .whereType<String>()
            .join(' · ');

    final pill = switch (slot.status) {
      DoseStatus.given => const StatusPill(kind: PillKind.success, label: S.statusGiven),
      DoseStatus.notGiven => const StatusPill(kind: PillKind.danger, label: S.statusNotGiven),
      DoseStatus.skipped => const StatusPill(kind: PillKind.neutral, label: S.statusSkipped),
      null => const StatusPill(kind: PillKind.pending, label: S.statusPending),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(width: AppSize.buttonPrimary, child: Text(S.hhmm(slot.scheduledAt), style: AppText.time)),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(med.name, style: AppText.body),
                    if (meta.isNotEmpty) Text(meta, style: AppText.meta),
                  ],
                ),
              ),
              if (!showButtons)
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: canWrite ? () => _pickStatus(context) : null,
                  child: pill,
                ),
            ],
          ),
          if (showButtons) ...[
            const SizedBox(height: AppSpacing.md),
            _MarkButtons(onMark: onMark),
          ],
        ],
      ),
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: OutlinedButton.icon(
              onPressed: () => onMark(s),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSize.buttonInline),
                backgroundColor: bg,
                foregroundColor: fg,
                side: BorderSide(color: fg.withValues(alpha: 0.25)),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              ),
              icon: Icon(icon, size: AppSpacing.lg),
              label: FittedBox(child: Text(label)),
            ),
          ),
        );
    return Row(
      children: [
        button(DoseStatus.given, S.statusGiven, Icons.check, AppColors.success, AppColors.successInk),
        button(DoseStatus.notGiven, S.statusNotGiven, Icons.close, AppColors.danger, AppColors.dangerInk),
        button(DoseStatus.skipped, S.statusSkipped, Icons.skip_next, AppColors.neutralSoft, AppColors.neutralInk),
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
