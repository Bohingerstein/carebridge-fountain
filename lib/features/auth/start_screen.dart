import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// Picks the first screen from the user's role (TRD §9): simple mode → caregiver
/// screen, no circle → invite code, everyone else → panel.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  static String routeFor(Membership? m) {
    if (m == null) return Routes.noCircle;
    if (m.simpleMode) return Routes.simpleMode;
    return Routes.panel;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Read the user from the session the router just redirected on, not from the
    // auth stream, which may not have delivered the new sign-in yet.
    final userId = ref.watch(authRepositoryProvider).session?.user.id;
    if (userId == null) return const Scaffold(body: AsyncStateView.loading());
    final membership = ref.watch(membershipForUserProvider(userId));
    return Scaffold(
      body: membership.when(
        data: (value) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go(routeFor(value));
          });
          return const AsyncStateView.loading();
        },
        loading: () => const AsyncStateView.loading(),
        error: (_, _) => AsyncStateView.error(onRetry: () => ref.invalidate(membershipForUserProvider(userId))),
      ),
    );
  }
}
