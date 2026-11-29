import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Type scale from DESIGN.md Ek B (Plus Jakarta Sans).
abstract final class AppText {
  static TextStyle _jakarta(double size, FontWeight weight, {double height = 1.3}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: AppColors.ink,
      );

  static final display = _jakarta(30, FontWeight.w800, height: 1.2);
  static final titleLg = _jakarta(26, FontWeight.w800, height: 1.2);
  static final title = _jakarta(24, FontWeight.w800, height: 1.2);
  static final titleSm = _jakarta(22, FontWeight.w800, height: 1.2);
  static final bodyLg = _jakarta(20, FontWeight.w800);
  static final heading = _jakarta(18, FontWeight.w700);
  static final body = _jakarta(16, FontWeight.w600);
  static final bodyStrong = _jakarta(16, FontWeight.w800);
  static final bodyRegular = _jakarta(16, FontWeight.w400, height: 1.45);
  static final bodySm = _jakarta(15, FontWeight.w700);
  static final caption = _jakarta(14, FontWeight.w600);
  static final meta = _jakarta(13, FontWeight.w500).copyWith(color: AppColors.inkMuted);
  static final label = _jakarta(12, FontWeight.w600);

  /// Clock times (08:00) line up vertically.
  static final time = body.copyWith(
    color: AppColors.primaryText,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Small time line above a timeline row ("08:00 · gözlem").
  static final timeMeta = meta.copyWith(
    fontWeight: FontWeight.w600,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
