import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import 'strings.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';
import 'theme/app_text.dart';

/// White rounded card on the page background (DESIGN.md Ek C).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = AppRadius.card,
    this.raised = false,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;

  /// v2 soft shadow for summary cards.
  final bool raised;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: borderColor == null ? null : Border.all(color: borderColor!, width: AppSize.lineWidth),
        boxShadow: raised ? cardShadow : null,
      ),
      child: child,
    );
  }
}

const cardShadow = [BoxShadow(color: AppColors.shadowCard, blurRadius: 30, offset: Offset(0, 12))];
const softShadow = [BoxShadow(color: AppColors.shadowSoft, blurRadius: 22, offset: Offset(0, 8))];
const primaryShadow = [BoxShadow(color: AppColors.shadowPrimary, blurRadius: 24, offset: Offset(0, 10))];

/// Blue gradient header that melts into the page background (DESIGN.md v2).
/// The gradient stays between headerTop and headerTextFloor down to
/// [solidHeight], so white title and subtitle keep AA contrast (Karar #15).
class GradientHeaderBackground extends StatelessWidget {
  const GradientHeaderBackground({super.key, required this.height, required this.solidHeight});

  final double height;
  final double solidHeight;

  @override
  Widget build(BuildContext context) {
    final solidStop = (solidHeight / height).clamp(0.0, 1.0);
    final rest = 1 - solidStop;
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            AppColors.headerTop,
            AppColors.headerTextFloor,
            AppColors.headerMid,
            AppColors.headerMist,
            AppColors.background,
          ],
          stops: [0, solidStop, solidStop + rest * 0.3, solidStop + rest * 0.7, 1],
        ),
      ),
    );
  }
}

/// Translucent square icon button on the gradient header.
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.headerButton,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.inner),
        onTap: onPressed,
        child: SizedBox.square(
          dimension: AppSize.buttonInline,
          child: Tooltip(message: tooltip, child: Icon(icon, color: AppColors.onPrimary, size: AppSize.icon)),
        ),
      ),
    );
  }
}

/// White square back/icon button for screens without a gradient header.
class PlainIconButton extends StatelessWidget {
  const PlainIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.color});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.inner),
        onTap: onPressed,
        child: SizedBox.square(
          dimension: AppSize.buttonInline,
          child: Tooltip(message: tooltip, child: Icon(icon, color: color ?? AppColors.ink, size: AppSize.icon)),
        ),
      ),
    );
  }
}

/// State of a timeline dot (DESIGN.md v2, Ek D "Zaman çizelgesi").
enum DotKind { done, now, next, upcoming, note, unowned, missed, notGiven, skipped }

class TimelineDot extends StatelessWidget {
  const TimelineDot({super.key, required this.kind, required this.icon, this.size = AppSize.dot});

  final DotKind kind;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final iconSize = size * 0.48;
    final shownIcon = kind == DotKind.done ? Icons.check_rounded : icon;
    final (Color? bg, Gradient? gradient, Color fg, Color? border, bool dashed, bool halo) = switch (kind) {
      DotKind.done => (null, const LinearGradient(colors: [AppColors.doneStart, AppColors.doneEnd], begin: Alignment.topLeft, end: Alignment.bottomRight), AppColors.doneInk, null, false, false),
      DotKind.now => (AppColors.primary, null, AppColors.onPrimary, null, false, true),
      DotKind.next => (AppColors.surface, null, AppColors.primaryText, AppColors.primary, false, true),
      DotKind.upcoming => (AppColors.surface, null, AppColors.upcomingInk, AppColors.outline, false, false),
      DotKind.note => (AppColors.attention, null, AppColors.attentionInk, null, false, false),
      DotKind.unowned => (AppColors.danger, null, AppColors.dangerInk, AppColors.dangerSolid, true, false),
      DotKind.missed => (AppColors.dangerSolid, null, AppColors.onPrimary, null, false, false),
      DotKind.notGiven => (AppColors.danger, null, AppColors.dangerInk, null, false, false),
      DotKind.skipped => (AppColors.neutralSoft, null, AppColors.neutralInk, null, false, false),
    };
    Widget dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        gradient: gradient,
        shape: BoxShape.circle,
        border: border != null && !dashed ? Border.all(color: border, width: 2.5) : null,
        boxShadow: halo || kind == DotKind.missed
            ? [BoxShadow(color: kind == DotKind.missed ? AppColors.danger : AppColors.primaryHalo, spreadRadius: AppSize.halo)]
            : null,
      ),
      child: Icon(shownIcon, color: fg, size: iconSize),
    );
    if (dashed) {
      dot = CustomPaint(foregroundPainter: _DashedCirclePainter(color: border!), child: dot);
    }
    return dot;
  }
}

/// Small dashed ring used for "sahipsiz" in legends and pills.
class DashedRing extends StatelessWidget {
  const DashedRing({super.key, this.size = AppSize.legendDot, this.color = AppColors.dangerSolid});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _DashedCirclePainter(color: color, stroke: 3, dashes: 6));
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color, this.stroke = 2.5, this.dashes = 10});

  final Color color;
  final double stroke;
  final int dashes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}

/// One row of a vertical timeline. The line runs through the dot centers and
/// stretches with the row height, so large system text never breaks it.
class TimelineRow extends StatelessWidget {
  const TimelineRow({
    super.key,
    required this.dot,
    required this.child,
    this.isFirst = false,
    this.isLast = false,
    this.dotSize = AppSize.dot,
    this.gap = AppSpacing.mdl,
    this.minHeight = AppSize.buttonPrimary,
    this.alignTop = false,
  });

  final Widget dot;
  final Widget child;
  final bool isFirst;
  final bool isLast;
  final double dotSize;
  final double gap;
  final double minHeight;

  /// Dot sits at the top of an expanded row (current task card).
  final bool alignTop;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: dotSize,
            child: Stack(
              alignment: alignTop ? Alignment.topCenter : Alignment.center,
              children: [
                Column(
                  children: [
                    Expanded(child: _segment(visible: !isFirst)),
                    Expanded(child: _segment(visible: !isLast)),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.only(top: alignTop ? AppSpacing.mdl : 0),
                  child: dot,
                ),
              ],
            ),
          ),
          SizedBox(width: gap),
          Expanded(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Align(alignment: alignTop ? Alignment.topLeft : Alignment.centerLeft, child: child),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segment({required bool visible}) => Center(
        child: Container(width: AppSize.lineWidth, color: visible ? AppColors.line : null),
      );
}

/// Two-line text block of a timeline row: small meta on top, name below.
class TimelineText extends StatelessWidget {
  const TimelineText({super.key, required this.meta, required this.title, this.metaColor, this.large = false});

  final String meta;
  final String title;
  final Color? metaColor;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            meta,
            style: AppText.timeMeta.copyWith(
              color: metaColor ?? AppColors.inkMuted,
              fontWeight: metaColor == null ? FontWeight.w600 : FontWeight.w700,
            ),
          ),
          Text(title, style: large ? AppText.bodyLg : AppText.body.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Daily progress ring (DESIGN.md v2). Either a single gradient arc for
/// [value] in 0..1, or equal [segments] colored one by one (medications).
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    this.value = 0,
    this.segments,
    required this.center,
    this.size = AppSize.ring,
    this.stroke = AppSize.ringStroke,
  });

  final double value;
  final List<Color>? segments;
  final Widget center;
  final double size;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(value: value.clamp(0, 1), segments: segments, stroke: stroke),
        child: Center(child: center),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.segments, required this.stroke});

  final double value;
  final List<Color>? segments;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    const start = -math.pi / 2;
    final segs = segments;
    if (segs != null && segs.isNotEmpty) {
      final sweep = 2 * math.pi / segs.length;
      final gap = segs.length > 1 ? 0.32 : 0.0;
      for (var i = 0; i < segs.length; i++) {
        canvas.drawArc(rect, start + i * sweep + gap / 2, sweep - gap, false, base..color = segs[i]);
      }
      return;
    }
    canvas.drawArc(rect, 0, 2 * math.pi, false, base..color = AppColors.ringTrack);
    if (value <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [AppColors.ringStart, AppColors.ringEnd],
        transform: GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(rect, start, 2 * math.pi * value, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.segments != segments;
}

/// "3/5" over "bugün" inside a ring.
class RingCount extends StatelessWidget {
  const RingCount({super.key, required this.done, required this.total, this.caption, this.large = true});

  final int done;
  final int total;
  final String? caption;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: '$done',
            style: (large ? AppText.display : AppText.title).copyWith(height: 1),
            children: [
              TextSpan(text: '/$total', style: AppText.heading.copyWith(color: AppColors.inkMuted)),
            ],
          ),
        ),
        if (caption != null) Text(caption!, style: AppText.meta.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// One-line amber Dikkat strip, the compact Dikkat card (DESIGN.md v2).
class AttentionStrip extends StatelessWidget {
  const AttentionStrip({super.key, required this.items, this.onTap});

  final List<AttentionItem> items;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${S.attentionList}: ${items.map((i) => i.text).join(', ')}',
      button: onTap != null,
      child: Material(
        color: AppColors.attention,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.inner),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.buttonInline),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.mdl, vertical: AppSpacing.sm),
              child: Row(
                children: [
                  const Icon(Icons.shield_outlined, color: AppColors.attentionInk, size: AppSize.icon),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      items.isEmpty ? S.attentionEmpty : items.map((i) => i.text).join(' · '),
                      style: AppText.bodySm.copyWith(color: AppColors.attentionInk),
                    ),
                  ),
                  if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.attentionInk, size: AppSize.iconSmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three-up info tile: icon circle over a short line (DESIGN.md v2).
class InfoTile extends StatelessWidget {
  const InfoTile({super.key, required this.leading, required this.label, this.square = false});

  final Widget leading;
  final Widget label;

  /// Rounded square icon (handoff summary) instead of a plain tile.
  final bool square;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.mdl, horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        boxShadow: softShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(height: AppSpacing.sm),
          DefaultTextStyle.merge(textAlign: TextAlign.center, style: AppText.bodySm, child: label),
        ],
      ),
    );
  }
}

/// Tinted circle around an icon.
class IconCircle extends StatelessWidget {
  const IconCircle({super.key, required this.icon, required this.bg, required this.fg, this.size = AppSize.iconBadge, this.radius});

  final IconData icon;
  final Color bg;
  final Color fg;
  final double size;

  /// Rounded square instead of a circle.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: radius == null ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: radius == null ? null : BorderRadius.circular(radius!),
      ),
      child: Icon(icon, color: fg, size: size * 0.5),
    );
  }
}

/// Round approve toggle on an AI suggestion row (DESIGN.md v2).
class CheckCircleButton extends StatelessWidget {
  const CheckCircleButton({super.key, required this.checked, required this.label, required this.onPressed});

  final bool checked;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: checked,
      label: label,
      child: InkResponse(
        onTap: onPressed,
        radius: AppSize.buttonInline / 2,
        child: Container(
          width: AppSize.buttonInline,
          height: AppSize.buttonInline,
          decoration: BoxDecoration(
            color: checked ? AppColors.successSolid : AppColors.surface,
            shape: BoxShape.circle,
            border: checked ? null : Border.all(color: AppColors.handle, width: 2.5),
          ),
          child: checked ? const Icon(Icons.check_rounded, color: AppColors.onPrimary, size: AppSize.icon) : null,
        ),
      ),
    );
  }
}

/// Raised primary button with the v2 blue glow.
class RaisedPrimaryButton extends StatelessWidget {
  const RaisedPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = AppSize.buttonPrimary,
    this.radius = AppRadius.button,
    this.color = AppColors.primary,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double radius;
  final Color color;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final large = height >= AppSize.buttonSimpleMode;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: onPressed == null ? null : primaryShadow,
      ),
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          minimumSize: Size.fromHeight(height),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
          textStyle: large ? AppText.bodyLg : AppText.bodyStrong.copyWith(fontSize: AppText.heading.fontSize),
        ),
        child: busy
            ? const SizedBox.square(
                dimension: AppSize.icon,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onPrimary),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: large ? AppSize.iconLarge - 2 : AppSize.icon - 2),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                ],
              ),
      ),
    );
  }
}

/// Soft green "done" banner in place of a primary button.
class DoneBanner extends StatelessWidget {
  const DoneBanner({super.key, required this.label, this.height = AppSize.buttonPrimary, this.radius = AppRadius.button, this.onTap});

  final String label;
  final double height;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.success,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_rounded, color: AppColors.successInk, size: AppSize.icon),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(label, style: AppText.bodyStrong.copyWith(color: AppColors.successInk))),
            ],
          ),
        ),
      ),
    );
  }
}

/// White footer bar pinned to the bottom with a hairline top border.
class FooterBar extends StatelessWidget {
  const FooterBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpacing.gutter, AppSpacing.md, AppSpacing.gutter, AppSpacing.gutter),
      child: SafeArea(top: false, child: child),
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
    this.textStyle,
    this.ring = false,
  });

  final String name;
  final String? colorHex;

  /// Overrides [colorHex] with a token color.
  final Color? color;
  final double size;
  final TextStyle? textStyle;

  /// White outline when the avatar sits on the gradient header.
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final style = textStyle ??
        (size <= AppSize.avatarSmall
            ? AppText.meta.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800)
            : size <= AppSize.avatarMedium
                ? AppText.body.copyWith(fontWeight: FontWeight.w800)
                : AppText.heading.copyWith(fontWeight: FontWeight.w800));
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? AppColors.fromHex(colorHex),
        shape: BoxShape.circle,
        border: ring ? Border.all(color: AppColors.surface, width: AppSize.lineWidth) : null,
      ),
      child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: style),
    );
  }
}

/// Care recipient photo. The image lives only in the local demo build
/// (assets/local, excluded from git, Karar #65); without it the initial shows.
class RecipientAvatar extends StatelessWidget {
  const RecipientAvatar({super.key, required this.name, required this.size, this.textStyle});

  static const _photo = 'assets/local/recipient_photo.jpg';

  final String name;
  final double size;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final fallback = MemberAvatar(name: name, color: AppColors.recipientAvatar, size: size, textStyle: textStyle);
    return Semantics(
      label: name,
      image: true,
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(color: AppColors.recipientAvatar, shape: BoxShape.circle),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            _photo,
            fit: BoxFit.cover,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
            errorBuilder: (_, _, _) => fallback,
          ),
        ),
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
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: fg, size: size * 0.45),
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
