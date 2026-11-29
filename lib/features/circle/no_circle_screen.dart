import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets.dart';
import '../../data/care_repository.dart';
import '../../data/repositories.dart';

/// Shown when the user is not in any circle yet: join with a 6-digit invite code (FR-04).
class NoCircleScreen extends ConsumerStatefulWidget {
  const NoCircleScreen({super.key});

  @override
  ConsumerState<NoCircleScreen> createState() => _NoCircleScreenState();
}

class _NoCircleScreenState extends ConsumerState<NoCircleScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_code.text.length != 6) return setState(() => _error = S.inviteInvalid);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(careRepositoryProvider).redeemInvite(_code.text);
      ref.invalidate(membershipForUserProvider);
      if (mounted) context.go(Routes.start);
    } catch (_) {
      setState(() => _error = S.inviteInvalid);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.gutter),
          children: [
            const SizedBox(height: AppSpacing.xxl * 2),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(S.noCircleTitle, style: AppText.title),
                  const SizedBox(height: AppSpacing.sm),
                  Text(S.noCircleBody, style: AppText.bodyRegular),
                  const SizedBox(height: AppSpacing.xl),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: AppText.title,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(labelText: S.inviteCode, counterText: ''),
                    onSubmitted: (_) => _join(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(_error!, style: AppText.meta.copyWith(color: AppColors.dangerInk)),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(onPressed: _busy ? null : _join, child: const Text(S.join)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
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
