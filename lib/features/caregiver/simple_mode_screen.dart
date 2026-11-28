import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// Mockup 4 skeleton: no bottom navigation, attention first. Task list arrives in ROADMAP block 8.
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

class _SimpleMode extends ConsumerWidget {
  const _SimpleMode({required this.membership});

  final Membership membership;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attention = ref.watch(attentionItemsProvider(membership.recipient.id));
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.gutter),
      children: [
        Row(
          children: [
            Expanded(child: Text(S.goodMorning(membership.profile.fullName), style: AppText.title)),
            MemberAvatar(name: membership.profile.fullName, colorHex: membership.profile.color),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        attention.when(
          data: (items) => Container(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            decoration: BoxDecoration(
              color: AppColors.attention,
              borderRadius: BorderRadius.circular(AppRadius.inner),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.attentionInk),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.attentionShort, style: AppText.body.copyWith(color: AppColors.attentionInk)),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        items.map((i) => i.text).join(' · '),
                        style: AppText.bodyRegular.copyWith(color: AppColors.attentionInk),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Text(S.genericError, style: AppText.meta),
        ),
        const SizedBox(height: AppSpacing.cardGap),
        AppCard(child: Text(S.comingSoon, style: AppText.bodyRegular)),
        const SizedBox(height: AppSpacing.xxl),
        OutlinedButton(
          onPressed: () => ref.read(authRepositoryProvider).signOut(),
          child: const Text(S.logout),
        ),
      ],
    );
  }
}
