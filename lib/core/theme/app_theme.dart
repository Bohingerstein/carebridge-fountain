import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text.dart';

/// Light theme only (DESIGN.md: dark mode is out of scope).
abstract final class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
        error: AppColors.dangerInk,
      ),
      scaffoldBackgroundColor: AppColors.background,
    );

    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button));

    return base.copyWith(
      // google_fonts 9 builds TextTheme from package:material_ui, so the Material
      // TextTheme is assembled from our own tokens instead.
      textTheme: TextTheme(
        headlineLarge: AppText.display,
        headlineMedium: AppText.title,
        headlineSmall: AppText.titleSm,
        titleLarge: AppText.heading,
        titleMedium: AppText.body,
        titleSmall: AppText.body,
        bodyLarge: AppText.bodyRegular,
        bodyMedium: AppText.bodyRegular,
        bodySmall: AppText.meta,
        labelLarge: AppText.body,
        labelMedium: AppText.label,
        labelSmall: AppText.label,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size.fromHeight(AppSize.buttonPrimary),
          shape: buttonShape,
          textStyle: AppText.bodyStrong,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          minimumSize: const Size.fromHeight(AppSize.buttonPrimary),
          side: const BorderSide(color: AppColors.border, width: AppSize.lineWidth),
          shape: buttonShape,
          textStyle: AppText.body,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: AppText.bodyRegular.copyWith(color: AppColors.inkMuted),
        labelStyle: AppText.meta,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.lg),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primarySoft,
        indicatorShape: const StadiumBorder(),
        surfaceTintColor: AppColors.surface,
        elevation: 0,
        height: AppSize.buttonPrimary + AppSpacing.gutter,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppText.meta.copyWith(
            color: states.contains(WidgetState.selected) ? AppColors.primaryText : AppColors.inkMuted,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? AppColors.primaryText : AppColors.inkMuted,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: AppText.bodyRegular.copyWith(color: AppColors.onPrimary),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
