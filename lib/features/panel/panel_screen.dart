import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// Mockup 1 skeleton (ROADMAP block 2). Today's timeline and messaging arrive in block 4.
class PanelScreen extends ConsumerWidget {
  const PanelScreen({super.key});

  static const _headerHeight = 260.0;
  static const _headerSolid = 150.0;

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

class _Panel extends ConsumerWidget {
  const _Panel({required this.membership});

  final Membership membership;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipient = membership.recipient;
    final relation = recipient.relationLabel ?? recipient.name;
    final attention = ref.watch(attentionItemsProvider(recipient.id));

    return Stack(
      children: [
        const GradientHeaderBackground(
          height: PanelScreen._headerHeight,
          solidHeight: PanelScreen._headerSolid,
        ),
        SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.gutter,
              AppSpacing.lg,
              AppSpacing.gutter,
              AppSpacing.xxl * 3,
            ),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          S.greeting(membership.profile.fullName),
                          style: AppText.titleSm.copyWith(color: AppColors.onPrimary),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          S.panelSubtitle(relation),
                          style: AppText.bodyRegular.copyWith(color: AppColors.onPrimary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.headerButton,
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                    child: IconButton(
                      onPressed: null,
                      icon: const Icon(Icons.notifications_none, color: AppColors.onPrimary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  MemberAvatar(
                    name: membership.profile.fullName,
                    colorHex: membership.profile.color,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        MemberAvatar(
                          name: recipient.name,
                          color: AppColors.recipientAvatar,
                          size: AppSize.avatarLarge,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            '$relation · ${recipient.name}',
                            style: AppText.heading,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    attention.when(
                      data: (items) => AttentionCard(items: items, compact: true),
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => Text(S.genericError, style: AppText.meta),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(child: Text(S.today, style: AppText.heading)),
                  Text(S.dayMonthWeekday(DateTime.now()), style: AppText.meta),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(child: Text(S.comingSoon, style: AppText.bodyRegular)),
            ],
          ),
        ),
        const Positioned(
          left: AppSpacing.gutter,
          right: AppSpacing.gutter,
          bottom: AppSpacing.md,
          child: _MessageBar(),
        ),
      ],
    );
  }
}

/// Floating "Mesaj yaz ya da konuş" bar. Wired to AI extraction in ROADMAP block 4.
class _MessageBar extends StatelessWidget {
  const _MessageBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(S.messageHint, style: AppText.bodyRegular.copyWith(color: AppColors.inkMuted)),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: const IconButton(
              onPressed: null,
              icon: Icon(Icons.mic_none, color: AppColors.onPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
