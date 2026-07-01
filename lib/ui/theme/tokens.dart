// =============================================================================
// Design Tokens · Tessera v1
//
// 整套设计稿的唯一常量来源。所有页面 / 组件只能从此处引用色值 / 间距 / 字号。
// 严禁在页面里出现脱 grid 数字（5/7/9/11/13/14/15/17 等）。
// =============================================================================

import 'package:flutter/material.dart';

// -----------------------------------------------------------------------------
// 1. 色彩 Color
// -----------------------------------------------------------------------------

/// 单点 accent —— 深空蓝。**全 App 仅此一个主色**，其余皆为灰阶。
class TesseraColors {
  const TesseraColors._();

  // Light 调色板
  static const Color primaryLight = Color(0xFF0A84FF);
  static const Color onPrimaryLight = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFFAFAFA);
  static const Color surfaceContainerLight = Color(0xFFF2F2F2);
  static const Color surfaceContainerHighLight = Color(0xFFE8E8E8);
  static const Color onSurfaceLight = Color(0xFF1C1C1E);
  static const Color onSurfaceVariantLight = Color(0xFF6E6E73);
  static const Color outlineLight = Color(0x7F000000); // rgba(0,0,0,0.5)
  static const Color outlineVariantLight = Color(0x3F000000); // rgba(0,0,0,0.25)
  static const Color errorLight = Color(0xFFC0392B);
  static const Color successLight = Color(0xFF1A8754);

  // Dark 调色板
  static const Color primaryDark = Color(0xFF409CFF);
  static const Color onPrimaryDark = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF000000);
  static const Color surfaceContainerDark = Color(0xFF1C1C1E);
  static const Color surfaceContainerHighDark = Color(0xFF2C2C2E);
  static const Color onSurfaceDark = Color(0xFFF2F2F7);
  static const Color onSurfaceVariantDark = Color(0xFF98989D);
  static const Color outlineDark = Color(0x7FFFFFFF); // rgba(255,255,255,0.5)
  static const Color outlineVariantDark = Color(0x3FFFFFFF); // rgba(255,255,255,0.25)
  static const Color errorDark = Color(0xFFFF6961);
  static const Color successDark = Color(0xFF30D158);
}

// -----------------------------------------------------------------------------
// 2. 间距 Spacing —— 8-pt grid，4 是最小单元
// -----------------------------------------------------------------------------

class TesseraSpace {
  const TesseraSpace._();
  static const double s0 = 0;
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;
  static const double s16 = 64;
}

// -----------------------------------------------------------------------------
// 3. 圆角 Radius
// -----------------------------------------------------------------------------

class TesseraRadius {
  const TesseraRadius._();
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;
}

// -----------------------------------------------------------------------------
// 4. 字号 Typography —— 与 typography.dart 中的 TextStyle 对应
// -----------------------------------------------------------------------------

class TesseraFontSize {
  const TesseraFontSize._();
  static const double displayLg = 32;
  static const double displaySm = 24;
  static const double titleLg = 18;
  static const double titleSm = 15;
  static const double bodyLg = 15;
  static const double bodyMd = 13;
  static const double bodySm = 12;
  static const double codeMd = 13;
}

class TesseraLineHeight {
  const TesseraLineHeight._();
  static const double displayLg = 40;
  static const double displaySm = 32;
  static const double titleLg = 24;
  static const double titleSm = 22;
  static const double bodyLg = 22;
  static const double bodyMd = 20;
  static const double bodySm = 18;
  static const double codeMd = 20;
}

class TesseraLetterSpacing {
  const TesseraLetterSpacing._();
  static const double displayLg = -0.5;
  static const double displaySm = -0.3;
  static const double titleLg = -0.2;
  static const double titleSm = -0.1;
  static const double bodyLg = 0;
  static const double bodyMd = 0;
  static const double bodySm = 0.1;
  static const double codeMd = 0;
}

// -----------------------------------------------------------------------------
// 5. 动效 Motion
// -----------------------------------------------------------------------------

class TesseraMotion {
  const TesseraMotion._();
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);

  static const Curve fastCurve = Curves.easeOutCubic;
  static const Curve mediumCurve = Curves.easeInOutCubic;
  static const Curve slowCurve = Curves.easeInOutCubic;
}

// -----------------------------------------------------------------------------
// 6. 阴影 Shadow —— 仅 ModalSheet / Dialog 允许
// -----------------------------------------------------------------------------

class TesseraShadow {
  const TesseraShadow._();
  static const List<BoxShadow> modal = [
    BoxShadow(
      color: Color(0x1F000000), // 12% black
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

// -----------------------------------------------------------------------------
// 7. 中断点 Breakpoint
// -----------------------------------------------------------------------------

class TesseraBreakpoint {
  const TesseraBreakpoint._();
  // 紧凑 (compact) 移动
  static const double compactMax = 600;
  // 中型 (medium) 平板
  static const double mediumMax = 1024;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactMax;

  static bool isMedium(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= compactMax && w < mediumMax;
  }

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= mediumMax;
}

// -----------------------------------------------------------------------------
// 8. 容器尺寸 ContainerSize —— TopBar 高度 / Sheet 高度
// -----------------------------------------------------------------------------

class TesseraContainer {
  const TesseraContainer._();

  /// 移动端 TopBar 高度
  static const double topBarMobile = 56;

  /// 桌面 TopBar 高度
  static const double topBarDesktop = 64;

  /// 桌面 SideRail 宽度
  static const double sideRailWidth = 260;

  /// 移动 Drawer 宽度
  static const double drawerWidth = 280;

  /// 聊天内容最大宽度
  static const double chatMaxWidth = 720;

  /// 设置/表单最大宽度
  static const double formMaxWidth = 960;

  /// Modal Sheet 最大高度
  static double maxSheetHeight(BuildContext context) =>
      MediaQuery.sizeOf(context).height * 0.85;
}
