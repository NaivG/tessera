// =============================================================================
// Typography · Tessera v1
//
// 主字：Noto Sans SC（中文）+ Inter（英文/数字）
// 等宽：SF Mono / JetBrains Mono
// 8 档：display.lg / display.sm / title.lg / title.sm /
//      body.lg / body.md / body.sm / code.md
// 
// =============================================================================

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Tessera 专用 TextTheme 构建器。
///
/// 中英混排：所有 body 强制 `height: 1.4` 保证中文行高舒适；
/// 数字 / 代码段默认使用 `fontFeatures: [FontFeature.tabularFigures()]` 让
/// token 计数等长数字按等宽对齐（不同字号的数字不会"跳"）。
class TesseraTypography {
  const TesseraTypography._();

  static const String _familySans = 'Noto Sans SC';
  static const String _familyCode = 'JetBrains Mono';

  static const List<FontFeature> _tabularFigs = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle _base({
    required double size,
    required double height,
    required double tracking,
    FontWeight weight = FontWeight.w400,
    String family = _familySans,
    List<FontFeature>? features,
  }) {
    return TextStyle(
      fontFamily: family,
      fontFamilyFallback: family == _familyCode ? const ['SF Mono'] : const ['Inter'],
      fontSize: size,
      height: height / size,
      letterSpacing: tracking,
      fontWeight: weight,
      fontFeatures: features,
    );
  }

  // ----- Display --------------------------------------------------------------
  static TextStyle displayLg({Color? color}) => _base(
        size: TesseraFontSize.displayLg,
        height: TesseraLineHeight.displayLg,
        tracking: TesseraLetterSpacing.displayLg,
        weight: FontWeight.w600,
        features: _tabularFigs,
      ).copyWith(color: color);

  static TextStyle displaySm({Color? color}) => _base(
        size: TesseraFontSize.displaySm,
        height: TesseraLineHeight.displaySm,
        tracking: TesseraLetterSpacing.displaySm,
        weight: FontWeight.w600,
        features: _tabularFigs,
      ).copyWith(color: color);

  // ----- Title ---------------------------------------------------------------
  static TextStyle titleLg({Color? color}) => _base(
        size: TesseraFontSize.titleLg,
        height: TesseraLineHeight.titleLg,
        tracking: TesseraLetterSpacing.titleLg,
        weight: FontWeight.w600,
        features: _tabularFigs,
      ).copyWith(color: color);

  static TextStyle titleSm({Color? color}) => _base(
        size: TesseraFontSize.titleSm,
        height: TesseraLineHeight.titleSm,
        tracking: TesseraLetterSpacing.titleSm,
        weight: FontWeight.w600,
        features: _tabularFigs,
      ).copyWith(color: color);

  // ----- Body ----------------------------------------------------------------
  static TextStyle bodyLg({Color? color}) => _base(
        size: TesseraFontSize.bodyLg,
        height: TesseraLineHeight.bodyLg,
        tracking: TesseraLetterSpacing.bodyLg,
        features: _tabularFigs,
      ).copyWith(color: color);

  static TextStyle bodyMd({Color? color}) => _base(
        size: TesseraFontSize.bodyMd,
        height: TesseraLineHeight.bodyMd,
        tracking: TesseraLetterSpacing.bodyMd,
        features: _tabularFigs,
      ).copyWith(color: color);

  static TextStyle bodySm({Color? color}) => _base(
        size: TesseraFontSize.bodySm,
        height: TesseraLineHeight.bodySm,
        tracking: TesseraLetterSpacing.bodySm,
        features: _tabularFigs,
      ).copyWith(color: color);

  // ----- Code ----------------------------------------------------------------
  static TextStyle codeMd({Color? color}) => _base(
        size: TesseraFontSize.codeMd,
        height: TesseraLineHeight.codeMd,
        tracking: TesseraLetterSpacing.codeMd,
        weight: FontWeight.w500,
        family: _familyCode,
      ).copyWith(color: color);

  // ---------------------------------------------------------------------------

  /// 把上述样式注入到 M3 TextTheme，让所有 `Theme.of(context).textTheme.xxx` 调用
  /// 自动获得 Tessera 排版。
  static TextTheme buildTextTheme(ColorScheme scheme) {
    return TextTheme(
      displayLarge: displayLg(color: scheme.onSurface),
      displayMedium: displayLg(color: scheme.onSurface),
      displaySmall: displaySm(color: scheme.onSurface),
      headlineLarge: displayLg(color: scheme.onSurface),
      headlineMedium: displaySm(color: scheme.onSurface),
      headlineSmall: titleLg(color: scheme.onSurface),
      titleLarge: titleLg(color: scheme.onSurface),
      titleMedium: titleSm(color: scheme.onSurface),
      titleSmall: titleSm(color: scheme.onSurfaceVariant),
      bodyLarge: bodyLg(color: scheme.onSurface),
      bodyMedium: bodyMd(color: scheme.onSurface),
      bodySmall: bodySm(color: scheme.onSurfaceVariant),
      labelLarge: titleSm(color: scheme.onSurface),
      labelMedium: bodyMd(color: scheme.onSurfaceVariant),
      labelSmall: bodySm(color: scheme.onSurfaceVariant),
    );
  }
}
