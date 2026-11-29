/// Spacing, radius and size tokens from DESIGN.md Ek C.
abstract final class AppSpacing {
  static const gutter = 20.0;
  static const cardPadding = 16.0;
  static const cardGap = 12.0;
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const mdl = 14.0;
  static const lg = 16.0;
  static const lgx = 18.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class AppRadius {
  static const card = 24.0;
  static const cardLarge = 28.0;
  static const tile = 22.0;
  static const inner = 16.0;
  static const button = 18.0;
  static const buttonLarge = 22.0;
  static const buttonSmall = 14.0;
  static const pill = 999.0;
}

abstract final class AppSize {
  static const buttonPrimary = 56.0;
  static const buttonInline = 48.0;
  static const buttonSimpleMode = 64.0;

  /// Simple mode text is already enlarged (body 20 vs 16), so the system text scale is capped here.
  static const simpleModeMaxTextScale = 1.15;
  static const avatarSmall = 30.0;
  static const avatarMedium = 40.0;
  static const avatar = 44.0;
  static const avatarLarge = 56.0;
  static const iconSmall = 18.0;
  static const icon = 22.0;
  static const iconLarge = 28.0;
  static const iconBadge = 40.0;
  static const labelColumn = 96.0;

  /// v2 timeline dots and line.
  static const dot = 40.0;
  static const dotStrip = 36.0;
  static const dotSimple = 56.0;
  static const lineWidth = 2.0;
  static const halo = 5.0;

  /// v2 progress ring.
  static const ring = 112.0;
  static const ringStroke = 12.0;
  static const ringSimple = 88.0;
  static const ringSimpleStroke = 10.0;
  static const legendDot = 14.0;

  static const handleWidth = 44.0;
  static const handleHeight = 5.0;
  static const tileHeight = 96.0;

  /// Gradient header heights; the gradient starts lightening below the solid part.
  static const header = 300.0;
  static const headerSolid = 130.0;
  static const headerTall = 400.0;
  static const headerTallSolid = 290.0;
}
