/// 对话风格 — 决定 AI 输出的语气、句式、用词 / Response style — shapes tone, syntax, and word choice
enum ResponseStyle {
  /// 原版 — 不附加风格片段，使用助手默认语气 / Original — no preset fragment
  original,

  /// 平衡 — 友好、直接，随用户语气自适应 / Balanced — friendly, direct, matches the user's register
  balanced,

  /// 机械 — 精确、技术化，零修饰术语优先 / Mechanical — precise, technical, terminology-first
  mechanical,

  /// 专业 — 顾问式、克制，适合工作场景 / Professional — consultative, polished, workplace-ready
  professional,

  /// 亲和 — 温暖、对话式，轻度幽默 / Friendly — warm, conversational, light humor
  friendly,

  /// 个性 — 镜像用户自己的用词与节奏 / Personalized — mirrors the user's own voice and pacing
  personalized,

  /// 豆包 — 超口语化降维表达,精度敏感任务会显式标注 / Doubao — ultra-casual, dimensionality-reduced; precision-sensitive tasks are flagged
  doubao;

  /// 从字符串名称解析 / Parse from stored enum name
  static ResponseStyle fromName(String? name) {
    if (name == null) return ResponseStyle.original;
    return ResponseStyle.values.firstWhere(
      (s) => s.name == name,
      orElse: () => ResponseStyle.original,
    );
  }
}
