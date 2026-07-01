// =============================================================================
// AppTheme · Tessera v1
//
// `seedColor: Colors.black` + accent `0xFF0A84FF`。两套（light/dark）
// 调色板 ColorScheme。
// =============================================================================

import 'package:flutter/material.dart';

import 'tokens.dart';
import 'typography.dart';

class TesseraAppTheme {
  const TesseraAppTheme._();

  /// 单一 accent
  static const Color accent = TesseraColors.primaryLight;
  static const Color accentDark = TesseraColors.primaryDark;

  // -------- Light ------------------------------------------------------------

  static ThemeData light() {
    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: TesseraColors.primaryLight,
      onPrimary: TesseraColors.onPrimaryLight,
      secondary: TesseraColors.primaryLight,
      onSecondary: TesseraColors.onPrimaryLight,
      tertiary: TesseraColors.primaryLight,
      onTertiary: TesseraColors.onPrimaryLight,
      error: TesseraColors.errorLight,
      onError: TesseraColors.onPrimaryLight,
      surface: TesseraColors.surfaceLight,
      onSurface: TesseraColors.onSurfaceLight,
      onSurfaceVariant: TesseraColors.onSurfaceVariantLight,
      surfaceContainerLowest: TesseraColors.surfaceLight,
      surfaceContainerLow: TesseraColors.surfaceLight,
      surfaceContainer: TesseraColors.surfaceContainerLight,
      surfaceContainerHigh: TesseraColors.surfaceContainerHighLight,
      surfaceContainerHighest: TesseraColors.surfaceContainerHighLight,
      outline: TesseraColors.outlineLight,
      outlineVariant: TesseraColors.outlineVariantLight,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: TesseraColors.onSurfaceLight,
      onInverseSurface: TesseraColors.surfaceLight,
      inversePrimary: TesseraColors.primaryDark,
      surfaceTint: TesseraColors.primaryLight,
    );

    return _build(scheme);
  }

  // -------- Dark -------------------------------------------------------------

  static ThemeData dark() {
    final scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: TesseraColors.primaryDark,
      onPrimary: TesseraColors.onPrimaryDark,
      secondary: TesseraColors.primaryDark,
      onSecondary: TesseraColors.onPrimaryDark,
      tertiary: TesseraColors.primaryDark,
      onTertiary: TesseraColors.onPrimaryDark,
      error: TesseraColors.errorDark,
      onError: TesseraColors.onPrimaryDark,
      surface: TesseraColors.surfaceDark,
      onSurface: TesseraColors.onSurfaceDark,
      onSurfaceVariant: TesseraColors.onSurfaceVariantDark,
      surfaceContainerLowest: TesseraColors.surfaceDark,
      surfaceContainerLow: TesseraColors.surfaceDark,
      surfaceContainer: TesseraColors.surfaceContainerDark,
      surfaceContainerHigh: TesseraColors.surfaceContainerHighDark,
      surfaceContainerHighest: TesseraColors.surfaceContainerHighDark,
      outline: TesseraColors.outlineDark,
      outlineVariant: TesseraColors.outlineVariantDark,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: TesseraColors.onSurfaceDark,
      onInverseSurface: TesseraColors.surfaceDark,
      inversePrimary: TesseraColors.primaryLight,
      surfaceTint: TesseraColors.primaryDark,
    );

    return _build(scheme);
  }

  // -------- 共享构造 ---------------------------------------------------------

  static ThemeData _build(ColorScheme scheme) {
    final textTheme = TesseraTypography.buildTextTheme(scheme);

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      dividerColor: scheme.outline,
      dividerTheme: DividerThemeData(
        color: scheme.outline,
        thickness: 0.5,
        space: 0.5,
      ),
      splashFactory: NoSplash.splashFactory, // §6.1 禁 ripple
      highlightColor: Colors.transparent,
      hoverColor: scheme.surfaceContainer,
      focusColor: scheme.surfaceContainer,
      splashColor: Colors.transparent,
      visualDensity: VisualDensity.standard,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      fontFamily: 'Noto Sans SC',
      fontFamilyFallback: const ['Inter', 'SF Pro', 'JetBrains Mono', 'MiSans'],
      // ---- AppBar (留作 fallback,新代码统一用 MinimalTopBar) ----
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TesseraTypography.titleSm(color: scheme.onSurface),
        toolbarTextStyle: TesseraTypography.bodyMd(color: scheme.onSurface),
      ),
      // ---- Card 全部 elevation = 0 ----
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.lg),
        ),
      ),
      // ---- FilledButton 默认 styling ----
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TesseraRadius.md),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: TesseraSpace.s4,
            vertical: TesseraSpace.s3,
          ),
          textStyle: TesseraTypography.titleSm(color: scheme.onPrimary),
        ),
      ),
      // ---- TextButton / IconButton ----
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TesseraRadius.md),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: TesseraSpace.s3,
            vertical: TesseraSpace.s2,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurface,
          shape: const CircleBorder(),
          padding: const EdgeInsets.all(TesseraSpace.s2),
        ),
      ),
      // ---- Input ----
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        hoverColor: Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: TesseraSpace.s4,
          vertical: TesseraSpace.s3,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.md),
          borderSide: BorderSide(color: scheme.outlineVariant, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.md),
          borderSide: BorderSide(color: scheme.outlineVariant, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.md),
          borderSide: BorderSide(color: scheme.primary, width: 0.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.md),
          borderSide: BorderSide(color: scheme.error, width: 0.5),
        ),
        hintStyle: TesseraTypography.bodyMd(color: scheme.onSurfaceVariant),
      ),
      // ---- Switch / Check ----
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return scheme.onPrimary;
          return scheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return scheme.primary;
          return scheme.surfaceContainerHigh;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: scheme.outline, width: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.sm / 2),
        ),
      ),
      // ---- Dialog / Sheet 阴影由页面处理 ----
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.lg),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TesseraRadius.lg),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 0,
        backgroundColor: scheme.surfaceContainerHigh,
        contentTextStyle: TesseraTypography.bodyMd(color: scheme.onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.md),
        ),
      ),
      // ---- List tile ----
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: TesseraSpace.s4,
          vertical: TesseraSpace.s1,
        ),
        titleTextStyle: TesseraTypography.titleSm(color: scheme.onSurface),
        subtitleTextStyle: TesseraTypography.bodyMd(color: scheme.onSurfaceVariant),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        circularTrackColor: scheme.surfaceContainerHigh,
        linearTrackColor: scheme.surfaceContainerHigh,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: TesseraTypography.titleSm(color: scheme.primary).copyWith(
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TesseraTypography.titleSm(color: scheme.onSurface),
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: scheme.primary, width: 2),
          insets: const EdgeInsets.symmetric(horizontal: TesseraSpace.s4),
        ),
        dividerColor: Colors.transparent,
      ),
    );
  }
}

/// 复用的工具：从 BuildContext 取出 Tessera token 化的 ThemeData 相关值。
extension TesseraThemeContext on BuildContext {
  ColorScheme get tesseraColors => Theme.of(this).colorScheme;
  TextTheme get tesseraText => Theme.of(this).textTheme;
}
