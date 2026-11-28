import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/repositories.dart';

/// Aile tab (mockup 7, ROADMAP block 5). For now: placeholder plus sign-out.
class CircleScreen extends ConsumerWidget {
  const CircleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.tabCircle, style: AppText.title),
            const SizedBox(height: AppSpacing.lg),
            AppCard(child: Text(S.comingSoon, style: AppText.bodyRegular)),
            const Spacer(),
            OutlinedButton(
              onPressed: () => ref.read(authRepositoryProvider).signOut(),
              child: const Text(S.logout),
            ),
          ],
        ),
      ),
    );
  }
}
