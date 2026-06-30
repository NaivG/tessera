// =============================================================================
// McpServerEditSheet — 添加/编辑 MCP 服务器的底部弹出表单。
//
// 行为:
//   - 顶部 SegmentedButton<McpTransport> 选择 stdio / http
//   - 公共字段: name
//   - stdio 分支: command (绝对路径,提示), args (每行一个), cwd, env (KEY=VALUE 每行)
//     * cwd 字段下方显示当前激活工作区路径(留空时被 McpRegistry resolver 接管)
//   - http 分支: url, authToken
//   - 底部"测试连接"按钮: 调用 McpRegistry().connectOne() 显示 SnackBar
//   - "保存"按钮: 已通过测试则保存,未测试则先提示测试
//
// 平台约束:
//   - Web / Android / iOS 禁用 stdio 传输([McpServerConfig.isStdioSupported])
//   - 新增服务器默认使用 HTTP
//   - 编辑现有 stdio 条目时,即使在不支持的平台打开,也会强制切到 HTTP 并显示
//     横幅告知原因 —— 用户可填写 HTTP 字段完成转换,原有 command/args/cwd/env
//     不会丢失(仍可在桌面端看到)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../l10n/app_localizations.dart';
import '../../mcp/mcp_registry.dart';
import '../../models/mcp_server_config.dart';
import '../../providers/workspace_provider.dart';

const _uuid = Uuid();

class McpServerEditSheet extends ConsumerStatefulWidget {
  final McpServerConfig? existing;

  const McpServerEditSheet({super.key, this.existing});

  static Future<McpServerConfig?> show(
    BuildContext context, {
    McpServerConfig? existing,
  }) {
    return showModalBottomSheet<McpServerConfig>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => McpServerEditSheet(existing: existing),
    );
  }

  @override
  ConsumerState<McpServerEditSheet> createState() => _McpServerEditSheetState();
}

class _McpServerEditSheetState extends ConsumerState<McpServerEditSheet> {
  late McpTransport _transport;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _commandCtrl;
  late final TextEditingController _argsCtrl;
  late final TextEditingController _cwdCtrl;
  late final TextEditingController _envCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _authCtrl;

  int? _testedToolCount;
  String? _testError;
  bool _testing = false;
  String? _id;
  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _id = e?.id;
    _enabled = e?.enabled ?? true;
    // 默认传输:Web/移动端强制 HTTP,桌面端跟随既有值,新增条目的默认也是 HTTP。
    if (!McpServerConfig.isStdioSupported) {
      _transport = McpTransport.http;
    } else {
      _transport = e?.transport ?? McpTransport.http;
    }
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _commandCtrl = TextEditingController(text: e?.command ?? '');
    _argsCtrl = TextEditingController(text: e?.args.join('\n'));
    _cwdCtrl = TextEditingController(text: e?.cwd ?? '');
    _envCtrl = TextEditingController(
      text: e == null || e.env.isEmpty
          ? ''
          : e.env.entries.map((kv) => '${kv.key}=${kv.value}').join('\n'),
    );
    _urlCtrl = TextEditingController(text: e?.url ?? '');
    _authCtrl = TextEditingController(text: e?.authToken ?? '');
    // cwd 字段的输入会改变下方提示的可见性(留空时显示 active workspace),
    // 这里挂监听触发 setState。
    _cwdCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _commandCtrl.dispose();
    _argsCtrl.dispose();
    _cwdCtrl.dispose();
    _envCtrl.dispose();
    _urlCtrl.dispose();
    _authCtrl.dispose();
    super.dispose();
  }

  String? _validateBeforeTest() {
    if (_nameCtrl.text.trim().isEmpty) {
      return AppLocalizations.of(context)!.mcpNameRequired;
    }
    if (_transport == McpTransport.stdio) {
      final cmd = _commandCtrl.text.trim();
      if (cmd.isEmpty) {
        return AppLocalizations.of(context)!.mcpCommandRequired;
      }
      // 桌面端硬性要求绝对路径
      if (!_isAbsolute(cmd)) {
        return AppLocalizations.of(context)!.mcpAbsolutePathRequired;
      }
    } else {
      final url = _urlCtrl.text.trim();
      if (url.isEmpty) {
        return AppLocalizations.of(context)!.mcpUrlRequired;
      }
      final lower = url.toLowerCase();
      if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
        return AppLocalizations.of(context)!.mcpUrlInvalid;
      }
    }
    return null;
  }

  bool _isAbsolute(String path) {
    if (path.isEmpty) return false;
    // POSIX / Windows 盘符 / UNC
    if (path.startsWith('/')) return true;
    if (path.length >= 3 &&
        path.codeUnitAt(1) == 0x3A /* ':' */ &&
        (path[0].toUpperCase().codeUnitAt(0) >= 0x41 &&
            path[0].toUpperCase().codeUnitAt(0) <= 0x5A)) {
      return true;
    }
    return false;
  }

  McpServerConfig _buildConfig({required bool enabled}) {
    final transport = _transport;
    final id = _id ?? _uuid.v4();
    if (transport == McpTransport.stdio) {
      return McpServerConfig(
        id: id,
        name: _nameCtrl.text.trim(),
        transport: McpTransport.stdio,
        enabled: enabled,
        command: _commandCtrl.text.trim(),
        args: _parseArgs(_argsCtrl.text),
        cwd: _cwdCtrl.text.trim().isEmpty ? null : _cwdCtrl.text.trim(),
        env: _parseEnv(_envCtrl.text),
      );
    } else {
      return McpServerConfig(
        id: id,
        name: _nameCtrl.text.trim(),
        transport: McpTransport.http,
        enabled: enabled,
        url: _urlCtrl.text.trim(),
        authToken: _authCtrl.text.trim().isEmpty ? null : _authCtrl.text.trim(),
      );
    }
  }

  List<String> _parseArgs(String text) {
    return text
        .split(RegExp(r'[\r\n]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Map<String, String> _parseEnv(String text) {
    final out = <String, String>{};
    for (final line in text.split(RegExp(r'[\r\n]+'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final eq = trimmed.indexOf('=');
      if (eq <= 0) continue;
      final k = trimmed.substring(0, eq).trim();
      final v = trimmed.substring(eq + 1).trim();
      if (k.isNotEmpty) out[k] = v;
    }
    return out;
  }

  Future<void> _onTest() async {
    final l10n = AppLocalizations.of(context)!;
    final err = _validateBeforeTest();
    if (err != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    setState(() {
      _testing = true;
      _testError = null;
      _testedToolCount = null;
    });
    final config = _buildConfig(enabled: _enabled);
    try {
      final count = await McpRegistry().connectOne(config);
      if (!mounted) return;
      setState(() {
        _testedToolCount = count;
        _testing = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.mcpTestSuccess(count))));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testError = e.toString();
        _testing = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(l10n.mcpTestFailed(e.toString()))),
        );
    }
  }

  void _onSave() async {
    final l10n = AppLocalizations.of(context)!;
    final err = _validateBeforeTest();
    if (err != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (_testedToolCount == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.mcpTestFirst)));
      return;
    }
    final config = _buildConfig(enabled: _enabled);
    Navigator.of(context).pop(config);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final viewInsets = MediaQuery.of(context).viewInsets;
    return Padding(
      padding: EdgeInsets.only(
        bottom: viewInsets.bottom,
        left: 16,
        right: 16,
        top: 8,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? l10n.mcpAddServer : l10n.mcpEditServer,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (widget.existing?.transport == McpTransport.stdio &&
                !McpServerConfig.isStdioSupported)
              _buildStdioBlockedBanner(theme, l10n),
            SegmentedButton<McpTransport>(
              segments: [
                if (McpServerConfig.isStdioSupported)
                  ButtonSegment(
                    value: McpTransport.stdio,
                    label: Text(l10n.mcpTransportStdio),
                    icon: const Icon(Icons.terminal_outlined),
                  ),
                ButtonSegment(
                  value: McpTransport.http,
                  label: Text(l10n.mcpTransportHttp),
                  icon: const Icon(Icons.cloud_outlined),
                ),
              ],
              selected: {_transport},
              onSelectionChanged: McpServerConfig.isStdioSupported
                  ? (s) {
                      setState(() {
                        _transport = s.first;
                        _testedToolCount = null;
                        _testError = null;
                      });
                    }
                  : null,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: l10n.mcpName,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (_transport == McpTransport.stdio) ..._stdioFields(theme, l10n),
            if (_transport == McpTransport.http) ..._httpFields(l10n),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.mcpEnabled),
              value: _enabled,
              onChanged: (v) => setState(() => _enabled = v),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _testing ? null : _onTest,
                    icon: _testing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_tethering, size: 18),
                    label: Text(l10n.mcpTestConnection),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _testing ? null : _onSave,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(l10n.commonSave),
                  ),
                ),
              ],
            ),
            if (_testedToolCount != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.mcpConnected(_testedToolCount!),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            if (_testError != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.mcpTestFailed(_testError!),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  List<Widget> _stdioFields(ThemeData theme, AppLocalizations l10n) {
    return [
      TextField(
        controller: _commandCtrl,
        decoration: InputDecoration(
          labelText: l10n.mcpCommand,
          helperText: l10n.mcpAbsolutePathRequired,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _argsCtrl,
        minLines: 1,
        maxLines: 4,
        decoration: InputDecoration(
          labelText: l10n.mcpArgs,
          helperText: l10n.mcpArgsHelper,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _cwdCtrl,
        decoration: InputDecoration(
          labelText: l10n.mcpCwd,
          helperText: l10n.mcpCwdHelper,
          border: const OutlineInputBorder(),
        ),
      ),
      _buildCwdHint(theme, l10n),
      const SizedBox(height: 12),
      TextField(
        controller: _envCtrl,
        minLines: 1,
        maxLines: 4,
        decoration: InputDecoration(
          labelText: l10n.mcpEnv,
          helperText: l10n.mcpEnvHelper,
          border: const OutlineInputBorder(),
        ),
      ),
    ];
  }

  List<Widget> _httpFields(AppLocalizations l10n) {
    return [
      TextField(
        controller: _urlCtrl,
        decoration: InputDecoration(
          labelText: l10n.mcpUrl,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _authCtrl,
        obscureText: true,
        decoration: InputDecoration(
          labelText: l10n.mcpAuthToken,
          border: const OutlineInputBorder(),
        ),
      ),
    ];
  }

  /// 在 Web / 移动端打开一个现有 stdio 条目时,顶部显示的提示横幅。
  /// 引导用户切换为 HTTP 完成"跨平台迁移"。
  Widget _buildStdioBlockedBanner(ThemeData theme, AppLocalizations l10n) {
    final colorScheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: colorScheme.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.mcpStdioUnsupportedOnPlatform,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// cwd 字段下方的提示:展示当前激活工作区,或在缺失时给出警告。
  /// 让用户对"留空时的实际解析结果"有清晰预期。
  Widget _buildCwdHint(ThemeData theme, AppLocalizations l10n) {
    final activeRoot = ref.watch(workspaceProvider).active?.rootPath;
    final isEmpty = _cwdCtrl.text.trim().isEmpty;
    final colorScheme = theme.colorScheme;

    if (!isEmpty) {
      // 用户已显式填写 — 不再覆盖提示,避免视觉混乱。
      return const SizedBox.shrink();
    }

    if (activeRoot == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_outlined,
              size: 16,
              color: colorScheme.error,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                l10n.mcpCwdNoActiveWorkspace,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.folder_outlined,
            size: 16,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l10n.mcpCwdActiveWorkspace(activeRoot),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
