import 'dart:io';
import 'dart:typed_data';

import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';

import 'package:tessera/l10n/app_localizations.dart';

import '../../core/core.dart';
import '../../services/media_library.dart';

/// 生成图片气泡
///
/// 当 assistant 消息的 metadata.type == 'generated_image' 时由
/// ChatContentView 路由到这里。展示最近一次的生成结果（pointer 由
/// metadata.generatedImageLibraryId 指定）；历史生成保留在
/// message.mediaAttachments 列表中。
///
/// 阶段：
/// 1. generating — 助手消息正在调用 image_generate，气泡显示方形动画占位
/// 2. error      — 生成失败
/// 3. ready      — 展示图片 + 工具栏 + 可折叠详情
/// 4. regenerating — 同一消息触发"再生成"时短暂回到阶段 1
class GeneratedImageBubble extends StatefulWidget {
  final Message message;
  final VoidCallback? onRegenerate;

  const GeneratedImageBubble({
    super.key,
    required this.message,
    this.onRegenerate,
  });

  @override
  State<GeneratedImageBubble> createState() => _GeneratedImageBubbleState();
}

class _GeneratedImageBubbleState extends State<GeneratedImageBubble> {
  bool _detailsExpanded = false;
  bool _saving = false;

  Message get _msg => widget.message;

  Map<String, dynamic>? get _generated =>
      _msg.metadata?['generatedImage'] as Map<String, dynamic>?;

  String? get _currentLibraryId =>
      _msg.metadata?['generatedImageLibraryId'] as String?;

  String? get _filePath {
    final id = _currentLibraryId;
    if (id == null) return null;
    return MediaLibrary.instance.filePathFor(id);
  }

  /// 生成中 / 再生成中 ——
  ///
  /// 注意：assistant 消息进入 tool-call 阶段后 status 已被 _finishStreaming
  /// 置为 `completed`；这里必须额外看 `pendingImageGeneration` /
  /// `regenerating` 两个 metadata 标志，否则生成中气泡会被路由回
  /// `SizedBox.shrink` 而不可见。
  bool get _isGenerating =>
      _msg.status == MessageStatus.streaming ||
      _msg.status == MessageStatus.pending ||
      (_msg.metadata?['pendingImageGeneration'] == true) ||
      (_msg.metadata?['regenerating'] == true);

  String? get _errorMessage {
    final regenErr = _msg.metadata?['regenerateError'] as String?;
    if (regenErr != null) return regenErr;
    if (_msg.status == MessageStatus.error) {
      return _msg.errorMessage ?? 'Image generation failed';
    }
    return null;
  }

  // ── 工具栏操作 ──

  Future<void> _copyPrompt() async {
    final l10n = AppLocalizations.of(context)!;
    final prompt = _generated?['prompt'] as String? ??
        _generated?['originalPrompt'] as String? ??
        '';
    if (prompt.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: prompt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.genImageBubblePromptCopied)),
    );
  }

  Future<void> _saveToGallery() async {
    final l10n = AppLocalizations.of(context)!;
    final path = _filePath;
    if (path == null) return;
    setState(() => _saving = true);
    try {
      final bytes = await File(path).readAsBytes();
      final baseName = path.split(Platform.pathSeparator).last
          .replaceAll(RegExp(r'\.png$'), '');
      await Gal.putImageBytes(
        Uint8List.fromList(bytes),
        album: 'Tessera',
        name: baseName,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.genImageBubbleSavedToGallery)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.genImageBubbleSaveFailed(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showFullScreen() {
    final path = _filePath;
    if (path == null) return;
    final l10n = AppLocalizations.of(context)!;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(
              l10n.genImageBubbleFullscreen,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5.0,
              child: Image.file(File(path)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    // 生成中 / 再生成中 — 显示方形动画占位
    if (_isGenerating) {
      return _BubbleShell(
        child: _GeneratingIndicator(theme: theme),
      );
    }

    // 错误且无已生成图片
    final err = _errorMessage;
    if (err != null && _filePath == null) {
      return _BubbleShell(
        child: _ErrorState(theme: theme, message: err),
      );
    }

    // 无图片文件 — 不应出现，展示缩减态
    if (_filePath == null) {
      return const SizedBox.shrink();
    }

    // ready — 展示图片 + 工具栏 + 详情（仅在非生成/再生阶段显示）
    return _BubbleShell(
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 头部
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.genImageBubbleGenerated,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 大图
            GestureDetector(
              onTap: _showFullScreen,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                constraints: const BoxConstraints(maxHeight: 480),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.file(
                  File(_filePath!),
                  fit: BoxFit.contain,
                  width: double.infinity,
                  errorBuilder: (_, _, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.broken_image,
                            color: theme.colorScheme.outline,
                            size: 48,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _filePath!,
                            style: theme.textTheme.labelSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // 工具栏（仅 ready 阶段显示）
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: l10n.genImageBubbleCopyPrompt,
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: _copyPrompt,
                  ),
                  IconButton(
                    tooltip: l10n.genImageBubbleSaveGallery,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download, size: 20),
                    onPressed: _saving ? null : _saveToGallery,
                  ),
                  IconButton(
                    tooltip: l10n.genImageBubbleRegenerate,
                    icon: const Icon(Icons.refresh, size: 20),
                    onPressed: widget.onRegenerate,
                  ),
                ],
              ),
            ),

            // 详情（可折叠）
            if (_generated != null)
              Theme(
                // 去掉父级分割线
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(
                    l10n.genImageBubbleDetails,
                    style: theme.textTheme.bodySmall,
                  ),
                  initiallyExpanded: _detailsExpanded,
                  onExpansionChanged: (v) =>
                      setState(() => _detailsExpanded = v),
                  tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    _DetailTable(
                      theme: theme,
                      entries: _buildDetailsEntries(l10n),
                      prompt: _generated?['prompt'] as String? ??
                          _generated?['originalPrompt'] as String?,
                      promptLabel: l10n.genImageBubblePrompt,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<_DetailEntry> _buildDetailsEntries(AppLocalizations l10n) {
    final g = _generated;
    if (g == null) return const [];
    final entries = <_DetailEntry>[];

    void addIfPresent(String label, String key) {
      final v = g[key];
      if (v == null) return;
      final s = v.toString();
      if (s.isEmpty || s == 'null') return;
      entries.add(_DetailEntry(label, s));
    }

    addIfPresent(l10n.genImageBubbleModel, 'model');
    if (g['providerName'] != null) {
      addIfPresent('Provider', 'providerName');
    }
    addIfPresent(l10n.genImageBubbleSteps, 'steps');
    addIfPresent(l10n.genImageBubbleCfg, 'cfg_scale');
    addIfPresent(l10n.genImageBubbleSeed, 'seed');
    final w = g['width'];
    final h = g['height'];
    if (w != null && h != null) {
      entries.add(_DetailEntry(l10n.genImageBubbleSize, '$w × $h'));
    }
    return entries;
  }
}

class _DetailEntry {
  final String label;
  final String value;
  const _DetailEntry(this.label, this.value);
}

class _DetailTable extends StatelessWidget {
  final ThemeData theme;
  final List<_DetailEntry> entries;
  final String? prompt;
  final String promptLabel;

  const _DetailTable({
    required this.theme,
    required this.entries,
    required this.prompt,
    required this.promptLabel,
  });

  @override
  Widget build(BuildContext context) {
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (entries.isNotEmpty) ...[
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      e.label,
                      style: style?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    child: SelectableText(e.value, style: style),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
        ],
        if (prompt != null && prompt!.isNotEmpty) ...[
          Text(
            promptLabel,
            style: style?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          SelectableText(prompt!, style: style),
        ],
      ],
    );
  }
}

/// 与 ChatBubble 一致的宽度约束外壳 ——
/// 确保 GeneratedImageBubble 和普通气泡宽度行为一致（不占满整行）。
class _BubbleShell extends StatelessWidget {
  final Widget child;
  const _BubbleShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: child,
          ),
        ],
      ),
    );
  }
}

/// 方形动画占位符 — 在图片生成/再生成时显示。
///
/// 4 阶段动画文字让等待感大幅降低：
/// "正在准备画布" → "正在构图" → "正在添加细节" → "即将完成"
class _GeneratingIndicator extends StatelessWidget {
  final ThemeData theme;
  const _GeneratingIndicator({required this.theme});

  static const _phaseDurations = [
    Duration(milliseconds: 2200),
    Duration(milliseconds: 2800),
    Duration(milliseconds: 3500),
    Duration(milliseconds: 1800),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: AspectRatio(
        aspectRatio: 1.0, // 正方形
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 大号动画指示器
              SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  strokeWidth: 3.5,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              // 4 阶段动态文字
              Flexible(
                child: DefaultTextStyle(
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                  child: AnimatedTextKit(
                    repeatForever: true,
                    pause: const Duration(milliseconds: 0),
                    animatedTexts: [
                      FadeAnimatedText(
                        l10n.genImageBubblePhaseCanvas,
                        duration: _phaseDurations[0],
                      ),
                      FadeAnimatedText(
                        l10n.genImageBubblePhaseComposing,
                        duration: _phaseDurations[1],
                      ),
                      FadeAnimatedText(
                        l10n.genImageBubblePhaseDetails,
                        duration: _phaseDurations[2],
                      ),
                      FadeAnimatedText(
                        l10n.genImageBubblePhaseAlmostDone,
                        duration: _phaseDurations[3],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 错误态
class _ErrorState extends StatelessWidget {
  final ThemeData theme;
  final String message;
  const _ErrorState({required this.theme, required this.message});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.5)),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: theme.colorScheme.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${l10n.genImageBubbleError}: $message',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
