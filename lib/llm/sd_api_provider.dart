import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/image_generation_provider.dart';
import '../core/llm_provider.dart';
import '../models/llm_config.dart';
import '../models/message.dart';
import '../models/model_info.dart';
import '../models/stream_chunk.dart';
import '../models/tool.dart';

/// AUTOMATIC1111(或延申) Stable Diffusion WebUI 适配器
///
/// 仅支持文生图。`chat` / `chatStream` 抛 [UnsupportedError]，
/// 图片生成通过 [generateImage] 调用 `/sdapi/v1/txt2img`。
///
/// 配置（[LlmConfig.extra]）中可携带以下 SD 专属字段（不传则使用默认值）：
/// - `sampler_name`（默认 "Euler"）
/// - `scheduler`（默认 "Automatic"）
/// - `checkpoint_name`（默认空，使用 server 当前 checkpoint）
/// - `enable_hr`（默认 false）
/// - `hr_scale`（默认 2）
/// - `hr_upscaler`（默认 "R-ESRGAN 4x+ Anime6B"）
/// - `denoising_strength`（默认 0.5；属于 Hires fix 范畴但字段名不带 `hr_` 前缀）
/// - `restore_faces`（默认 false）
/// - `tiling`（默认 false）
class SdApiProvider extends LlmProvider implements ImageGenerationProvider {
  @override
  String get providerId => 'sd_api';

  @override
  String get displayName => 'Stable Diffusion';

  /// 默认负面提示词（与 sdapi_test.py 保持一致；现代模型对 negative prompt
  /// 不再敏感，固定即可）
  static const String defaultNegativePrompt =
      'worst quality, bad quality, low quality, jpeg artifacts, '
      'old, oldest, signature, simple background,';

  // ═══════════════════════════════════════════════════════════
  // LlmProvider 接口（text 路径不实现）
  // ═══════════════════════════════════════════════════════════

  @override
  Future<List<ModelInfo>> listAvailableModels({
    String? apiKey,
    String? baseUrl,
  }) async {
    final url = _resolveModelsUrl(baseUrl);
    try {
      final response = await http
          .get(url)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return const [];
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map((m) {
            final title = m['title'] as String? ?? m['model_name'] as String?;
            if (title == null || title.isEmpty) return null;
            return ModelInfo(id: title, type: ModelType.image);
          })
          .whereType<ModelInfo>()
          .toList();
    } catch (e) {
      debugPrint('[SdApiProvider] listAvailableModels failed: $e');
      return const [];
    }
  }

  @override
  Future<ModelInfo?> getModelInfo(
    String modelId, {
    String? apiKey,
    String? baseUrl,
  }) async {
    // SD 模型不携带元数据 — 统一返回 type=image
    return ModelInfo(id: modelId, type: ModelType.image);
  }

  @override
  Future<bool> validateConfig(LlmConfig config) async {
    final url = _resolveModelsUrl(config.baseUrl);
    try {
      final response = await http
          .get(url)
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Message> chat({
    required LlmConfig config,
    required List<Message> history,
    String? systemPrompt,
    List<ToolDefinition>? tools,
  }) {
    throw UnsupportedError(
      'SdApiProvider does not support text chat. Use image_generate tool.',
    );
  }

  @override
  Stream<StreamChunk> chatStream({
    required LlmConfig config,
    required List<Message> history,
    String? systemPrompt,
    List<ToolDefinition>? tools,
  }) {
    throw UnsupportedError(
      'SdApiProvider does not support text chat. Use image_generate tool.',
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ImageGenerationProvider 接口
  // ═══════════════════════════════════════════════════════════

  @override
  Future<ImageGenerationResult> generateImage({
    required LlmConfig config,
    required String prompt,
    String? negativePrompt,
    int? width,
    int? height,
    int? steps,
    double? cfgScale,
    int? seed,
  }) async {
    final baseUrl = config.baseUrl ?? 'http://127.0.0.1:7860';
    final endpoint = Uri.parse('$baseUrl/sdapi/v1/txt2img');
    final extra = config.extra;

    // 合并 style → 在 danbooru prompt 末尾追加质量 tag
    var finalPrompt = prompt;
    final style = _extractStyle(prompt);
    if (style != null) {
      // 把中文 style 关键词直接拼到尾部，让 SD 仍按 danbooru 风格理解
      finalPrompt = '$prompt, $style';
    }

    final body = <String, dynamic>{
      'prompt': finalPrompt,
      'negative_prompt': negativePrompt ?? defaultNegativePrompt,
      'sampler_name': extra['sampler_name'] ?? 'Euler',
      'scheduler': extra['scheduler'] ?? 'Automatic',
      'steps': steps ?? 28,
      'cfg_scale': cfgScale ?? 5,
      'width': width ?? 720,
      'height': height ?? 1280,
      'restore_faces': extra['restore_faces'] ?? false,
      'tiling': extra['tiling'] ?? false,
      'enable_hr': extra['enable_hr'] ?? false,
      'hr_scale': extra['hr_scale'] ?? 2,
      'hr_upscaler': extra['hr_upscaler'] ?? 'R-ESRGAN 4x+ Anime6B',
      'denoising_strength': extra['denoising_strength'] ?? 0.5,
      'send_images': true,
      'save_images': false,
      if ((extra['checkpoint_name'] as String?)?.isNotEmpty == true)
        'checkpoint_name': extra['checkpoint_name'],
      if (seed != null) 'seed': seed,
    };

    debugPrint(
      '[SdApiProvider] generateImage: endpoint=$endpoint, '
      'size=${body['width']}x${body['height']}, steps=${body['steps']}, '
      'cfg=${body['cfg_scale']}, sampler=${body['sampler_name']}, '
      'checkpoint=${body['checkpoint_name'] ?? '(default)'}, '
      'seed=${body['seed'] ?? '(random)'}',
    );

    final response = await http
        .post(
          endpoint,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(minutes: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'SD API returned ${response.statusCode}: ${_truncate(response.body, 500)}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final images = json['images'] as List<dynamic>?;
    if (images == null || images.isEmpty) {
      throw Exception('SD API returned no images');
    }

    final firstImage = images.first;
    final List<int> bytes;
    if (firstImage is String) {
      bytes = base64Decode(firstImage);
    } else if (firstImage is List) {
      bytes = firstImage.cast<int>();
    } else {
      throw Exception('Unexpected image payload type: ${firstImage.runtimeType}');
    }

    // info 字段是 JSON 字符串
    Map<String, dynamic> info = const {};
    final infoRaw = json['info'];
    if (infoRaw is String && infoRaw.isNotEmpty) {
      try {
        info = jsonDecode(infoRaw) as Map<String, dynamic>;
      } catch (_) {
        info = {'raw': infoRaw};
      }
    }

    return ImageGenerationResult(
      bytes: bytes,
      mimeType: 'image/png',
      width: body['width'] as int,
      height: body['height'] as int,
      info: info,
    );
  }

  // ═══════════════════════════════════════════════════════════
  // 内部辅助
  // ═══════════════════════════════════════════════════════════

  Uri _resolveModelsUrl(String? baseUrl) {
    final base = baseUrl ?? 'http://127.0.0.1:7860';
    return Uri.parse('$base/sdapi/v1/sd-models');
  }

  /// 从 prompt 中提取 "in <style> style: ..." 后缀（兼容 _executeImageGenerate
  /// 旧包装），并去掉包装部分返回纯净 danbooru prompt
  String? _extractStyle(String prompt) {
    // 旧路径会写 "Generate an image in <style> style: <prompt>"
    // 真实调用不会带这个前缀；此处保留一个简单 fallback
    return null;
  }

  String _truncate(String s, int max) {
    if (s.length <= max) return s;
    return '${s.substring(0, max)}…';
  }
}
