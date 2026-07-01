// =============================================================================
// MainPage · Tessera v1
//
// 响应式: SideRail (>=1024dp) / Drawer (<1024dp) + 聊天区域。
// 结构遵循 docs/zh/design-system.md §5.1:
//   - 移动 (< 1024dp): TopBar 56dp + Drawer 280dp
//   - 桌面 (>= 1024dp): SideRail 永久显示 + TopBar 64dp
//   - 消息流居中 max 720
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:tessera/l10n/app_localizations.dart';

import '../../models/conversation.dart';
import '../../models/message.dart';
import '../../providers/providers.dart';
import '../../services/conversation_service.dart';
import '../theme/tokens.dart';
import '../widgets/chat_content_view.dart';
import '../widgets/composer.dart';
import '../widgets/conversation_menu.dart';
import '../widgets/hairline_divider.dart';
import '../widgets/minimal_top_bar.dart';
import '../widgets/sidebar.dart';

/// 主页面 — 响应式侧边栏 + 聊天区域
class MainPage extends ConsumerStatefulWidget {
  const MainPage({super.key});

  @override
  ConsumerState<MainPage> createState() => _MainPageState();
}

class _MainPageState extends ConsumerState<MainPage> {
  final ConversationService _convService = ConversationService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  bool _loading = true;

  @override
  void initState() {
    super.initState();

    final chat = ref.read(chatProvider.notifier);
    final settings = ref.read(settingsProvider);
    chat.configureCapabilities(settings);
    chat.init();

    _loadConversations();
  }

  Future<void> _loadConversations() async {
    setState(() => _loading = true);
    try {
      await ref.read(conversationListProvider.notifier).refresh();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String? get _activeConversationId {
    final conv = ref.read(chatProvider).conversation;
    return conv?.id;
  }

  // ── 对话操作 ──

  void _selectConversation(Conversation conv) async {
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      Navigator.of(context).pop();
    }
    final notifier = ref.read(chatProvider.notifier);
    notifier.configureCapabilities(ref.read(settingsProvider));
    await notifier.setDisplayedConversation(conv.id);
  }

  void _newConversation() {
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      Navigator.of(context).pop();
    }
    ref.read(chatProvider.notifier).enterDraft();
  }

  Future<void> _deleteConversation(String id) async {
    final chatState = ref.read(chatProvider);
    if (chatState.runningConversationId == id) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.deleteRunningConversationBlocked)),
        );
      }
      return;
    }
    await _convService.deleteConversation(id);
    ref.read(conversationListProvider.notifier).remove(id);
    ref.read(chatProvider.notifier).removeConversation(id);
    if (_activeConversationId == id) {
      ref.read(chatProvider.notifier).enterDraft();
    }
  }

  Future<void> _renameConversation(String id, String newTitle) async {
    await _convService.renameConversation(id, newTitle);
    final conv = ref.read(chatProvider).conversation;
    if (conv?.id == id) {
      conv!.title = newTitle;
    }
    ref.read(conversationListProvider.notifier).updateTitle(id, newTitle);
  }

  void _openSettings() =>
      Navigator.of(context).pushNamed('/settings');

  void _openProfile() =>
      Navigator.of(context).pushNamed('/profile');

  // ── 发送消息 ──

  void _handleSend(SendPayload payload) {
    final notifier = ref.read(settingsProvider.notifier);
    final config = notifier.buildMainLlmConfig();
    if (config == null) {
      _showNoConfigWarning();
      return;
    }

    final settings = ref.read(settingsProvider);
    ref.read(chatProvider.notifier).sendMessage(
      payload.text,
      attachments: payload.attachments,
      streamEnabled: settings.streamEnabled,
      config: config,
    );
  }

  void _showNoConfigWarning() {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.chatConfigureProviderFirst),
        action: SnackBarAction(
          label: l10n.chatGoToSettings,
          onPressed: _openSettings,
        ),
      ),
    );
  }

  // ── 消息操作 ──

  void _handleModify(Message msg) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: msg.content);
    final newContent = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.chatModifyMessage),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 5,
          decoration: InputDecoration(hintText: l10n.chatNewContentHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(l10n.chatSend),
          ),
        ],
      ),
    );

    if (newContent != null &&
        newContent.isNotEmpty &&
        newContent != msg.content) {
      ref.read(chatProvider.notifier).modifyAndResend(
        msg.id,
        newContent,
        streamEnabled: ref.read(settingsProvider).streamEnabled,
      );
    }
  }

  void _handleRegenerate() {
    ref.read(chatProvider.notifier).retry(
      streamEnabled: ref.read(settingsProvider).streamEnabled,
    );
  }

  void _handleShare(Message msg) {
    SharePlus.instance.share(
      ShareParams(text: msg.content, subject: 'Tessera AI Chat'),
    );
  }

  String _title(BuildContext context) {
    final state = ref.watch(chatProvider);
    return state.conversation?.title ??
        AppLocalizations.of(context)!.chatNewConversation;
  }

  // ── 布局 ──

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = TesseraBreakpoint.isExpanded(context) ||
            TesseraBreakpoint.isMedium(context);
        if (isWide) {
          return _buildWideLayout(context);
        }
        return _buildNarrowLayout(context);
      },
    );
  }

  Widget _buildNarrowLayout(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final chatNotifier = ref.read(chatProvider.notifier);
    final chat = ref.watch(chatProvider);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawer: Drawer(
        width: TesseraContainer.drawerWidth,
        backgroundColor: Theme.of(context).colorScheme.surface,
        child: Sidebar(
          conversations: ref.watch(conversationListProvider),
          isPermanent: false,
          onNewConversation: _newConversation,
          onSelectConversation: _selectConversation,
          onDeleteConversation: _deleteConversation,
          onRenameConversation: _renameConversation,
          onSettings: _openSettings,
          displayName: settings.userDisplayName,
          avatarPath: settings.userAvatarPath,
          onProfile: _openProfile,
          runningConversationId: chat.runningConversationId,
          displayedConversationId: chat.conversation?.id,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            MinimalTopBar(
              title: _title(context),
              leading: IconButton(
                icon: const Icon(Icons.menu, size: 20),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              actions: _topBarActions(context, chat, chatNotifier),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: TesseraContainer.chatMaxWidth,
                  ),
                  child: ChatContentView(
                    onSend: _handleSend,
                    onModify: _handleModify,
                    onRegenerate: _handleRegenerate,
                    onShare: _handleShare,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final chatNotifier = ref.read(chatProvider.notifier);
    final chat = ref.watch(chatProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: Row(
        children: [
          SizedBox(
            width: TesseraContainer.sideRailWidth,
            child: Sidebar(
              conversations: ref.watch(conversationListProvider),
              isPermanent: true,
              onNewConversation: _newConversation,
              onSelectConversation: _selectConversation,
              onDeleteConversation: _deleteConversation,
              onRenameConversation: _renameConversation,
              onSettings: _openSettings,
              displayName: settings.userDisplayName,
              avatarPath: settings.userAvatarPath,
              onProfile: _openProfile,
              runningConversationId: chat.runningConversationId,
              displayedConversationId: chat.conversation?.id,
            ),
          ),
          const VerticalHairline(),
          Expanded(
            child: Column(
              children: [
                MinimalTopBar(
                  title: _title(context),
                  actions: _topBarActions(context, chat, chatNotifier),
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: TesseraContainer.chatMaxWidth,
                      ),
                      child: ChatContentView(
                        onSend: _handleSend,
                        onModify: _handleModify,
                        onRegenerate: _handleRegenerate,
                        onShare: _handleShare,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _topBarActions(
    BuildContext context,
    dynamic chat,
    dynamic chatNotifier,
  ) {
    final actions = <Widget>[];
    actions.add(
      ConversationMenu(
        conversation: chat.conversation,
        pendingMode: chat.pendingMode,
        sessions: ref.watch(sessionProvider).sessions,
        activeSessionId: ref.watch(sessionProvider).activeSessionId,
        onSwitchSession: (id) =>
            ref.read(chatProvider.notifier).switchSession(id),
        onSwitchMode: (mode) =>
            ref.read(chatProvider.notifier).setPendingMode(mode),
      ),
    );
    // Stop 按钮:运行中的会话
    if (chat.runningConversationId != null) {
      actions.add(
        IconButton(
          icon: const Icon(Icons.stop, size: 20),
          tooltip: '停止',
          onPressed: () => chatNotifier.stopStreaming(),
        ),
      );
    }
    // Regenerate
    if (chat.runningConversationId == null && chat.messages.isNotEmpty) {
      actions.add(
        IconButton(
          icon: const Icon(Icons.refresh, size: 20),
          tooltip: '重新生成',
          onPressed: () => chatNotifier.retry(
            streamEnabled: ref.read(settingsProvider).streamEnabled,
          ),
        ),
      );
    }
    return actions;
  }
}
