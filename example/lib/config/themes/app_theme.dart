import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/config/themes/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light =>
      AppThemeBuilder.buildLightTheme(
        primaryColor: AppPalette.primary,
      ).copyWith(
        inputDecorationTheme: const InputDecorationTheme(
          border: IftaBoxInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppSizes.radiusMd)),
          ),
        ),
      );

  static ThemeData get dark =>
      AppThemeBuilder.buildDarkTheme(primaryColor: AppPalette.primary).copyWith(
        inputDecorationTheme: const InputDecorationTheme(
          border: IftaBoxInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppSizes.radiusMd)),
          ),
        ),
      );
}
