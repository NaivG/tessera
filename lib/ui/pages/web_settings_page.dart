import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/web_network_policy.dart';
import '../../core/web_search_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../models/web_config.dart';
import '../../providers/providers.dart';

// =============================================================================
// WebSettingsPage — 第一方 web_fetch / web_search 工具的设置页
//
// 入口在 SettingsPage → "网络" section → ListTile → Navigator.pushNamed('/web-settings')
// =============================================================================

class WebSettingsPage extends ConsumerStatefulWidget {
  const WebSettingsPage({super.key});

  @override
  ConsumerState<WebSettingsPage> createState() => _WebSettingsPageState();
}

class _WebSettingsPageState extends ConsumerState<WebSettingsPage> {
  late final TextEditingController _userAgentCtrl;
  late final TextEditingController _timeoutCtrl;
  late final TextEditingController _maxCharsCtrl;
  late final TextEditingController _newDomainCtrl;

  @override
  void initState() {
    super.initState();
    final cfg = ref.read(webConfigProvider);
    _userAgentCtrl = TextEditingController(text: cfg.defaultUserAgent);
    _timeoutCtrl = TextEditingController(text: cfg.defaultTimeoutSec.toString());
    _maxCharsCtrl = TextEditingController(text: cfg.defaultMaxChars.toString());
    _newDomainCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _userAgentCtrl.dispose();
    _timeoutCtrl.dispose();
    _maxCharsCtrl.dispose();
    _newDomainCtrl.dispose();
    super.dispose();
  }

  void _onChanged(VoidCallback fn) {
    fn();
    _showSavedSnackbar();
  }

  void _showSavedSnackbar() {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.webSettingsSaved),
          duration: const Duration(milliseconds: 1200),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cfg = ref.watch(webConfigProvider);
    final notifier = ref.read(webConfigProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.webSettingsTitle),
        actions: [
          IconButton(
            tooltip: l10n.webResetDefaults,
            icon: const Icon(Icons.restart_alt),
            onPressed: () => _confirmReset(notifier),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader(l10n.settingsSectionNetwork),
          const SizedBox(height: 8),

          // ---------- 工具开关 ----------
          SwitchListTile(
            title: Text(l10n.webFetchToolToggle),
            subtitle: Text(l10n.webFetchToolToggleSubtitle),
            value: cfg.webFetchEnabled,
            onChanged: (v) =>
                _onChanged(() => notifier.setWebFetchEnabled(v)),
          ),
          SwitchListTile(
            title: Text(l10n.webSearchToolToggle),
            subtitle: Text(l10n.webSearchToolToggleSubtitle),
            value: cfg.webSearchEnabled,
            onChanged: (v) =>
                _onChanged(() => notifier.setWebSearchEnabled(v)),
          ),

          const Divider(height: 32),

          // ---------- 搜索引擎 ----------
          _SectionHeader(l10n.webSearchEngineLabel),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.webSearchEngineSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...WebSearchEngineRegistry.instance.all.map(
            (engine) => RadioListTile<String>(
              title: Text(engine.displayName),
              subtitle: Text(engine.endpoint),
              value: engine.id,
              groupValue: cfg.searchEngineId,
              onChanged: (v) {
                if (v != null) _onChanged(() => notifier.setSearchEngine(v));
              },
            ),
          ),
          const SizedBox(height: 8),
          _EngineOptionsEditor(
            options: cfg.searchEngineOptions,
            onChanged: (next) =>
                _onChanged(() => notifier.setSearchEngineOptions(next)),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _openTestSearchDialog(),
                icon: const Icon(Icons.play_arrow, size: 18),
                label: Text(l10n.webTestSearchEngine),
              ),
            ),
          ),

          const Divider(height: 32),

          // ---------- 域名白名单 ----------
          _SectionHeader(l10n.webAllowlistToggle),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.webAllowlistToggleSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SwitchListTile(
            title: Text(l10n.webAllowlistToggle),
            value: cfg.useAllowlist,
            onChanged: (v) =>
                _onChanged(() => notifier.setUseAllowlist(v)),
          ),
          if (cfg.useAllowlist) _buildAllowlistEditor(cfg, notifier),

          const Divider(height: 32),

          // ---------- 请求默认值 ----------
          _SectionHeader(l10n.settingsSectionRequest),
          const SizedBox(height: 8),
          _LabeledTextField(
            label: l10n.webUserAgent,
            hint: l10n.webUserAgentHint,
            controller: _userAgentCtrl,
            onSubmitted: (v) =>
                _onChanged(() => notifier.setDefaultUserAgent(v)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _LabeledTextField(
                  label: l10n.webTimeout,
                  hint: '1-600',
                  controller: _timeoutCtrl,
                  keyboardType: TextInputType.number,
                  onSubmitted: (v) {
                    final n = int.tryParse(v.trim());
                    if (n != null && n >= 1) {
                      _onChanged(() => notifier.setDefaultTimeoutSec(n));
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LabeledTextField(
                  label: l10n.webMaxChars,
                  hint: l10n.webMaxCharsHint,
                  controller: _maxCharsCtrl,
                  keyboardType: TextInputType.number,
                  onSubmitted: (v) {
                    final n = int.tryParse(v.trim());
                    if (n != null && n >= 1000) {
                      _onChanged(() => notifier.setDefaultMaxChars(n));
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 子组件 — 白名单编辑器
  // ---------------------------------------------------------------------------

  Widget _buildAllowlistEditor(WebConfig cfg, WebConfigNotifier notifier) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cfg.allowedDomains.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                l10n.webAllowlistEmpty,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: cfg.allowedDomains.map((d) {
                return InputChip(
                  label: Text(d, style: const TextStyle(fontSize: 12)),
                  onDeleted: () =>
                      _onChanged(() => notifier.removeAllowedDomain(d)),
                  deleteIcon: const Icon(Icons.close, size: 16),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newDomainCtrl,
                  decoration: InputDecoration(
                    hintText: l10n.webAllowlistAddHint,
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (v) {
                    if (v.trim().isNotEmpty) {
                      _onChanged(() => notifier.addAllowedDomain(v.trim()));
                      _newDomainCtrl.clear();
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () {
                  final v = _newDomainCtrl.text.trim();
                  if (v.isNotEmpty) {
                    _onChanged(() => notifier.addAllowedDomain(v));
                    _newDomainCtrl.clear();
                  }
                },
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.webAllowlistAdd),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 搜索引擎测试
  // ---------------------------------------------------------------------------

  Future<void> _openTestSearchDialog() async {
    final cfg = ref.read(webConfigProvider);
    final registry = WebSearchEngineRegistry.instance;
    final engine =
        registry.get(cfg.searchEngineId) ?? registry.fallback;
    await showDialog<void>(
      context: context,
      builder: (_) => _TestSearchEngineDialog(
        engine: engine,
        userAgent: cfg.defaultUserAgent,
        options: Map<String, String>.from(cfg.searchEngineOptions),
        timeout: cfg.defaultTimeoutSec,
        allowlistConfig: cfg,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 重置确认
  // ---------------------------------------------------------------------------

  Future<void> _confirmReset(WebConfigNotifier notifier) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.webResetConfirmTitle),
        content: Text(l10n.webResetConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await notifier.resetToDefaults();
      if (!mounted) return;
      final cfg = ref.read(webConfigProvider);
      _userAgentCtrl.text = cfg.defaultUserAgent;
      _timeoutCtrl.text = cfg.defaultTimeoutSec.toString();
      _maxCharsCtrl.text = cfg.defaultMaxChars.toString();
      _showSavedSnackbar();
    }
  }
}

// =============================================================================
// 通用小组件
// =============================================================================

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader(this.label);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _LabeledTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final ValueChanged<String> onSubmitted;

  const _LabeledTextField({
    required this.label,
    required this.controller,
    required this.onSubmitted,
    this.hint,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text(
            hint!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: const InputDecoration(
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onSubmitted: onSubmitted,
          onEditingComplete: () => onSubmitted(controller.text),
        ),
      ],
    );
  }
}

class _EngineOptionsEditor extends StatefulWidget {
  final Map<String, String> options;
  final ValueChanged<Map<String, String>> onChanged;

  const _EngineOptionsEditor({
    required this.options,
    required this.onChanged,
  });

  @override
  State<_EngineOptionsEditor> createState() => _EngineOptionsEditorState();
}

class _EngineOptionsEditorState extends State<_EngineOptionsEditor> {
  final _newKeyCtrl = TextEditingController();
  final _newValueCtrl = TextEditingController();

  @override
  void dispose() {
    _newKeyCtrl.dispose();
    _newValueCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final entries = widget.options.entries.toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.webEngineOptions,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.webEngineOptionsHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            Text(
              '(none)',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: entries.map((e) {
                return InputChip(
                  label: Text(
                    '${e.key}=${e.value}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onDeleted: () {
                    final next = Map<String, String>.from(widget.options)
                      ..remove(e.key);
                    widget.onChanged(next);
                  },
                  deleteIcon: const Icon(Icons.close, size: 16),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newKeyCtrl,
                  decoration: const InputDecoration(
                    hintText: 'key',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _newValueCtrl,
                  decoration: const InputDecoration(
                    hintText: 'value',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: () {
                  final k = _newKeyCtrl.text.trim();
                  if (k.isEmpty) return;
                  final next = Map<String, String>.from(widget.options);
                  next[k] = _newValueCtrl.text.trim();
                  widget.onChanged(next);
                  _newKeyCtrl.clear();
                  _newValueCtrl.clear();
                },
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.webAllowlistAdd),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// _TestSearchEngineDialog — 直接调用当前引擎以验证配置
//
// 行为:
//   - 沿用 web_search 工具相同的网络策略校验(WebNetworkPolicy.assertAllowed),
//     让"测试"反映"实际可用性"。
//   - 不依赖 webSearchEnabled 开关 — 开关只影响模型能否调用,与引擎本身无关。
//   - 结果以 markdown 编号列表(与 web_search 工具输出格式一致)展示在
//     等宽字体容器中,便于用户复制。
// =============================================================================

class _TestSearchEngineDialog extends StatefulWidget {
  final WebSearchEngine engine;
  final String userAgent;
  final Map<String, String> options;
  final int timeout;
  final WebConfig allowlistConfig;

  const _TestSearchEngineDialog({
    required this.engine,
    required this.userAgent,
    required this.options,
    required this.timeout,
    required this.allowlistConfig,
  });

  @override
  State<_TestSearchEngineDialog> createState() => _TestSearchEngineDialogState();
}

class _TestSearchEngineDialogState extends State<_TestSearchEngineDialog> {
  final _queryCtrl = TextEditingController();
  bool _running = false;
  List<SearchResult>? _results;
  String? _error;

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final q = _queryCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _running = true;
      _results = null;
      _error = null;
    });
    try {
      // 与 web_search 工具一致:先做网络策略校验
      final endpointUri = Uri.parse(widget.engine.endpoint);
      await WebNetworkPolicy.assertAllowed(
        endpointUri.host,
        widget.allowlistConfig,
      );

      final results = await widget.engine.search(
        q,
        count: 10,
        options: widget.options,
        userAgent: widget.userAgent,
        timeout: widget.timeout,
      );
      if (!mounted) return;
      setState(() {
        _results = results;
        _running = false;
      });
    } on WebRequestDeniedException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _running = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _running = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final canRun = !_running && _queryCtrl.text.trim().isNotEmpty;

    return AlertDialog(
      title: Text(l10n.webTestSearchEngineDialogTitle),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.engine.displayName} · ${widget.engine.endpoint}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _queryCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.webTestSearchEngineQueryLabel,
                hintText: l10n.webTestSearchEngineQueryHint,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (canRun) _run();
              },
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_running)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 10),
                            Text(l10n.webTestSearchEngineRunning),
                          ],
                        ),
                      )
                    else if (_error != null)
                      _ErrorBox(message: _error!, l10n: l10n)
                    else if (_results != null)
                      _ResultsBox(
                          results: _results!, l10n: l10n, theme: theme),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _running ? null : () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton.icon(
          onPressed: canRun ? _run : null,
          icon: const Icon(Icons.play_arrow, size: 18),
          label: Text(l10n.webTestSearchEngineRun),
        ),
      ],
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  final AppLocalizations l10n;

  const _ErrorBox({required this.message, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(4),
      ),
      child: SelectableText(
        l10n.webTestSearchEngineError(message),
        style: TextStyle(color: theme.colorScheme.onErrorContainer),
      ),
    );
  }
}

class _ResultsBox extends StatelessWidget {
  final List<SearchResult> results;
  final AppLocalizations l10n;
  final ThemeData theme;

  const _ResultsBox({
    required this.results,
    required this.l10n,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          l10n.webTestSearchEngineEmpty,
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }
    final buffer = StringBuffer();
    for (var i = 0; i < results.length; i++) {
      buffer.writeln(results[i].toMarkdownLine(i + 1));
      if (i < results.length - 1) buffer.writeln();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            l10n.webTestSearchEngineResultsTitle(results.length),
            style: theme.textTheme.titleSmall,
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(4),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                buffer.toString(),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}