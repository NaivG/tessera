// =============================================================================
// McpPage · Tessera v1
//
// MCP 服务器管理页。
//   - 顶部 MinimalTopBar: "MCP 服务器"
//   - 主体: 已配置服务器列表(每行含启用 Switch + 编辑 + 删除 + 状态徽章)
//   - "添加服务器" 走 TopBar action (InlineAction)
//   - 添加/编辑走 McpServerEditSheet
// 设计稿：docs/zh/design-system.md §4 (mcp 行)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../mcp/mcp_registry.dart';
import '../../models/mcp_server_config.dart';
import '../../providers/providers.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/flat_panel.dart';
import '../widgets/minimal_top_bar.dart';
import '../widgets/subtle_action.dart';
import '../widgets/mcp_server_edit_sheet.dart';

class McpPage extends ConsumerStatefulWidget {
  const McpPage({super.key});

  @override
  ConsumerState<McpPage> createState() => _McpPageState();
}

class _McpPageState extends ConsumerState<McpPage> {
  final McpRegistry _registry = McpRegistry();

  @override
  void initState() {
    super.initState();
    // 启动时若 provider 未加载则触发加载,避免 UI 与持久化层不同步
    Future.microtask(() async {
      await ref.read(mcpConfigProvider.notifier).load();
      if (!mounted) return;
      final configs = ref.read(mcpConfigProvider);
      await _registry.loadFrom(configs);
      // 不强制重连,这里仅同步元数据;真正的连接在 chat_provider.init()
      // 启动时完成(避免页面打开就阻塞 UI)。
    });
  }

  Future<void> _onAdd() async {
    final result = await McpServerEditSheet.show(context);
    if (result == null) return;
    await ref.read(mcpConfigProvider.notifier).upsert(result);
    await _reloadAndReconnect();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.mcpAddSuccess(result.name))));
  }

  Future<void> _onEdit(McpServerConfig cfg) async {
    final result = await McpServerEditSheet.show(context, existing: cfg);
    if (result == null) return;
    await ref.read(mcpConfigProvider.notifier).upsert(result);
    await _reloadAndReconnect();
  }

  Future<void> _onDelete(McpServerConfig cfg) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.mcpDeleteDialogTitle),
        content: Text(l10n.mcpDeleteConfirm(cfg.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(mcpConfigProvider.notifier).delete(cfg.id);
    await _registry.disconnect(cfg.id);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _onToggleEnabled(McpServerConfig cfg, bool enabled) async {
    await ref.read(mcpConfigProvider.notifier).setEnabled(cfg.id, enabled);
    final updated = ref
        .read(mcpConfigProvider)
        .firstWhere((c) => c.id == cfg.id, orElse: () => cfg);
    if (enabled) {
      try {
        await _registry.connectOne(updated);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.mcpAddFailed(e.toString()),
              ),
            ),
          );
      }
    } else {
      await _registry.disconnect(cfg.id);
    }
    if (mounted) setState(() {});
  }

  Future<void> _reloadAndReconnect() async {
    final configs = ref.read(mcpConfigProvider);
    await _registry.loadFrom(configs);
    // 关闭已禁用或被删除的连接后,重新连所有 enabled
    await _registry.connectAllEnabled();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final configs = ref.watch(mcpConfigProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            MinimalTopBar(
              title: l10n.mcpAppBarTitle,
              showBackButton: true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: l10n.mcpAddServer,
                  onPressed: _onAdd,
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: TesseraContainer.formMaxWidth,
                  ),
                  child: configs.isEmpty
                      ? _buildEmpty(theme, l10n)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            TesseraSpace.s4,
                            TesseraSpace.s2,
                            TesseraSpace.s4,
                            TesseraSpace.s12,
                          ),
                          itemCount: configs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: TesseraSpace.s2),
                          itemBuilder: (_, i) =>
                              _buildServerCard(theme, l10n, configs[i]),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(ThemeData theme, AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.dns_outlined, size: 64, color: theme.colorScheme.outline),
          const SizedBox(height: TesseraSpace.s4),
          Text(
            l10n.mcpEmpty,
            style: TesseraTypography.titleSm(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: TesseraSpace.s4),
          SubtleAction(
            label: l10n.mcpAddServer,
            icon: Icons.add,
            kind: SubtleActionKind.primary,
            onPressed: _onAdd,
          ),
        ],
      ),
    );
  }

  Widget _buildServerCard(
    ThemeData theme,
    AppLocalizations l10n,
    McpServerConfig cfg,
  ) {
    final connected = _registry.isConnected(cfg.id);
    final toolCount = _registry.connectedToolCount(cfg.id);
    final transportLabel = cfg.transport == McpTransport.stdio
        ? l10n.mcpTransportStdio
        : l10n.mcpTransportHttp;

    return FlatPanel(
      padding: const EdgeInsets.all(TesseraSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: cfg.enabled
                    ? theme.colorScheme.surfaceContainerHigh
                    : theme.colorScheme.surfaceContainer,
                child: Icon(
                  Icons.dns,
                  size: 20,
                  color: cfg.enabled
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: TesseraSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cfg.name.isEmpty ? '(unnamed)' : cfg.name,
                      style: TesseraTypography.titleSm(
                        color: theme.colorScheme.onSurface,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: TesseraSpace.s1),
                    Wrap(
                      spacing: TesseraSpace.s2,
                      runSpacing: TesseraSpace.s1,
                      children: [
                        _buildTag(
                          theme,
                          transportLabel,
                          theme.colorScheme.tertiary,
                        ),
                        // 迁移提示:stdio 在当前平台不可用时,在卡片上加红色徽章
                        if (cfg.transport == McpTransport.stdio &&
                            !McpServerConfig.isStdioSupported)
                          _buildTag(
                            theme,
                            l10n.mcpStdioUnsupportedOnPlatform,
                            theme.colorScheme.error,
                          ),
                        if (connected)
                          _buildTag(
                            theme,
                            l10n.mcpConnected(toolCount),
                            theme.colorScheme.primary,
                          )
                        else
                          _buildTag(
                            theme,
                            l10n.mcpDisconnected,
                            theme.colorScheme.outline,
                          ),
                      ],
                    ),
                    const SizedBox(height: TesseraSpace.s1),
                    Text(
                      cfg.describe(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TesseraTypography.bodySm(
                        color: theme.colorScheme.onSurfaceVariant,
                      ).copyWith(fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
              Switch(
                value: cfg.enabled,
                onChanged: (v) => _onToggleEnabled(cfg, v),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
          const SizedBox(height: TesseraSpace.s2),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildActionButton(
                theme: theme,
                icon: Icons.edit_outlined,
                label: l10n.mcpEditServer,
                color: theme.colorScheme.primary,
                onTap: () => _onEdit(cfg),
              ),
              const SizedBox(width: TesseraSpace.s2),
              _buildActionButton(
                theme: theme,
                icon: Icons.delete_outline,
                label: l10n.commonDelete,
                color: theme.colorScheme.error,
                onTap: () => _onDelete(cfg),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(ThemeData theme, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TesseraSpace.s2,
        vertical: TesseraSpace.s0 + 1,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(TesseraRadius.sm - 4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required ThemeData theme,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: TesseraTypography.bodySm()),
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(
          horizontal: TesseraSpace.s2,
          vertical: TesseraSpace.s1,
        ),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}