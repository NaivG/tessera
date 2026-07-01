// =============================================================================
// Composer · Tessera v1
//
// MessageInput 的重设计实现。
//   - 容器: surface-container 背景 / radius.lg 圆角 / 内 padding space.3
//   - 顶部分隔: 1px hairline
//   - 附件按钮: 纯文字「附件」+ 下拉菜单
//   - 发送按钮: 禁用态 primary @ 30%, 可发送时 primary, 发送中转 running state
//   - 全部 emoji (🎤 ➤ ➕) 移除, 改用 Material Icons
// =============================================================================

import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/core.dart';
import '../../providers/context_provider.dart';
import '../../services/media_library.dart';
import '../../services/speech_service.dart';
import 'package:tessera/l10n/app_localizations.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'hairline_divider.dart';

/// 发送参数 — 封装用户发送的内容
class SendPayload {
  final String text;
  final List<MediaAttachment> attachments;

  const SendPayload({this.text = '', this.attachments = const []});

  bool get isEmpty => text.trim().isEmpty && attachments.isEmpty;
  bool get hasAttachments => attachments.isNotEmpty;
}

/// 多模态消息输入栏 · 重设计
///
/// 布局（§3.5）：
/// ```
/// ┌────────────────────────────────────────────┐
/// │ [附件]   写消息……              [🎤] [➤]   │
/// └────────────────────────────────────────────┘
/// ```
class Composer extends ConsumerStatefulWidget {
  final bool enabled;
  final bool isSending;
  final ValueChanged<SendPayload> onSend;

  const Composer({super.key, this.enabled = true, this.isSending = false, required this.onSend});

  @override
  ConsumerState<Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<Composer> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _speechService = SpeechService();
  final _imagePicker = ImagePicker();
  final _mediaLibrary = MediaLibrary.instance;

  final List<MediaAttachment> _attachments = [];

  bool _isListening = false;
  bool _sttAvailable = false;
  StreamSubscription<String>? _sttSub;

  bool get _canSend =>
      _controller.text.trim().isNotEmpty || _attachments.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _checkStt();
  }

  Future<void> _checkStt() async {
    final available = await _speechService.isSttAvailable;
    if (mounted) setState(() => _sttAvailable = available);
  }

  void _onTextChanged() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    _sttSub?.cancel();
    _speechService.dispose();
    super.dispose();
  }

  // ── 发送 ──

  void _handleSend() {
    if (!_canSend || !widget.enabled) return;

    final payload = SendPayload(
      text: _controller.text.trim(),
      attachments: List<MediaAttachment>.from(_attachments),
    );
    _controller.clear();
    _attachments.clear();
    _focusNode.requestFocus();
    widget.onSend(payload);
  }

  // ── 语音输入 ──

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speechService.stopListening();
      _sttSub?.cancel();
      setState(() => _isListening = false);
      return;
    }

    setState(() => _isListening = true);

    final stream = _speechService.startListening();
    _sttSub = stream.listen(
      (recognizedWords) {
        if (recognizedWords.isNotEmpty) {
          final current = _controller.text;
          _controller.text = current + recognizedWords;
          _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: _controller.text.length),
          );
        }
      },
      onError: (_) => setState(() => _isListening = false),
      onDone: () => setState(() => _isListening = false),
    );
  }

  // ── 附件 ──

  Future<void> _showAttachmentMenu() async {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    await showModalBottomSheet<int>(
      context: context,
      backgroundColor: scheme.surface,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TesseraSpace.s2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetItem(
                  icon: Icons.image_outlined,
                  title: l10n.messageInputImage,
                  subtitle: l10n.messageInputImageSubtitle,
                  onTap: () => Navigator.pop(ctx, 1),
                ),
                _SheetItem(
                  icon: Icons.camera_alt_outlined,
                  title: l10n.messageInputCamera,
                  subtitle: l10n.messageInputCameraSubtitle,
                  onTap: () => Navigator.pop(ctx, 2),
                ),
                _SheetItem(
                  icon: Icons.attach_file_outlined,
                  title: l10n.messageInputFile,
                  subtitle: l10n.messageInputFileSubtitle,
                  onTap: () => Navigator.pop(ctx, 3),
                ),
              ],
            ),
          ),
        );
      },
    ).then((result) async {
      if (result == null) return;
      switch (result) {
        case 1:
          await _pickFromGallery();
          break;
        case 2:
          await _pickFromCamera();
          break;
        case 3:
          await _pickFile();
          break;
      }
    });
  }

  Future<void> _pickFromGallery() async {
    final List<XFile> images = await _imagePicker.pickMultiImage();
    for (final img in images) {
      await _addAttachment(img.path);
    }
  }

  Future<void> _pickFromCamera() async {
    final img = await _imagePicker.pickImage(source: ImageSource.camera);
    if (img != null) await _addAttachment(img.path);
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null || result.files.isEmpty) return;
    for (final file in result.files) {
      if (file.path != null) await _addAttachment(file.path!);
    }
  }

  Future<void> _addAttachment(String filePath) async {
    try {
      final attachment = await _mediaLibrary.importFile(filePath);
      setState(() => _attachments.add(attachment));
    } catch (e) {
      debugPrint("Error in adding attachment: $e");
    }
  }

  void _removeAttachment(int index) {
    setState(() {
      final att = _attachments.removeAt(index);
      _mediaLibrary.remove(att.libraryId);
    });
  }

  Color _tokenColor(double ratio, ColorScheme cs) {
    if (ratio < 0.5) return TesseraColors.successLight;
    if (ratio < 0.8) return cs.tertiary;
    return cs.error;
  }

  // ── UI ──

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokenState = ref.watch(contextTokenProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const HairlineDivider(),
        if (_attachments.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TesseraSpace.s4,
              TesseraSpace.s2,
              TesseraSpace.s4,
              TesseraSpace.s2,
            ),
            child: _buildAttachmentBar(),
          ),
        if (tokenState.currentTokens > 0)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TesseraSpace.s4,
              vertical: TesseraSpace.s1,
            ),
            child: _buildTokenIndicator(tokenState, scheme),
          ),
        Padding(
          padding: EdgeInsets.only(
            left: TesseraSpace.s4,
            right: TesseraSpace.s4,
            top: TesseraSpace.s2,
            bottom: TesseraSpace.s2 + MediaQuery.of(context).padding.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: TesseraSpace.s3,
              vertical: TesseraSpace.s2,
            ),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(TesseraRadius.lg),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.attach_file, size: 20),
                  color: scheme.onSurfaceVariant,
                  tooltip: '附件',
                  onPressed: _showAttachmentMenu,
                  splashRadius: 20,
                ),
                const SizedBox(width: TesseraSpace.s2),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.newline,
                    style: TesseraTypography.bodyLg(color: scheme.onSurface),
                    decoration: InputDecoration(
                      hintText: '写消息……',
                      hintStyle: TesseraTypography.bodyLg(
                        color: scheme.onSurfaceVariant,
                      ),
                      border: InputBorder.none,
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: TesseraSpace.s1,
                        vertical: TesseraSpace.s3,
                      ),
                    ),
                    onSubmitted: (_) => _handleSend(),
                  ),
                ),
                if (_sttAvailable)
                  IconButton(
                    icon: Icon(_isListening ? Icons.mic : Icons.mic_none, size: 20),
                    color: _isListening ? scheme.error : scheme.onSurfaceVariant,
                    tooltip: _isListening ? '停止录音' : '语音输入',
                    onPressed: _toggleListening,
                    splashRadius: 20,
                  ),
                _SendButton(
                  isSending: widget.isSending,
                  canSend: _canSend,
                  enabled: widget.enabled,
                  onPressed: _handleSend,
                  scheme: scheme,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTokenIndicator(ContextTokenState tokenState, ColorScheme scheme) {
    final color = _tokenColor(tokenState.usageRatio, scheme);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (tokenState.isCompressing)
          Padding(
            padding: const EdgeInsets.only(right: TesseraSpace.s1),
            child: SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            ),
          ),
        if (tokenState.compressionNotice != null && !tokenState.isCompressing)
          Padding(
            padding: const EdgeInsets.only(right: TesseraSpace.s1),
            child: Text(
              tokenState.compressionNotice!,
              style: TesseraTypography.bodySm(color: color),
            ),
          ),
        if (tokenState.systemPromptTruncated)
          Padding(
            padding: const EdgeInsets.only(right: TesseraSpace.s1),
            child: Icon(Icons.warning_amber_rounded, size: 14, color: color),
          ),
        Text(
          tokenState.displayText,
          style: TesseraTypography.bodySm(color: color),
        ),
      ],
    );
  }

  Widget _buildAttachmentBar() {
    return SizedBox(
      height: 68,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _attachments.length,
        separatorBuilder: (_, _) => const SizedBox(width: TesseraSpace.s2),
        itemBuilder: (context, index) {
          final att = _attachments[index];
          return _AttachmentChip(
            attachment: att,
            onRemove: () => _removeAttachment(index),
          );
        },
      ),
    );
  }
}

// ── 私有 widget: 发送按钮 (状态三态) ──

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.isSending,
    required this.canSend,
    required this.enabled,
    required this.onPressed,
    required this.scheme,
  });

  final bool isSending;
  final bool canSend;
  final bool enabled;
  final VoidCallback onPressed;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    // 三态优先级: isSending > canPress > 禁用/空输入
    //   isSending=true → spinner, surfaceContainerHigh 背景
    //   enabled && canSend → 箭头, primary 背景
    //   其他（禁用 or 空输入）→ 箭头, primary @ 30% 背景
    final canPress = enabled && canSend;

    Color bg;
    Color fg;
    Widget child;

    if (isSending) {
      bg = scheme.surfaceContainerHigh;
      fg = scheme.onSurfaceVariant;
      child = const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (canPress) {
      bg = scheme.primary;
      fg = scheme.onPrimary;
      child = Icon(Icons.arrow_upward_rounded, size: 24, color: fg);
    } else {
      bg = scheme.primary.withValues(alpha: 0.3);
      fg = scheme.onPrimary.withValues(alpha: 0.6);
      child = Icon(Icons.arrow_upward_rounded, size: 24, color: fg);
    }

    return Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: canPress && !isSending ? onPressed : null,
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(child: child),
        ),
      ),
    );
  }
}

// ── 私有 widget: 附件 chip ──

class _AttachmentChip extends StatelessWidget {
  const _AttachmentChip({required this.attachment, required this.onRemove});
  final MediaAttachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lib = MediaLibrary.instance;
    final filePath = lib.filePathFor(attachment.libraryId);

    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(TesseraRadius.sm),
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                border: Border.all(color: scheme.outlineVariant, width: 0.5),
                borderRadius: BorderRadius.circular(TesseraRadius.sm),
              ),
              child: _buildThumb(lib, filePath, scheme),
            ),
          ),
          Positioned(
            top: -5,
            right: -5,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.outlineVariant, width: 0.5),
                ),
                child: Icon(Icons.close, size: 12, color: scheme.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumb(MediaLibrary lib, String? filePath, ColorScheme scheme) {
    if (attachment.isImage && filePath != null) {
      return Image.file(
        File(filePath),
        fit: BoxFit.cover,
        width: 58,
        height: 58,
        errorBuilder: (_, _, _) =>
            Icon(Icons.broken_image, size: 24, color: scheme.outline),
      );
    }
    if (attachment.isVideo) {
      return Center(child: Icon(Icons.play_circle_fill, size: 28, color: scheme.tertiary));
    }
    if (attachment.isAudio) {
      return Center(child: Icon(Icons.audio_file, size: 28, color: scheme.secondary));
    }
    return Center(child: Icon(Icons.insert_drive_file, size: 28, color: scheme.outline));
  }
}

// ── 私有 widget: 底部 sheet item ──

class _SheetItem extends StatelessWidget {
  const _SheetItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      hoverColor: scheme.surfaceContainer,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TesseraSpace.s4,
          vertical: TesseraSpace.s3,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: TesseraSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TesseraTypography.titleSm(color: scheme.onSurface)),
                  const SizedBox(height: TesseraSpace.s1 / 2),
                  Text(subtitle, style: TesseraTypography.bodyMd(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
