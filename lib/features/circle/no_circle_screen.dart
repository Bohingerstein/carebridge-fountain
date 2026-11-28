import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/repositories.dart';

/// Shown when the user is not in any circle yet. Invite redemption arrives in ROADMAP block 5.
class NoCircleScreen extends ConsumerWidget {
  const NoCircleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.noCircleTitle, style: AppText.title),
                    const SizedBox(height: AppSpacing.sm),
                    Text(S.noCircleBody, style: AppText.bodyRegular),
                  ],
                ),
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: () => ref.read(authRepositoryProvider).signOut(),
                child: const Text(S.logout),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
