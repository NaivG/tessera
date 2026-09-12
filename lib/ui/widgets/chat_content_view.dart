import 'package:flutter/material.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tessera/l10n/app_localizations.dart';
import '../../core/core.dart';
import '../../providers/providers.dart';
import 'composer.dart';
import 'ask_user_card.dart';
import 'flat_message.dart';
import 'generated_image_bubble.dart';
import 'plan_block.dart';
import 'processing_block.dart';
import 'read_only_banner.dart';
import 'sub_agent_card.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';

/// 聊天内容视图 — 消息列表 + 输入栏
class ChatContentView extends ConsumerStatefulWidget {
  final void Function(SendPayload payload) onSend;
  final void Function(Message msg)? onModify;
  final void Function()? onRegenerate;
  final void Function(Message msg)? onShare;

  const ChatContentView({
    super.key,
    required this.onSend,
    this.onModify,
    this.onRegenerate,
    this.onShare,
  });

  @override
  ConsumerState<ChatContentView> createState() => _ChatContentViewState();
}

class _ChatContentViewState extends ConsumerState<ChatContentView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = ref.watch(chatProvider);
    final notifier = ref.read(chatProvider.notifier);
    final userAvatarPath = ref.watch(settingsProvider).userAvatarPath;

    // 有新消息时滚动到底部
    if (data.messages.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }

    return Column(
      children: [
        // 只读模式条幅 — 用户切走到非运行对话时显示
        const ReadOnlyBanner(),
        Expanded(
          child: data.displayMessages.isEmpty
              ? _buildWelcomeView(theme)
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: data.displayMessages.length,
                  itemBuilder: (context, index) {
                    final msg = data.displayMessages[index];

                    // Plan 消息
                    if (msg.metadata?['type'] == 'plan') {
                      final steps = (msg.metadata!['steps'] as List<dynamic>?)
                              ?.map((e) => Map<String, dynamic>.from(e as Map))
                              .toList() ??
                          [];
                      return PlanBlock(steps: steps);
                    }

                    // 子 Agent 卡片消息
                    if (msg.metadata?['type'] == 'sub_agent') {
                      return SubAgentCard(
                        sessionId: msg.metadata!['sessionId'] as String? ?? '',
                        task: msg.metadata!['task'] as String? ?? '',
                        status: msg.metadata!['status'] as String? ?? 'running',
                        summary: msg.metadata!['summary'] as String?,
                        onJumpToSession: (id) =>
                            ref.read(chatProvider.notifier).switchSession(id),
                      );
                    }

                    // ask_user 内联卡片
                    if (msg.metadata?['type'] == 'ask_user') {
                      return AskUserCard(key: ValueKey(msg.id), message: msg);
                    }

                    // 生成图片消息 — 走专门气泡
                    // pendingImageGeneration=true: 4 阶段动画
                    // generatedImageLibraryId set: 大图 + 工具栏 + 详情
                    if (msg.metadata?['type'] == 'generated_image' &&
                        (msg.metadata?['pendingImageGeneration'] == true ||
                            msg.metadata?['generatedImageLibraryId'] != null)) {
                      final convId = data.conversation?.id;
                      return GeneratedImageBubble(
                        key: ValueKey(msg.id),
                        message: msg,
                        onRegenerate: (convId == null ||
                                msg.metadata?['generatedImageLibraryId'] == null)
                            ? null
                            : () => ref
                                .read(chatProvider.notifier)
                                .regenerateGeneratedImage(convId, msg.id),
                      );
                    }

                    // 普通消息
                    return FlatMessage(
                      key: ValueKey(msg.id),
                      message: msg,
                      userAvatarPath: userAvatarPath,
                      contentStream: msg.status == MessageStatus.streaming
                          ? notifier.getContentStream(msg.id)
                          : null,
                      thinkingStream: msg.status == MessageStatus.streaming
                          ? notifier.getThinkingStream(msg.id)
                          : null,
                      onModify: msg.role == MessageRole.user
                          ? () => widget.onModify?.call(msg)
                          : null,
                      onRegenerate: msg.role == MessageRole.assistant
                          ? widget.onRegenerate
                          : null,
                      onShare: () => widget.onShare?.call(msg),
                    );
                  },
                ),
        ),
        // 预处理指示器
        if (data.isPreprocessing)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ProcessingBlock(
              icon: Icons.analytics,
              inProgressTitle: data.preprocessingTitle,
              completedTitle: '',
              isProcessing: true,
              content: data.preprocessingText,
              contentStream: notifier.preprocessingStream,
              collapsible: false,
              initiallyExpanded: true,
            ),
          ),
        // 输入栏 — 仅当 displayed 对话就是 running 对话时可输入
        // (新草稿 + 无 running 也可输入;只读视图禁用)
        Composer(
          enabled: data.runningConversationId == null
              ? !data.isPreprocessing
              : data.isDisplayedRunning && !data.isPreprocessing,
          isSending: data.runningConversationId != null,
          onSend: widget.onSend,
        ),
      ],
    );
  }

  Widget _buildWelcomeView(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = theme.colorScheme;
    final descriptions = <String>[
      l10n.chatWelcomeDesc1,
      l10n.chatWelcomeDesc2,
      l10n.chatWelcomeDesc3,
      l10n.chatWelcomeDesc4,
    ];
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TesseraSpace.s6,
          vertical: TesseraSpace.s12,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tessera',
              style: TesseraTypography.displayLg(color: scheme.primary),
            ),
            const SizedBox(height: TesseraSpace.s4),
            SizedBox(
              width: MediaQuery.of(context).size.width * 0.8,
              child: AnimatedTextKit(
                animatedTexts: descriptions.map(
                  (desc) => TypewriterAnimatedText(
                    desc,
                    textStyle: TesseraTypography.displayLg(
                      color: scheme.onSurfaceVariant,
                    ),
                    speed: const Duration(milliseconds: 100),
                  ),
                ).toList(),
                isRepeatingAnimation: true,
                pause: const Duration(milliseconds: 2500),
                displayFullTextOnTap: true,
              ),
            ),
            const SizedBox(height: TesseraSpace.s16),
          ],
        ),
      ),
    );
  }
}
