// =============================================================================
// ChatPage · Tessera v1
//
// 独立聊天路由页面（不含侧边栏）。结构遵循 docs/zh/design-system.md §5.2：
//   - MinimalTopBar 显示对话标题 + 新对话 + 更多
//   - 消息流居中 maxWidth: 720
//   - 用户与助手无气泡 (FlatMessage)
//   - 底部 Composer 输入
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../providers/chat_provider.dart';
import '../../providers/settings_provider.dart';
import '../theme/tokens.dart';
import '../widgets/chat_content_view.dart';
import '../widgets/composer.dart';
import '../widgets/minimal_top_bar.dart';

/// 聊天页面 — 独立路由模式（不含侧边栏）
class ChatPage extends ConsumerStatefulWidget {
  final LlmConfig? config;
  final String? systemPrompt;

  const ChatPage({
    super.key,
    this.config,
    this.systemPrompt,
  });

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  @override
  void initState() {
    super.initState();
    final chat = ref.read(chatProvider.notifier);
    chat.configureCapabilities(ref.read(settingsProvider));
    chat.init();
  }

  void _handleSend(SendPayload payload) {
    final config = widget.config ??
        ref.read(settingsProvider.notifier).buildMainLlmConfig();
    if (config == null) return;

    ref.read(chatProvider.notifier).sendMessage(
      payload.text,
      attachments: payload.attachments,
      streamEnabled: ref.read(settingsProvider).streamEnabled,
      config: config,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatProvider);
    final scheme = Theme.of(context).colorScheme;
    final title = state.conversation?.title ?? 'Chat';

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            MinimalTopBar(
              title: title,
              showBackButton: true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.add, size: 20),
                  tooltip: '新对话',
                  onPressed: () =>
                      ref.read(chatProvider.notifier).enterDraft(),
                ),
                IconButton(
                  icon: const Icon(Icons.more_horiz, size: 20),
                  tooltip: '更多',
                  onPressed: () => _showMore(context),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: TesseraContainer.chatMaxWidth,
                  ),
                  child: ChatContentView(onSend: _handleSend),
                ),
              ),
            ),
            const SizedBox(height: TesseraSpace.s2),
          ],
        ),
      ),
    );
  }

  void _showMore(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => const SizedBox.shrink(),
    );
  }
}
