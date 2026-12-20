import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import 'hopkid_typography.dart';

/// Centralized Fredoka + Inter typography system for the Hopkid Flutter app.
class AppTypography {
  AppTypography._();

  static const String brandFont = HopkidTypography.brandFont;
  static const String bodyFont = HopkidTypography.bodyFont;
  static const String fontFamily = bodyFont;

  static const TextStyle display = TextStyle(
    fontFamily: brandFont,
    fontFamilyFallback: HopkidTypography.brandFallback,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
    letterSpacing: -0.5,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: brandFont,
    fontFamilyFallback: HopkidTypography.brandFallback,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryText,
    letterSpacing: -0.3,
  );

  static const TextStyle title = TextStyle(
    fontFamily: brandFont,
    fontFamilyFallback: HopkidTypography.brandFallback,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.primaryText,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.primaryText,
  );

  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.primaryText,
  );

  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle price = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.primaryText,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.secondaryText,
  );

  static TextTheme get textTheme => const TextTheme(
        displayLarge: display,
        headlineMedium: headline,
        titleLarge: title,
        titleMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryText,
        ),
        bodyLarge: body,
        bodyMedium: body,
        bodySmall: caption,
        labelLarge: button,
        labelMedium: label,
      );
}
