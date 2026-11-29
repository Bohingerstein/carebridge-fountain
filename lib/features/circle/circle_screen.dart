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
        const GradientHeaderBackground(height: AppSize.header, solidHeight: AppSize.headerSolid / 2),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.gutter),
            children: [
              Text(S.circleTitle, style: AppText.titleSm.copyWith(color: AppColors.onPrimary)),
              const SizedBox(height: AppSpacing.lg),
              _ProfileCard(recipient: m.recipient, attention: attention),
              const SizedBox(height: AppSpacing.cardGap),
              _ScheduleCard(schedule: schedule, members: members),
              const SizedBox(height: AppSpacing.cardGap),
              _MembersCard(members: members),
              if (m.isOrganizer) ...[
                const SizedBox(height: AppSpacing.cardGap),
                _InvitesCard(recipientId: rid),
                const SizedBox(height: AppSpacing.cardGap),
                OutlinedButton.icon(
                  onPressed: () => _startHandoff(context, ref, rid, members.where((x) => x.id != m.memberId).toList()),
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text(S.startHandoff),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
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

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.recipient, required this.attention});

  final CareRecipient recipient;
  final List<AttentionItem> attention;

  String _categoryLabel(AttentionCategory c) => switch (c) {
        AttentionCategory.avoid => S.avoid,
        AttentionCategory.allergy => S.allergy,
        AttentionCategory.noCombine => S.noCombine,
        AttentionCategory.other => S.otherNote,
      };

  @override
  Widget build(BuildContext context) {
    final age = recipient.birthYear == null ? null : DateTime.now().year - recipient.birthYear!;
    final phone = recipient.emergencyPhone;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MemberAvatar(name: recipient.name, color: AppColors.recipientAvatar, size: AppSize.avatarLarge),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipient.name, style: AppText.heading),
                    if (age != null)
                      Text(S.ageLine(recipient.relationLabel ?? '', age, recipient.bloodType), style: AppText.meta),
                    if (recipient.familyDoctor != null) Text(S.familyDoctor(recipient.familyDoctor!), style: AppText.meta),
                  ],
                ),
              ),
              if (phone != null)
                FilledButton.icon(
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', ''))),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, AppSize.buttonInline),
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.dangerInk,
                  ),
                  icon: const Icon(Icons.phone_outlined),
                  label: const Text(S.emergency),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: BoxDecoration(color: AppColors.attention, borderRadius: BorderRadius.circular(AppRadius.inner)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shield_outlined, color: AppColors.attentionInk, size: AppSize.icon),
                    const SizedBox(width: AppSpacing.sm),
                    Text(S.attentionList, style: AppText.body.copyWith(color: AppColors.attentionInk)),
                  ],
                ),
                for (final item in attention)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: AppSize.labelColumn + AppSpacing.lg,
                          child: Text(
                            _categoryLabel(item.category),
                            style: AppText.label.copyWith(color: AppColors.attentionInk),
                          ),
                        ),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              text: item.text,
                              style: AppText.bodyRegular,
                              children: [
                                if (item.source == AttentionSource.doctor)
                                  TextSpan(text: ' ${S.doctorNote}', style: AppText.meta),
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
        ],
      ),
    );
  }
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.careSchedule, style: AppText.body),
              const SizedBox(width: AppSpacing.md),
              if (summary != null) Expanded(child: Text(summary, style: AppText.meta)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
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
    final bg = today ? AppColors.today : AppColors.fromHex(member?.color);
    final fg = today ? AppColors.todayInk : AppColors.ink;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs / 2),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: today ? Border.all(color: AppColors.todayInk, width: 1.5) : null,
      ),
      child: Column(
        children: [
          FittedBox(child: Text(label, style: AppText.label.copyWith(color: fg))),
          const SizedBox(height: AppSpacing.sm),
          Text(member?.name.characters.first ?? '—', style: AppText.body.copyWith(color: fg)),
        ],
      ),
    );
  }
}

String _roleLabel(Member m) => switch (m.role) {
      MemberRole.organizer => S.roleOrganizer,
      MemberRole.viewer => S.roleViewer,
      MemberRole.caregiver => m.isProfessional ? S.roleProfessional : S.roleCaregiver,
    };

class _MembersCard extends StatelessWidget {
  const _MembersCard({required this.members});

  final List<Member> members;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(S.familyCircle, style: AppText.body)),
              Text(S.people(members.length), style: AppText.meta),
            ],
          ),
          for (final m in members)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                children: [
                  MemberAvatar(name: m.name, colorHex: m.color),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(m.name, style: AppText.body)),
                  Text(_roleLabel(m), style: AppText.meta),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InvitesCard extends ConsumerWidget {
  const _InvitesCard({required this.recipientId});

  final String recipientId;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final choice = await showModalBottomSheet<(MemberRole, bool)>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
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
    final code = await ref.read(careRepositoryProvider).createInvite(recipientId, choice.$1, professional: choice.$2);
    ref.invalidate(invitesProvider(recipientId));
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.inviteCreated(code))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invites = ref.watch(invitesProvider(recipientId)).value ?? const <Invite>[];
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (invites.isNotEmpty) ...[
            Text(S.activeInvites, style: AppText.body),
            for (final inv in invites)
              Row(
                children: [
                  Text(inv.code, style: AppText.heading.copyWith(color: AppColors.primaryText)),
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
            const SizedBox(height: AppSpacing.md),
          ],
          OutlinedButton.icon(
            onPressed: () => _create(context, ref),
            icon: const Icon(Icons.person_add_alt),
            label: const Text(S.createInvite),
          ),
        ],
      ),
    );
  }
}
