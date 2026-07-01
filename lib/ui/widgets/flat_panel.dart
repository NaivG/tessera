// =============================================================================
// FlatPanel · Tessera v1
//
// 取代 Card 的零阴影容器。默认 surface-container 背景 + radius.lg 圆角。
// 
// =============================================================================

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class FlatPanel extends StatelessWidget {
  const FlatPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(TesseraSpace.s4),
    this.background,
    this.borderRadius,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? background;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = borderRadius ?? BorderRadius.circular(TesseraRadius.lg);
    final panel = Material(
      color: background ?? scheme.surfaceContainer,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        hoverColor: scheme.surfaceContainerHigh,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Padding(padding: padding, child: child),
      ),
    );
    return panel;
  }
}
