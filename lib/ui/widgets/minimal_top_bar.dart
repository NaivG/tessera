// =============================================================================
// MinimalTopBar · Tessera v1
//
// 取代 AppBar 的极简顶栏。
//  - 高度: 移动 56dp / 桌面 64dp
//  - 左上：display.sm 大标题（24px, 600）
//  - 右上：≤ 2 个 IconButton / TextButton
//  - 背景: surface, elevation: 0
//  - 底部: 可选 1px hairline 分隔
//
// =============================================================================

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'hairline_divider.dart';

class MinimalTopBar extends StatelessWidget implements PreferredSizeWidget {
  const MinimalTopBar({
    super.key,
    required this.title,
    this.actions = const [],
    this.showBackButton = false,
    this.showHairline = true,
    this.leading,
    this.backgroundColor,
  });

  final String title;
  final List<Widget> actions;
  final bool showBackButton;
  final bool showHairline;
  final Widget? leading;
  final Color? backgroundColor;

  @override
  Size get preferredSize => Size.fromHeight(_height);

  double get _height {
    // Platform-agnostic default; we size responsively via LayoutBuilder when built.
    return TesseraContainer.topBarDesktop;
  }

  bool _onCompact(BuildContext context) =>
      TesseraBreakpoint.isCompact(context);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final compact = _onCompact(context);
    final height = compact ? TesseraContainer.topBarMobile : TesseraContainer.topBarDesktop;

    Widget? leadingWidget = leading;
    if (leadingWidget == null && showBackButton) {
      leadingWidget = IconButton(
        icon: const Icon(Icons.arrow_back, size: 20),
        onPressed: () {
          final nav = Navigator.of(context);
          if (nav.canPop()) nav.pop();
        },
      );
    }

    return Material(
      color: backgroundColor ?? scheme.surface,
      child: SizedBox(
        height: height,
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? TesseraSpace.s3 : TesseraSpace.s4,
                ),
                child: Row(
                  children: [
                    ?leadingWidget,
                    if (leadingWidget != null) const SizedBox(width: TesseraSpace.s2),
                    Expanded(
                      child: Text(
                        title,
                        style: TesseraTypography.titleLg(color: scheme.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...actions,
                    if (actions.isNotEmpty) const SizedBox(width: TesseraSpace.s1),
                  ],
                ),
              ),
            ),
            if (showHairline) const HairlineDivider(),
          ],
        ),
      ),
    );
  }
}
