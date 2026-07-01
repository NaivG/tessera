// =============================================================================
// HairlineDivider · Tessera v1
//
// 0.5px 高的发丝分隔线，在 3x 屏呈现为 1.5 物理像素，对应 Apple hairline 的视觉密度。
// color 取自 ColorScheme.outline（Light rgba(0,0,0,0.08); Dark rgba(1,1,1,0.12)）。
// 
// =============================================================================

import 'package:flutter/material.dart';

class HairlineDivider extends StatelessWidget {
  const HairlineDivider({super.key, this.padding, this.color});

  /// 上下 / 左右缩进；如希望顶到边则传 null（默认）。
  final EdgeInsetsGeometry? padding;

  /// 自定义颜色；不传则取 ColorScheme.outline。
  final Color? color;

  static const Widget vertical = SizedBox(
    width: 0.5,
    child: ColoredBox(
      color: Colors.transparent, // 占位;真正颜色由 builder 注入
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.outline;
    return Container(
      height: 0.5,
      margin: padding,
      color: c,
    );
  }
}

/// 竖向 hairline —— 0.5px 宽,适合 SideRail 与内容区分隔
class VerticalHairline extends StatelessWidget {
  const VerticalHairline({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 0.5,
      child: ColoredBox(color: scheme.outline),
    );
  }
}
