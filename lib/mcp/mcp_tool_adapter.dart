// =============================================================================
// convertMcpResult — 把 mcp_dart 的 CallToolResult 转成 Tessera 的 ToolResult。
//
// 转换规则:
//   - TextContent        → 追加 .text,用 \n 连接
//   - ImageContent       → 解码 base64 data 写入 MediaLibrary,返回 generatedMedia
//   - AudioContent       → 同上
//   - EmbeddedResource /
//     ResourceLink / 其他 → JSON 编码追加
//
// - 文本为空时回退到 result.toJson() 的 JSON 字符串
// - isError = result.isError ?? false;异常由 ToolRegistry.execute 包装。
// =============================================================================

import 'dart:convert';

import 'package:mcp_dart/mcp_dart.dart';

import '../models/media_attachment.dart';
import '../models/tool.dart';
import '../services/media_library.dart';

/// 把 CallToolResult 转换为 ToolResult。
///
/// `toolCallId` 由 ToolRegistry 在 invoke 时传入。
Future<ToolResult> convertMcpResult(
  String toolCallId,
  CallToolResult result,
) async {
  final textBuf = StringBuffer();
  MediaAttachment? firstMedia;

  for (final c in result.content) {
    if (c is TextContent) {
      if (textBuf.isNotEmpty) textBuf.write('\n');
      textBuf.write(c.text);
    } else if (c is ImageContent) {
      firstMedia ??= await _materializeMedia(
        base64Decode(c.data),
        mime: c.mimeType,
        kind: MediaType.image,
        prefix: 'mcp_img',
      );
    } else if (c is AudioContent) {
      firstMedia ??= await _materializeMedia(
        base64Decode(c.data),
        mime: c.mimeType,
        kind: MediaType.audio,
        prefix: 'mcp_audio',
      );
    } else {
      // EmbeddedResource / ResourceLink / UnknownContent
      if (textBuf.isNotEmpty) textBuf.write('\n');
      try {
        textBuf.write(jsonEncode(c.toJson()));
      } catch (_) {
        textBuf.write('[unrenderable ${c.runtimeType}]');
      }
    }
  }

  var content = textBuf.toString();
  if (content.isEmpty) {
    content = jsonEncode(result.toJson());
  }

  return ToolResult(
    toolCallId: toolCallId,
    content: content,
    isError: result.isError,
    generatedMedia: firstMedia,
  );
}

Future<MediaAttachment> _materializeMedia(
  List<int> bytes, {
  required String mime,
  required MediaType kind,
  required String prefix,
}) async {
  final ext = _extFromMime(mime);
  final ts = DateTime.now().millisecondsSinceEpoch;
  final fileName = '${prefix}_$ts$ext';
  return MediaLibrary.instance.importBytes(bytes, fileName, forceType: kind);
}

String _extFromMime(String mime) {
  final lower = mime.toLowerCase();
  if (lower.contains('png')) return '.png';
  if (lower.contains('jpeg') || lower.contains('jpg')) return '.jpg';
  if (lower.contains('webp')) return '.webp';
  if (lower.contains('gif')) return '.gif';
  if (lower.contains('wav')) return '.wav';
  if (lower.contains('mpeg') || lower.contains('mp3')) return '.mp3';
  if (lower.contains('ogg')) return '.ogg';
  if (lower.contains('flac')) return '.flac';
  return '';
}
