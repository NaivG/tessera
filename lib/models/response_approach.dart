/// 执行思路 — 决定 AI 的推理模式与回答结构 / Reasoning approach — shapes how the AI thinks and structures answers
enum ResponseApproach {
  /// 原版 — 不附加思路片段，使用默认推理方式 / Original — no preset fragment
  original,

  /// 保守 — 单一最稳妥答案，回避推测 / Conservative — single high-confidence answer, no speculation
  conservative,

  /// 平衡 — 多角度对比后给出推荐 / Balanced — compare options, then recommend
  balanced,

  /// 创造 — 多个候选方案，让用户挑选 / Creative — multiple options, let the user choose
  creative,

  /// 探索 — 开放探索，明确标注已知/合理/推测 / Exploratory — open investigation with explicit uncertainty layers
  exploratory;

  /// 从字符串名称解析 / Parse from stored enum name
  static ResponseApproach fromName(String? name) {
    if (name == null) return ResponseApproach.original;
    return ResponseApproach.values.firstWhere(
      (a) => a.name == name,
      orElse: () => ResponseApproach.original,
    );
  }
}
