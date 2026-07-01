// =============================================================================
// FlatMessage · Tessera v1
//
// ChatBubble 的重设计实现。
//   ┌─────────────────────────────────┐
//   │ 头像                            │
//   │ 用户名 · 12:34                   │
//   │ 消息正文, 最宽 80% 屏宽……         │
//   │ [thinking 折叠] / [tool call]    │
//   │ [附件缩略图]                      │
//   └─────────────────────────────────┘
//
// 规则：
//   - **没有气泡**, 靠头像位置区分方向(左=助手, 右=用户)
//   - 容器无背景 / 无边框
//   - 头像 radius.pill, 32×32
//   - 消息间距 space.4 (16px)
//   - 代码块、表格、引用块沿用 flutter_streaming_text_markdown 自带样式
// =============================================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:flutter_streaming_text_markdown/flutter_streaming_text_markdown.dart';

import '../../core/core.dart';
import '../../services/media_library.dart';
import 'package:tessera/l10n/app_localizations.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'processing_block.dart';

/// 聊天气泡组件 —— 极简 Apple Messages 风格（无气泡，靠头像对齐）。
class FlatMessage extends StatelessWidget {
  final Message message;
  final Stream<String>? contentStream;
  final Stream<String>? thinkingStream;
  final void Function()? onModify;
  final void Function()? onRegenerate;
  final void Function()? onShare;
  final String? userAvatarPath;

  const FlatMessage({
    super.key,
    required this.message,
    this.contentStream,
    this.thinkingStream,
    this.onModify,
    this.onRegenerate,
    this.onShare,
    this.userAvatarPath,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUser = message.role == MessageRole.user;
    final isStreaming = message.status == MessageStatus.streaming;
    final hasContent = message.content.isNotEmpty;

    final messageBody = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TesseraSpace.s4,
        vertical: TesseraSpace.s1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 思考过程（仅 assistant 消息）
          if (message.role == MessageRole.assistant &&
              (message.thinking != null && message.thinking!.isNotEmpty ||
                  thinkingStream != null))
            ProcessingBlock(
              icon: Icons.psychology,
              inProgressTitle: AppLocalizations.of(context)!.bubbleThinking,
              completedTitle: AppLocalizations.of(context)!.bubbleThought,
              isProcessing: isStreaming,
              content: message.thinking,
              contentStream: thinkingStream,
            ),
          // 媒体附件封面
          if (message.mediaAttachments != null && message.mediaAttachments!.isNotEmpty)
            const SizedBox(height: TesseraSpace.s2),
          if (message.mediaAttachments != null && message.mediaAttachments!.isNotEmpty)
            _MediaCoverGrid(attachments: message.mediaAttachments!),
          // 消息内容
          if (isStreaming && contentStream != null)
            StreamingTextMarkdown(
              stream: contentStream!,
              text: hasContent ? message.content : '',
              isLoading: !hasContent,
              markdownEnabled: true,
              latexEnabled: true,
              trailingFadeEnabled: true,
              styleSheet: TesseraTypography.bodyLg(color: scheme.onSurface),
            )
          else if (hasContent)
            StreamingTextMarkdown.instant(
              text: message.content,
              markdownEnabled: true,
              latexEnabled: true,
              styleSheet: TesseraTypography.bodyLg(color: scheme.onSurface),
            ),
          // 工具调用
          if (message.toolCalls != null && message.toolCalls!.isNotEmpty) ...[
            const SizedBox(height: TesseraSpace.s2),
            ...message.toolCalls!.map((tc) {
              final argsText = _formatToolArguments(context, tc.arguments);
              final resultText = message.toolResults?[tc.id];
              final content = resultText != null
                  ? '$argsText\n\n── 结果 ──\n$resultText'
                  : argsText;
              return ProcessingBlock(
                icon: Icons.terminal,
                inProgressTitle: AppLocalizations.of(context)!.bubbleToolCall,
                completedTitle: tc.name,
                isProcessing: false,
                content: content,
                initiallyExpanded: resultText != null,
              );
            }),
          ],
          // 错误信息
          if (message.status == MessageStatus.error && message.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: TesseraSpace.s1),
              child: Text(
                message.errorMessage!,
                style: TesseraTypography.bodyMd(color: scheme.error),
              ),
            ),
          // 等待中动画
          if (isStreaming && !hasContent && contentStream == null)
            Padding(
              padding: const EdgeInsets.only(top: TesseraSpace.s1),
              child: _LoadingDots(color: scheme.primary),
            ),
        ],
      ),
    );

    final timeLabel = _formatTime(message.timestamp);

    final bubble = Padding(
      padding: const EdgeInsets.symmetric(vertical: TesseraSpace.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        textDirection: isUser ? TextDirection.rtl : TextDirection.ltr,
        children: [
          // 头像
          _buildAvatar(isUser, scheme),
          const SizedBox(width: TesseraSpace.s3),
          // 内容
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: TesseraSpace.s4),
                  child: Row(
                    children: [
                      Text(
                        isUser ? '我' : '助手',
                        style: TesseraTypography.bodySm(color: scheme.onSurface),
                      ),
                      if (timeLabel != null) ...[
                        const SizedBox(width: TesseraSpace.s2),
                        Text('·', style: TesseraTypography.bodySm(color: scheme.outline)),
                        const SizedBox(width: TesseraSpace.s2),
                        Text(
                          timeLabel,
                          style: TesseraTypography.bodySm(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: TesseraSpace.s1),
                messageBody,
              ],
            ),
          ),
        ],
      ),
    );

    if (message.status == MessageStatus.completed && message.content.isNotEmpty) {
      return ContextMenuRegion(
        contextMenu: _buildContextMenu(context, isUser),
        child: bubble,
      );
    }
    return bubble;
  }

  // -------- helpers --------

  static String? _formatTime(DateTime? t) {
    if (t == null) return null;
    final dt = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}';
  }

  ContextMenu _buildContextMenu(BuildContext context, bool isUser) {
    final l10n = AppLocalizations.of(context)!;
    final entries = <ContextMenuEntry>[
      MenuItem.submenu(
        label: Text(l10n.bubbleCopy),
        icon: const Icon(Icons.copy),
        items: [
          MenuItem(
            label: Text(l10n.bubbleCopyMarkdown),
            icon: const Icon(Icons.code),
            onSelected: (_) => _copyContent(),
          ),
          MenuItem(
            label: Text(l10n.bubbleCopyPlainText),
            icon: const Icon(Icons.text_fields),
            onSelected: (_) => _copyPlainText(),
          ),
        ],
      ),
    ];
    if (isUser && onModify != null) {
      entries.add(MenuItem(
        label: Text(l10n.bubbleModify),
        icon: const Icon(Icons.edit),
        onSelected: (_) => onModify?.call(),
      ));
    }
    if (!isUser && onRegenerate != null) {
      entries.add(MenuItem(
        label: Text(l10n.bubbleRegenerate),
        icon: const Icon(Icons.refresh),
        onSelected: (_) => onRegenerate?.call(),
      ));
    }
    if (onShare != null) {
      entries.add(MenuItem(
        label: Text(l10n.bubbleShare),
        icon: const Icon(Icons.share),
        onSelected: (_) => onShare?.call(),
      ));
    }
    return ContextMenu(entries: entries);
  }

  void _copyContent() {
    Clipboard.setData(ClipboardData(text: message.content));
  }

  void _copyPlainText() {
    String plain = message.content;
    plain = plain.replaceAll(RegExp(r'```[\s\S]*?```'), '');
    plain = plain.replaceAll(RegExp(r'`([^`]+)`'), r'$1');
    plain = plain.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1');
    plain = plain.replaceAll(RegExp(r'\*([^*]+)\*'), r'$1');
    plain = plain.replaceAll(RegExp(r'\[([^\]]*)\]\([^)]*\)'), r'$1');
    plain = plain.replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '');
    plain = plain.replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '');
    Clipboard.setData(ClipboardData(text: plain.trim()));
  }

  Widget _buildAvatar(bool isUser, ColorScheme scheme) {
    if (isUser && userAvatarPath != null && userAvatarPath!.isNotEmpty) {
      final file = File(userAvatarPath!);
      if (file.existsSync()) {
        return ClipOval(
          child: Image.file(
            file,
            width: 32,
            height: 32,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _defaultAvatar(isUser, scheme),
          ),
        );
      }
    }
    return _defaultAvatar(isUser, scheme);
  }

  Widget _defaultAvatar(bool isUser, ColorScheme scheme) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.outlineVariant, width: 0.5),
      ),
      child: Icon(
        isUser ? Icons.person_outline : Icons.smart_toy_outlined,
        size: 18,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}

String _formatToolArguments(BuildContext context, Map<String, dynamic> args) {
  if (args.isEmpty) return AppLocalizations.of(context)!.bubbleNoArgs;
  final buf = StringBuffer();
  for (final entry in args.entries) {
    buf.writeln('${entry.key}: ${entry.value}');
  }
  return buf.toString().trimRight();
}

/// 媒体封面网格
class _MediaCoverGrid extends StatelessWidget {
  final List<MediaAttachment> attachments;
  const _MediaCoverGrid({required this.attachments});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lib = MediaLibrary.instance;
    return Padding(
      padding: const EdgeInsets.only(bottom: TesseraSpace.s1),
      child: Wrap(
        spacing: TesseraSpace.s2,
        runSpacing: TesseraSpace.s2,
        children: attachments.map((att) {
          final filePath = lib.filePathFor(att.libraryId);
          return _buildCover(context, att, filePath, scheme);
        }).toList(),
      ),
    );
  }

  Widget _buildCover(
    BuildContext context,
    MediaAttachment att,
    String? filePath,
    ColorScheme scheme,
  ) {
    switch (att.type) {
      case MediaType.image:
        return _ImageCover(attachment: att, filePath: filePath);
      case MediaType.video:
        return _VideoCover(attachment: att);
      case MediaType.audio:
        return _AudioCover(attachment: att);
      case MediaType.file:
        return _FileCover(attachment: att);
    }
  }
}

class _ImageCover extends StatelessWidget {
  final MediaAttachment attachment;
  final String? filePath;
  const _ImageCover({required this.attachment, this.filePath});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () => _showFullScreen(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TesseraRadius.md),
        child: Container(
          width: 160,
          height: 120,
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(TesseraRadius.md),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (filePath != null)
                Image.file(
                  File(filePath!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      Icon(Icons.image, size: 40, color: scheme.outline),
                )
              else
                Icon(Icons.image, size: 40, color: scheme.outline),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TesseraSpace.s2,
                    vertical: TesseraSpace.s1 / 2,
                  ),
                  color: Colors.black54,
                  child: Text(
                    attachment.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TesseraTypography.bodySm(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullScreen(BuildContext context) {
    if (filePath == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: InteractiveViewer(child: Image.file(File(filePath!))),
          ),
        ),
      ),
    );
  }
}

class _VideoCover extends StatelessWidget {
  final MediaAttachment attachment;
  const _VideoCover({required this.attachment});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 160,
      height: 120,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(TesseraRadius.md),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.play_circle_fill, size: 40, color: scheme.primary),
          const SizedBox(height: TesseraSpace.s1),
          Text(
            attachment.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TesseraTypography.bodySm(color: scheme.onSurface),
          ),
          if (attachment.fileSizeLabel != null)
            Text(
              attachment.fileSizeLabel!,
              style: TesseraTypography.bodySm(color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

class _AudioCover extends StatelessWidget {
  final MediaAttachment attachment;
  const _AudioCover({required this.attachment});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 200,
      height: 56,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(TesseraRadius.md),
      ),
      child: Row(
        children: [
          const SizedBox(width: TesseraSpace.s3),
          Icon(Icons.audio_file, size: 28, color: scheme.secondary),
          const SizedBox(width: TesseraSpace.s2),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TesseraTypography.bodyMd(color: scheme.onSurface),
                ),
                if (attachment.fileSizeLabel != null)
                  Text(
                    attachment.fileSizeLabel!,
                    style: TesseraTypography.bodySm(color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: TesseraSpace.s3),
        ],
      ),
    );
  }
}

class _FileCover extends StatelessWidget {
  final MediaAttachment attachment;
  const _FileCover({required this.attachment});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 200,
      height: 56,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(TesseraRadius.md),
      ),
      child: Row(
        children: [
          const SizedBox(width: TesseraSpace.s3),
          Icon(Icons.insert_drive_file, size: 28, color: scheme.outline),
          const SizedBox(width: TesseraSpace.s2),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TesseraTypography.bodyMd(color: scheme.onSurface),
                ),
                if (attachment.fileSizeLabel != null)
                  Text(
                    attachment.fileSizeLabel!,
                    style: TesseraTypography.bodySm(color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: TesseraSpace.s3),
        ],
      ),
    );
  }
}

/// 等待动画点 —— 三点呼吸
class _LoadingDots extends StatefulWidget {
  final Color color;
  const _LoadingDots({required this.color});

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 16,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (index) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (_, child) {
              final delay = index * 0.2;
              final t = (_controller.value - delay).clamp(0.0, 1.0);
              final opacity = (t < 0.5 ? t * 2 : 2 - t * 2).clamp(0.0, 1.0);
              return Opacity(opacity: opacity, child: child);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
