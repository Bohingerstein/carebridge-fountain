import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/care_repository.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// Mockup 7: profile, Dikkat Listesi table, weekly schedule strip, family circle, invites.
class CircleScreen extends ConsumerWidget {
  const CircleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(membershipProvider).value;
    if (m == null) return const AsyncStateView.loading();
    final rid = m.recipient.id;
    ref.watch(todayProvider);
    final members = ref.watch(membersProvider(rid)).value ?? const <Member>[];
    final schedule = ref.watch(scheduleProvider(rid)).value ?? const <Handover>[];
    final attention = ref.watch(attentionItemsProvider(rid)).value ?? const <AttentionItem>[];

    return Stack(
      children: [
        const GradientHeaderBackground(height: AppSize.header - AppSpacing.gutter, solidHeight: AppSize.headerSolid),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.mdl, AppSpacing.gutter, AppSpacing.xl),
            children: [
              _ProfileHeader(recipient: m.recipient),
              const SizedBox(height: AppSpacing.lg),
              _AttentionTiles(items: attention),
              const SizedBox(height: AppSpacing.md),
              _ScheduleCard(schedule: schedule, members: members),
              const SizedBox(height: AppSpacing.md),
              _MembersGrid(members: members, onInvite: m.isOrganizer ? () => _createInvite(context, ref, rid) : null),
              if (m.isOrganizer) ...[
                _InvitesList(recipientId: rid),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  // The server hands over from whoever is responsible now, so they can't be the receiver.
                  onPressed: () {
                    final giver = responsibleNow(schedule, members, DateTime.now());
                    _startHandoff(context, ref, rid, members.where((x) => x.id != giver?.id).toList());
                  },
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text(S.startHandoff),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: () => ref.read(authRepositoryProvider).signOut(),
                child: const Text(S.logout),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _createInvite(BuildContext context, WidgetRef ref, String recipientId) async {
  final choice = await showModalBottomSheet<(MemberRole, bool)>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.cardLarge))),
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.gutter),
            child: Text(S.inviteRole, style: AppText.heading),
          ),
          for (final (role, pro, label) in const [
            (MemberRole.caregiver, false, S.roleCaregiver),
            (MemberRole.caregiver, true, S.roleProfessional),
            (MemberRole.viewer, false, S.roleViewer),
          ])
            ListTile(title: Text(label, style: AppText.body), onTap: () => Navigator.pop(sheet, (role, pro))),
        ],
      ),
    ),
  );
  if (choice == null) return;
  try {
    final code = await ref.read(careRepositoryProvider).createInvite(recipientId, choice.$1, professional: choice.$2);
    ref.invalidate(invitesProvider(recipientId));
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.inviteCreated(code))));
  } catch (_) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.genericError)));
  }
}

String _categoryLabel(AttentionCategory c) => switch (c) {
      AttentionCategory.avoid => S.avoid,
      AttentionCategory.allergy => S.allergy,
      AttentionCategory.noCombine => S.noCombine,
      AttentionCategory.other => S.otherNote,
    };

Future<void> _startHandoff(BuildContext context, WidgetRef ref, String rid, List<Member> others) async {
  final to = await showModalBottomSheet<Member>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(padding: const EdgeInsets.all(AppSpacing.gutter), child: Text(S.handoffTo, style: AppText.heading)),
          for (final o in others.where((o) => o.role != MemberRole.viewer))
            ListTile(
              leading: MemberAvatar(name: o.name, colorHex: o.color),
              title: Text(o.name, style: AppText.body),
              onTap: () => Navigator.pop(sheet, o),
            ),
        ],
      ),
    ),
  );
  if (to == null) return;
  try {
    final id = await ref.read(careRepositoryProvider).startHandoff(rid, to.id);
    if (context.mounted) context.push(Routes.handoff(id));
  } catch (_) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.genericError)));
  }
}

/// Large recipient avatar with name, age and blood type chips, and the
/// emergency call button (mockup sade/07).
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.recipient});

  final CareRecipient recipient;

  @override
  Widget build(BuildContext context) {
    final age = recipient.birthYear == null ? null : DateTime.now().year - recipient.birthYear!;
    final phone = recipient.emergencyPhone;
    Widget chip(String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2, vertical: AppSpacing.xs),
          decoration: BoxDecoration(color: AppColors.headerChip, borderRadius: BorderRadius.circular(AppRadius.pill)),
          child: Text(text, style: AppText.meta.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.w700)),
        );
    return Row(
      children: [
        RecipientAvatar(name: recipient.name, size: AppSize.ring * 0.64, textStyle: AppText.title),
        const SizedBox(width: AppSpacing.mdl),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(recipient.name, style: AppText.titleSm.copyWith(color: AppColors.onPrimary)),
              const SizedBox(height: AppSpacing.xs + 2),
              Wrap(
                spacing: AppSpacing.xs + 2,
                runSpacing: AppSpacing.xs,
                children: [
                  if (recipient.relationLabel != null) chip(recipient.relationLabel!),
                  if (age != null) chip(S.ageShort(age)),
                  if (recipient.bloodType != null) chip(recipient.bloodType!),
                ],
              ),
              if (recipient.familyDoctor != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(S.familyDoctor(recipient.familyDoctor!), style: AppText.meta.copyWith(color: AppColors.headerSubtle)),
              ],
            ],
          ),
        ),
        if (phone != null)
          Semantics(
            button: true,
            label: S.emergencyInfo,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.button),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.button),
                onTap: () => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', ''))),
                child: SizedBox.square(
                  dimension: AppSize.buttonPrimary,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.phone_outlined, color: AppColors.dangerInk, size: AppSize.icon),
                      Text(S.emergency, style: AppText.label.copyWith(color: AppColors.dangerInk, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Dikkat Listesi as three-up white tiles; tapping one opens the full table.
class _AttentionTiles extends StatelessWidget {
  const _AttentionTiles({required this.items});

  final List<AttentionItem> items;

  static IconData _icon(AttentionCategory c) => switch (c) {
        AttentionCategory.avoid => Icons.no_food_outlined,
        AttentionCategory.allergy => Icons.shield_outlined,
        AttentionCategory.noCombine => Icons.medication_outlined,
        AttentionCategory.other => Icons.info_outline,
      };

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const AttentionStrip(items: []);
    return Semantics(
      label: S.attentionList,
      container: true,
      child: LayoutBuilder(
        builder: (context, c) {
          const gap = AppSpacing.sm;
          final w = (c.maxWidth - gap * 2) / 3;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final item in items)
                SizedBox(
                  width: w,
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                      onTap: () => _showTable(context),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: AppSize.tileHeight),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs + 2, vertical: AppSpacing.md),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.tile), boxShadow: softShadow),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconCircle(icon: _icon(item.category), bg: AppColors.attention, fg: AppColors.attentionInk),
                            const SizedBox(height: AppSpacing.xs + 2),
                            Text(
                              item.text,
                              textAlign: TextAlign.center,
                              style: AppText.caption.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showTable(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.cardLarge))),
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.gutter),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              decoration: BoxDecoration(color: AppColors.attention, borderRadius: BorderRadius.circular(AppRadius.inner)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shield_outlined, color: AppColors.attentionInk, size: AppSize.icon),
                      const SizedBox(width: AppSpacing.sm),
                      Text(S.attentionList, style: AppText.body.copyWith(color: AppColors.attentionInk)),
                    ],
                  ),
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: AppSize.labelColumn + AppSpacing.lg,
                            child: Text(_categoryLabel(item.category), style: AppText.label.copyWith(color: AppColors.attentionInk)),
                          ),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: item.text,
                                style: AppText.bodyRegular,
                                children: [
                                  if (item.source == AttentionSource.doctor) TextSpan(text: ' ${S.doctorNote}', style: AppText.meta),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.schedule, required this.members});

  final List<Handover> schedule;
  final List<Member> members;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    // Who is responsible at midday on each day of this week.
    final week = [
      for (var i = 0; i < 7; i++) responsibleNow(schedule, members, monday.add(Duration(days: i, hours: 12))),
    ];
    final weekdays = week.take(5).map((m) => m?.name).toSet();
    final weekend = week.skip(5).map((m) => m?.name).toSet();
    final summary = weekdays.length == 1 && weekend.length == 1 && weekdays.first != null && weekend.first != null
        ? S.weekdaysWeekend(weekdays.first!, weekend.first!)
        : null;

    return AppCard(
      radius: AppRadius.tile,
      padding: const EdgeInsets.all(AppSpacing.mdl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(summary ?? S.careSchedule, style: AppText.meta.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.sm + 2),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(child: _DayCell(label: S.weekdayShort[i], member: week[i], today: i == now.weekday - 1)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.label, required this.member, required this.today});

  final String label;
  final Member? member;
  final bool today;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          child: Text(
            label,
            style: AppText.meta.copyWith(
              color: today ? AppColors.primaryText : AppColors.inkMuted,
              fontWeight: today ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Container(
          decoration: today
              ? const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: AppColors.primary, spreadRadius: AppSpacing.xs + 1),
                    BoxShadow(color: AppColors.surface, spreadRadius: AppSpacing.xs - 1),
                  ],
                )
              : null,
          child: member == null
              ? Container(
                  width: AppSize.dotStrip - 2,
                  height: AppSize.dotStrip - 2,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: AppColors.neutralSoft, shape: BoxShape.circle),
                  child: Text('â€”', style: AppText.meta),
                )
              : MemberAvatar(name: member!.name, colorHex: member!.color, size: AppSize.dotStrip - 2),
        ),
      ],
    );
  }
}

String _roleLabel(Member m) => switch (m.role) {
      MemberRole.organizer => S.roleOrganizer,
      MemberRole.viewer => S.roleViewer,
      MemberRole.caregiver => m.isProfessional ? S.roleProfessional : S.roleCaregiver,
    };

(Color, Color) _roleColors(Member m) => switch (m.role) {
      MemberRole.organizer => (AppColors.primarySoft, AppColors.primaryText),
      MemberRole.viewer => (AppColors.neutralSoft, AppColors.neutralInk),
      MemberRole.caregiver => m.isProfessional ? (AppColors.ai, AppColors.aiInk) : (AppColors.success, AppColors.successInk),
    };

/// Family members as three-up tiles with a role chip, plus the invite tile.
class _MembersGrid extends StatelessWidget {
  const _MembersGrid({required this.members, required this.onInvite});

  final List<Member> members;
  final VoidCallback? onInvite;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${S.familyCircle}, ${S.people(members.length)}',
      container: true,
      child: LayoutBuilder(
        builder: (context, c) {
          const gap = AppSpacing.sm;
          final w = (c.maxWidth - gap * 2) / 3;
          final used = members.length % 3;
          final inviteSpan = used == 0 ? 3 : 3 - used;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final m in members)
                SizedBox(
                  width: w,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: AppSize.tileHeight + AppSpacing.lg),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.md),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.tile)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        MemberAvatar(name: m.name, colorHex: m.color),
                        const SizedBox(height: AppSpacing.xs),
                        Text(m.name, textAlign: TextAlign.center, style: AppText.bodySm.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
                          decoration: BoxDecoration(color: _roleColors(m).$1, borderRadius: BorderRadius.circular(AppRadius.pill)),
                          // One line: shrink a long role ("Organizatör") instead of breaking mid-word.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _roleLabel(m),
                              maxLines: 1,
                              style: AppText.label.copyWith(color: _roleColors(m).$2, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (onInvite != null)
                SizedBox(
                  width: w * inviteSpan + gap * (inviteSpan - 1),
                  child: Material(
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                      side: const BorderSide(color: AppColors.handle, width: AppSize.lineWidth),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                      onTap: onInvite,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: AppSize.tileHeight + AppSpacing.lg),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const IconCircle(icon: Icons.add, bg: AppColors.primarySoft, fg: AppColors.primaryText, size: AppSize.avatar),
                            const SizedBox(height: AppSpacing.xs + 2),
                            Text(S.inviteMember, textAlign: TextAlign.center, style: AppText.bodyStrong.copyWith(color: AppColors.primaryText)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Unused invite codes with a revoke action (organizer only).
class _InvitesList extends ConsumerWidget {
  const _InvitesList({required this.recipientId});

  final String recipientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invites = ref.watch(invitesProvider(recipientId)).value ?? const <Invite>[];
    if (invites.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: AppCard(
        radius: AppRadius.tile,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.activeInvites, style: AppText.bodyStrong),
            for (final inv in invites)
              Row(
                children: [
                  Text(inv.code, style: AppText.heading.copyWith(color: AppColors.primaryText, fontFeatures: const [FontFeature.tabularFigures()])),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      inv.isProfessional ? S.roleProfessional : (inv.role == MemberRole.viewer ? S.roleViewer : S.roleCaregiver),
                      style: AppText.meta,
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await ref.read(careRepositoryProvider).revokeInvite(inv.id);
                      ref.invalidate(invitesProvider(recipientId));
                    },
                    child: Text(S.revoke, style: AppText.body.copyWith(color: AppColors.dangerInk)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
