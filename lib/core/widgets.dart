import 'package:flutter/material.dart';

import '../data/models.dart';
import 'strings.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';
import 'theme/app_text.dart';

/// White rounded card on the page background (DESIGN.md Ek C).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding, this.radius = AppRadius.card});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }
}

/// Blue gradient header. The gradient only lightens below [solidHeight], so the
/// title and subtitle always sit on at least AppColors.headerTextFloor.
class GradientHeaderBackground extends StatelessWidget {
  const GradientHeaderBackground({super.key, required this.height, required this.solidHeight});

  final double height;
  final double solidHeight;

  @override
  Widget build(BuildContext context) {
    final solidStop = (solidHeight / height).clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            AppColors.headerTop,
            AppColors.headerTextFloor,
            AppColors.headerBottom,
            AppColors.background,
          ],
          stops: [0, solidStop, (solidStop + 1) / 2, 1],
        ),
      ),
    );
  }
}

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.name,
    this.colorHex,
    this.color,
    this.size = AppSize.avatar,
  });

  final String name;
  final String? colorHex;

  /// Overrides [colorHex] with a token color.
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color ?? AppColors.fromHex(colorHex), shape: BoxShape.circle),
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: AppText.heading,
      ),
    );
  }
}

/// Dikkat Listesi card: always first, always amber, collapsible but never hidden.
class AttentionCard extends StatefulWidget {
  const AttentionCard({super.key, required this.items, this.compact = false});

  final List<AttentionItem> items;

  /// Panel shows chips with a "+N" overflow; the profile shows the full table.
  final bool compact;

  @override
  State<AttentionCard> createState() => _AttentionCardState();
}

class _AttentionCardState extends State<AttentionCard> {
  bool _expanded = false;

  static const _compactLimit = 2;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final visible = widget.compact && !_expanded ? items.take(_compactLimit).toList() : items;
    final hidden = items.length - visible.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.attention,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: widget.compact ? () => setState(() => _expanded = !_expanded) : null,
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.attentionInk, size: AppSize.icon),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    S.attentionList,
                    style: AppText.body.copyWith(color: AppColors.attentionInk),
                  ),
                ),
                if (widget.compact) ...[
                  Text(
                    S.attentionCount(items.length),
                    style: AppText.meta.copyWith(color: AppColors.attentionInk),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: AppColors.attentionInk,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final item in visible) _Chip(text: item.text),
              if (hidden > 0)
                InkWell(
                  onTap: () => setState(() => _expanded = true),
                  child: _Chip(text: '+$hidden'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(text, style: AppText.label.copyWith(color: AppColors.attentionInk)),
    );
  }
}

enum PillKind { success, pending, danger, neutral }

/// Status pill: always icon + text, never color alone (DESIGN.md Ek D).
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.kind, required this.label});

  final PillKind kind;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (kind) {
      PillKind.success => (AppColors.success, AppColors.successInk, Icons.check),
      PillKind.pending => (AppColors.primarySoft, AppColors.primaryText, Icons.schedule),
      PillKind.danger => (AppColors.danger, AppColors.dangerInk, Icons.close),
      PillKind.neutral => (AppColors.neutralSoft, AppColors.neutralInk, Icons.skip_next),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSpacing.lg, color: fg),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: AppText.label.copyWith(color: fg)),
        ],
      ),
    );
  }
}

/// Rounded tinted icon for a record type (mockup 2, 3).
class RecordIcon extends StatelessWidget {
  const RecordIcon({super.key, required this.type, this.assignee = false, this.size = AppSize.iconBadge});

  final TaskType type;

  /// The "Sorumlu" row under an appointment.
  final bool assignee;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = assignee
        ? (AppColors.success, AppColors.successInk, Icons.person_outline)
        : switch (type) {
            TaskType.appointment => (AppColors.primarySoft, AppColors.primaryText, Icons.calendar_today_outlined),
            TaskType.supply => (AppColors.danger, AppColors.dangerInk, Icons.medication_outlined),
            TaskType.observation => (AppColors.attention, AppColors.attentionInk, Icons.visibility_outlined),
            TaskType.reportDeadline => (AppColors.ai, AppColors.aiInk, Icons.description_outlined),
            TaskType.task => (AppColors.success, AppColors.successInk, Icons.check_circle_outline),
          };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.button)),
      child: Icon(icon, color: fg, size: AppSize.icon),
    );
  }
}

/// "✦ AI önerisi" badge (DESIGN.md principle 2).
class AiBadge extends StatelessWidget {
  const AiBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(color: AppColors.ai, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: AppSpacing.lg, color: AppColors.aiInk),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: AppText.label.copyWith(color: AppColors.aiInk)),
        ],
      ),
    );
  }
}

/// Centered loader / error used while a provider resolves.
class AsyncStateView extends StatelessWidget {
  const AsyncStateView.loading({super.key}) : onRetry = null, isError = false;
  const AsyncStateView.error({super.key, required this.onRetry}) : isError = true;

  final VoidCallback? onRetry;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    if (!isError) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(S.genericError, style: AppText.bodyRegular, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(onPressed: onRetry, child: const Text(S.retry)),
          ],
        ),
      ),
    );
  }
}

/// Temporary body for tabs built in later ROADMAP blocks.
class ComingSoon extends StatelessWidget {
  const ComingSoon({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.title),
            const SizedBox(height: AppSpacing.lg),
            AppCard(child: Text(S.comingSoon, style: AppText.bodyRegular)),
          ],
        ),
      ),
    );
  }
}
