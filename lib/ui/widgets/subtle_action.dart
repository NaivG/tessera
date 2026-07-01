// =============================================================================
// SubtleAction · Tessera v1
//
// FilledButton 替代品。
//  - SubtleAction.primary    : 背景 primary, 前景 on-primary —— 页面主操作，一页最多一个
//  - SubtleAction.secondary  : 背景 surface-container, 前景 on-surface —— 次操作
//  - SubtleAction.destructive: 透明背景 + 文字 error —— 危险操作
//  - 圆角: 内 padding s3 vertical / s4 horizontal
// 
// =============================================================================

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';

enum SubtleActionKind { primary, secondary, destructive }

class SubtleAction extends StatelessWidget {
  const SubtleAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = SubtleActionKind.primary,
    this.icon,
    this.enabled = true,
    this.expanded = false,
  });

  /// 仅文字
  const SubtleAction.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = SubtleActionKind.primary,
    this.enabled = true,
  })  : icon = null,
        expanded = false;

  final String label;
  final VoidCallback? onPressed;
  final SubtleActionKind kind;
  final IconData? icon;
  final bool enabled;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    late Color bg;
    late Color fg;
    switch (kind) {
      case SubtleActionKind.primary:
        bg = enabled
            ? scheme.primary
            : scheme.primary.withValues(alpha: 0.3);
        fg = scheme.onPrimary;
        break;
      case SubtleActionKind.secondary:
        bg = scheme.surfaceContainer;
        fg = scheme.onSurface;
        break;
      case SubtleActionKind.destructive:
        bg = Colors.transparent;
        fg = scheme.error;
        break;
    }

    final btn = Material(
      color: bg,
      borderRadius: BorderRadius.circular(TesseraRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(TesseraRadius.md),
        onTap: enabled ? onPressed : null,
        hoverColor: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.04),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TesseraSpace.s4,
            vertical: TesseraSpace.s3,
          ),
          child: Row(
            mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: TesseraSpace.s2),
              ],
              Text(
                label,
                style: TesseraTypography.titleSm(color: fg),
              ),
            ],
          ),
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}
