import '../models/llm_config.dart';

/// 文生图（text-to-image）提供商的抽象接口
///
/// 与 [LlmProvider] 平级；专门用于对接 Stable Diffusion WebUI、
/// ComfyUI、OpenAI gpt-image 等图片生成后端。
/// 通过 Dart 的 `is` 检查决定是否走原生图片生成路径。
abstract class ImageGenerationProvider {
  /// 提供商标识，对应 [LlmProvider.providerId]
  /// （例如 "sd_api"）
  String get providerId;

  /// 同步执行一次图片生成
  ///
  /// 返回 [ImageGenerationResult] 包含 PNG 字节与生成信息。
  /// 抛出异常表示生成失败（由调用方包装成错误 ToolResult）。
  Future<ImageGenerationResult> generateImage({
    required LlmConfig config,
    required String prompt,

    /// 负面提示词（一般由 provider 内部硬编码，不由调用方传入）
    String? negativePrompt,

    /// 生成图片宽高（像素）
    int? width,
    int? height,

    /// 采样步数 / CFG
    int? steps,
    double? cfgScale,

    /// 随机种子；null 时由后端随机
    int? seed,
  });
}

/// 文生图结果
class ImageGenerationResult {
  /// 图片原始字节（PNG / JPEG 等）
  final List<int> bytes;

  /// MIME 类型，例如 "image/png"
  final String mimeType;

  /// 输出图片宽高（像素）
  final int width;
  final int height;

  /// 后端返回的额外信息（如 SD 的 seed / steps / model hash 等）
  final Map<String, dynamic> info;

  const ImageGenerationResult({
    required this.bytes,
    required this.mimeType,
    required this.width,
    required this.height,
    this.info = const {},
  });
}
