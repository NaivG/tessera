// =============================================================================
// SettingsPage · Tessera v1
//
// 设置页面 — 管理 LLM 提供商配置 / 模型 / 提示词 / 网络 / 工作空间等。
// 设计稿：docs/zh/design-system.md §5.3
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tessera/l10n/app_localizations.dart';
import 'package:tessera/l10n/app_localizations_en.dart';
import 'package:tessera/l10n/app_localizations_zh.dart';
import 'package:tessera/l10n/execution_approach_localization.dart';
import 'package:tessera/l10n/response_style_localization.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/llm_provider_config.dart';
import '../../models/model_info.dart';
import '../../models/response_approach.dart';
import '../../models/response_style.dart';
import '../../providers/providers.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/flat_panel.dart';
import '../widgets/minimal_top_bar.dart';
import 'model_edit_page.dart';
import 'model_selection_page.dart';

/// 设置页面
///
/// 管理 LLM 提供商配置列表：
/// - 添加/删除/选择提供商配置
/// - 为每个配置编辑名称、API Key、Base URL
/// - 为每个配置添加/删除模型，选择当前模型
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(settingsProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            MinimalTopBar(title: l10n.settingsTitle, showBackButton: true),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: TesseraContainer.formMaxWidth,
                  ),
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TesseraSpace.s4,
                      vertical: TesseraSpace.s4,
                    ),
                    children: [
                      // --- 语言设置 ---
                      _SectionHeader(l10n.settingsSectionLanguage),
                      const SizedBox(height: TesseraSpace.s2),
                      _buildLocaleSelector(theme, state, l10n),
                      const SizedBox(height: TesseraSpace.s6),

                      // --- 用户档案 ---
                      _SectionHeader(l10n.settingsSectionUser),
                      const SizedBox(height: TesseraSpace.s2),
                      ListTile(
                        leading: Icon(
                          Icons.person_outline,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l10n.settingsUserProfile),
                        subtitle: Text(
                          state.userDisplayName.isNotEmpty
                              ? state.userDisplayName
                              : l10n.settingsUserProfileSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                        tileColor: theme.colorScheme.surfaceContainer,
                        onTap: () {
                          Navigator.of(context).pushNamed('/profile');
                        },
                      ),
                      const SizedBox(height: TesseraSpace.s6),

                      // --- 提供商配置列表 ---
                      _SectionHeader(l10n.settingsSectionLlmProviders),
                      const SizedBox(height: TesseraSpace.s2),

                      if (state.providerConfigs.isEmpty)
                        _buildEmptyHint(theme, l10n)
                      else
                        ...state.providerConfigs.map(
                          (config) => _buildProviderCard(theme, config),
                        ),

                      const SizedBox(height: TesseraSpace.s3),

                      // 添加提供商按钮
                      OutlinedButton.icon(
                        onPressed: () => _showAddProviderDialog(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l10n.settingsAddProvider),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: TesseraSpace.s3,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              TesseraRadius.md,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: TesseraSpace.s6),

                      // 模型选择入口
                      _SectionHeader(l10n.settingsSectionModelSelection),
                      const SizedBox(height: TesseraSpace.s2),
                      ListTile(
                        leading: Icon(
                          Icons.tune,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l10n.settingsModelAssignment),
                        subtitle: Text(l10n.settingsModelAssignmentSubtitle),
                        trailing: const Icon(Icons.chevron_right),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                        tileColor: theme.colorScheme.surfaceContainer,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ModelSelectionPage(),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: TesseraSpace.s8),

                      // 请求设置
                      _SectionHeader(l10n.settingsSectionRequest),
                      const SizedBox(height: TesseraSpace.s2),
                      SwitchListTile(
                        title: Text(l10n.settingsStreamEnabled),
                        subtitle: Text(l10n.settingsStreamEnabledSubtitle),
                        value: state.streamEnabled,
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .setStreamEnabled(v),
                        secondary: Icon(
                          Icons.stream_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      SwitchListTile(
                        title: Text(l10n.settingsDeepThinking),
                        subtitle: Text(l10n.settingsDeepThinkingSubtitle),
                        value: state.deepThinkingEnabled,
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .setDeepThinkingEnabled(v),
                        secondary: Icon(
                          Icons.psychology_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),

                      const SizedBox(height: TesseraSpace.s6),

                      // 语音设置
                      _SectionHeader(l10n.settingsSectionSpeech),
                      const SizedBox(height: TesseraSpace.s2),
                      SwitchListTile(
                        title: Text(l10n.settingsTtsEnabled),
                        subtitle: Text(l10n.settingsTtsEnabledSubtitle),
                        value: state.ttsEnabled,
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .setTtsEnabled(v),
                        secondary: Icon(
                          Icons.volume_up_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      SwitchListTile(
                        title: Text(l10n.settingsSttEnabled),
                        subtitle: Text(l10n.settingsSttEnabledSubtitle),
                        value: state.sttEnabled,
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .setSttEnabled(v),
                        secondary: Icon(
                          Icons.keyboard_voice_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),

                      const SizedBox(height: TesseraSpace.s6),

                      // 提示词设置
                      _SectionHeader(l10n.settingsSectionPrompt),
                      const SizedBox(height: TesseraSpace.s2),
                      SwitchListTile(
                        title: Text(l10n.settingsLightweightMode),
                        subtitle: Text(l10n.settingsLightweightModeSubtitle),
                        value: state.lightweightSystemPrompt,
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .setLightweightSystemPrompt(v),
                        secondary: Icon(
                          Icons.flash_on_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: TesseraSpace.s2),
                      SwitchListTile(
                        title: Text(l10n.settingsFableMode),
                        subtitle: Text(l10n.settingsFableModeSubtitle),
                        value: state.fableMode,
                        onChanged: (v) =>
                            ref.read(settingsProvider.notifier).setFableMode(v),
                        secondary: Icon(
                          Icons.auto_stories_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: TesseraSpace.s2),
                      _buildStyleTile(theme, state),
                      const SizedBox(height: TesseraSpace.s2),
                      _buildApproachTile(theme, state),
                      const SizedBox(height: TesseraSpace.s2),
                      _buildCustomPromptTile(theme, state),

                      const SizedBox(height: TesseraSpace.s6),

                      // 网络
                      _SectionHeader(l10n.settingsSectionNetwork),
                      const SizedBox(height: TesseraSpace.s2),
                      ListTile(
                        leading: Icon(
                          Icons.public_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l10n.settingsSectionNetwork),
                        subtitle: Text(l10n.settingsWebToolsSubtitle),
                        trailing: const Icon(Icons.chevron_right),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                        tileColor: theme.colorScheme.surfaceContainer,
                        onTap: () {
                          Navigator.of(context).pushNamed('/web-settings');
                        },
                      ),

                      const SizedBox(height: TesseraSpace.s6),

                      // 工作空间
                      _SectionHeader(l10n.settingsSectionWorkspace),
                      const SizedBox(height: TesseraSpace.s2),
                      Consumer(
                        builder: (ctx, wsRef, _) {
                          final wsState = wsRef.watch(workspaceProvider);
                          final activeName = wsState.active?.name;
                          return ListTile(
                            leading: Icon(
                              Icons.folder_outlined,
                              color: theme.colorScheme.primary,
                            ),
                            title: Text(l10n.settingsWorkspaceManage),
                            subtitle: Text(
                              activeName ?? l10n.workspaceNoneActive,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                TesseraRadius.md,
                              ),
                            ),
                            tileColor: theme.colorScheme.surfaceContainer,
                            onTap: () {
                              Navigator.of(context).pushNamed('/workspace');
                            },
                          );
                        },
                      ),

                      const SizedBox(height: TesseraSpace.s6),

                      // 额外功能（原"插件管理"）— 现在涵盖插件 + MCP 两类扩展
                      _SectionHeader(l10n.extraFeaturesTitle),
                      const SizedBox(height: TesseraSpace.s2),
                      ListTile(
                        leading: Icon(
                          Icons.extension_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l10n.pluginAppBarTitle),
                        trailing: const Icon(Icons.chevron_right),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                        tileColor: theme.colorScheme.surfaceContainer,
                        onTap: () {
                          Navigator.of(context).pushNamed('/plugins');
                        },
                      ),
                      const SizedBox(height: TesseraSpace.s2),
                      ListTile(
                        leading: Icon(
                          Icons.dns_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l10n.mcpAppBarTitle),
                        subtitle: Text(l10n.mcpShortcut),
                        trailing: const Icon(Icons.chevron_right),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                        tileColor: theme.colorScheme.surfaceContainer,
                        onTap: () {
                          Navigator.of(context).pushNamed('/mcp');
                        },
                      ),

                      const SizedBox(height: TesseraSpace.s6),

                      // --- 使用统计 ---
                      _SectionHeader(l10n.statsAppBarTitle),
                      const SizedBox(height: TesseraSpace.s2),
                      ListTile(
                        leading: Icon(
                          Icons.bar_chart_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l10n.statsShortcut),
                        trailing: const Icon(Icons.chevron_right),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                        tileColor: theme.colorScheme.surfaceContainer,
                        onTap: () {
                          Navigator.of(context).pushNamed('/stats');
                        },
                      ),

                      const SizedBox(height: TesseraSpace.s6),
                      _SectionHeader(l10n.settingsSectionAbout),
                      const SizedBox(height: TesseraSpace.s2),
                      ListTile(
                        leading: Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.primary,
                        ),
                        title: const Text('Tessera'),
                        subtitle: const Text('v1.0.0'),
                        trailing: const Icon(Icons.chevron_right),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                        tileColor: theme.colorScheme.surfaceContainer,
                        onTap: () => _showAboutDialog(context),
                      ),
                      const SizedBox(height: TesseraSpace.s3),
                      ListTile(
                        leading: Icon(
                          Icons.open_in_new,
                          color: theme.colorScheme.primary,
                        ),
                        title: const Text('GitHub'),
                        subtitle: const Text('Check out the source code'),
                        trailing: const Icon(Icons.chevron_right),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                        tileColor: theme.colorScheme.surfaceContainer,
                        onTap: () {
                          final url = Uri.parse(
                            'https://github.com/NaivG/tessera',
                          );
                          launchUrl(url, mode: LaunchMode.externalApplication);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== 语言选择器 (对话框) ====================

  Widget _buildLocaleSelector(
    ThemeData theme,
    SettingsData state,
    AppLocalizations l10n,
  ) {
    final currentLocale = state.locale;

    // 直接实例化各语言类，获取目标语言的 localeDescription 和 createdBy
    final enL10n = AppLocalizationsEn();
    final zhL10n = AppLocalizationsZh();

    final currentLabel = switch (currentLocale) {
      'zh' => zhL10n.localeDescription,
      'en' => enL10n.localeDescription,
      _ => l10n.settingsLanguageSystem,
    };

    return ListTile(
      leading: Icon(Icons.language, color: theme.colorScheme.primary),
      title: Text(l10n.settingsSectionLanguage),
      subtitle: Text(
        currentLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TesseraRadius.md),
      ),
      tileColor: theme.colorScheme.surfaceContainer,
      onTap: () =>
          _showLocaleDialog(theme, l10n, enL10n, zhL10n, currentLocale),
    );
  }

  void _showLocaleDialog(
    ThemeData theme,
    AppLocalizations l10n,
    AppLocalizations enL10n,
    AppLocalizations zhL10n,
    String currentLocale,
  ) {
    showDialog<String>(
      context: context,
      builder: (ctx) {
        return RadioGroup<String>(
          groupValue: currentLocale,
          onChanged: (v) {
            if (v != null && v != currentLocale) {
              ref.read(settingsProvider.notifier).setLocale(v);
              Navigator.pop(ctx);
            }
          },
          child: SimpleDialog(
            title: Text(l10n.settingsSectionLanguage),
            children: [
              _buildLocaleOption(
                theme,
                'system',
                l10n.settingsLanguageSystem,
                null,
                currentLocale,
              ),
              _buildLocaleOption(
                theme,
                'zh',
                zhL10n.localeDescription,
                zhL10n.createdBy,
                currentLocale,
              ),
              _buildLocaleOption(
                theme,
                'en',
                enL10n.localeDescription,
                enL10n.createdBy,
                currentLocale,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLocaleOption(
    ThemeData theme,
    String value,
    String title,
    String? subtitle,
    String currentLocale,
  ) {
    final isSelected = currentLocale == value;
    return RadioListTile<String>(
      title: Text(title),
      subtitle: subtitle != null && subtitle.isNotEmpty ? Text(subtitle) : null,
      value: value,
      selected: isSelected,
    );
  }

  // ==================== 提供商卡片 ====================

  Widget _buildProviderCard(ThemeData theme, LlmProviderConfig config) {
    final l10n = AppLocalizations.of(context)!;
    final providerId = config.id;
    final needsApiKey = LlmProviderConfig.formatNeedsApiKey(config.format);

    return Padding(
      padding: const EdgeInsets.only(bottom: TesseraSpace.s3),
      child: FlatPanel(
        padding: const EdgeInsets.all(TesseraSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 头部：格式标签 + 状态 + 操作按钮
            Row(
              children: [
                _buildFormatChip(theme, config.format),
                const SizedBox(width: TesseraSpace.s2),
                Expanded(
                  child: Text(
                    config.displayName,
                    style: TesseraTypography.titleSm(
                      color: theme.colorScheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: TesseraSpace.s1),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 20),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(l10n.settingsEdit),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        l10n.commonDelete,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ],
                  onSelected: (action) {
                    switch (action) {
                      case 'edit':
                        _showEditProviderDialog(context, providerId, config);
                        break;
                      case 'delete':
                        _confirmDeleteProvider(providerId, config);
                        break;
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: TesseraSpace.s2),

            // 配置行
            if (config.baseUrl.isNotEmpty)
              _buildInfoRow(theme, 'Base URL', config.baseUrl),
            if (config.apiKey.isNotEmpty)
              _buildInfoRow(
                theme,
                'API Key',
                '${config.apiKey.substring(0, 8)}…',
              ),
            if (!needsApiKey)
              _buildInfoRow(theme, 'API Key', l10n.settingsApiKeyOptional),

            // 模型列表
            if (config.models.isNotEmpty) ...[
              const SizedBox(height: TesseraSpace.s2),
              Text(
                l10n.settingsModelCount(config.models.length),
                style: TesseraTypography.bodyMd(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: TesseraSpace.s1),
              Wrap(
                spacing: TesseraSpace.s2,
                runSpacing: TesseraSpace.s2,
                children: config.models.map((modelInfo) {
                  return InputChip(
                    label: Text(
                      _modelChipLabel(modelInfo),
                      style: TesseraTypography.bodySm(),
                    ),
                    onDeleted: () => ref
                        .read(settingsProvider.notifier)
                        .removeModel(providerId, modelInfo.uid),
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: TesseraSpace.s1),
            // 编辑模型按钮
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ModelEditPage(providerId: providerId, config: config),
                  ),
                );
              },
              icon: const Icon(Icons.edit, size: 16),
              label: Text(l10n.settingsEditModel),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: TesseraSpace.s2,
                  vertical: TesseraSpace.s1,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 模型 Chip 的标签文本：模型ID + 类型/标签简写
  String _modelChipLabel(ModelInfo model) {
    final typeStr = model.type.shortName;
    final tagsStr = model.isOmni
        ? 'omni'
        : (model.tags.length == 1 && model.tags.first == ModelTag.text
              ? ''
              : model.tagsShortLabel);
    final suffix = tagsStr.isNotEmpty
        ? ' [$typeStr · $tagsStr]'
        : ' [$typeStr]';
    return '${model.id}$suffix';
  }

  Widget _buildFormatChip(ThemeData theme, String format) {
    final (IconData icon, Color? color) = switch (format) {
      'openai' => (Icons.auto_awesome, Colors.teal),
      'anthropic' => (Icons.psychology, Colors.deepOrange),
      'ollama' => (Icons.computer, Colors.blueGrey),
      'google' => (Icons.lightbulb, Colors.amber),
      _ => (Icons.smart_toy, null),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TesseraSpace.s2,
        vertical: TesseraSpace.s1,
      ),
      decoration: BoxDecoration(
        color: (color ?? theme.colorScheme.primary).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(TesseraRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color ?? theme.colorScheme.primary),
          const SizedBox(width: TesseraSpace.s1),
          Text(
            LlmProviderConfig.formatDisplayName(format),
            style: TesseraTypography.bodySm(
              color: color ?? theme.colorScheme.primary,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TesseraSpace.s1),
      child: Text(
        '$label: $value',
        style: TesseraTypography.bodySm(
          color: theme.colorScheme.onSurfaceVariant,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildEmptyHint(ThemeData theme, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TesseraSpace.s6),
      child: Column(
        children: [
          Icon(Icons.cloud_off, size: 40, color: theme.colorScheme.outline),
          const SizedBox(height: TesseraSpace.s2),
          Text(
            l10n.settingsEmptyProviders,
            style: TesseraTypography.bodyMd(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: TesseraSpace.s1),
          Text(
            l10n.settingsEmptyProvidersSub,
            style: TesseraTypography.bodySm(color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }

  // ==================== 对话框 ====================

  /// 添加提供商
  Future<void> _showAddProviderDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final apiKeyCtrl = TextEditingController();
    final baseUrlCtrl = TextEditingController();
    String selectedFormat = 'openai';

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            final theme = Theme.of(ctx);
            final needsApiKey = LlmProviderConfig.formatNeedsApiKey(
              selectedFormat,
            );
            return AlertDialog(
              title: Text(l10n.settingsAddProviderDialogTitle),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 格式选择
                    _DialogLabel(l10n.settingsProviderFormat),
                    const SizedBox(height: TesseraSpace.s2),
                    Wrap(
                      spacing: TesseraSpace.s2,
                      children:
                          [
                            'openai',
                            'anthropic',
                            'ollama',
                            'google',
                            'sd_api',
                          ].map((fmt) {
                            final isSel = fmt == selectedFormat;
                            return ChoiceChip(
                              label: Text(
                                LlmProviderConfig.formatDisplayName(fmt),
                              ),
                              selected: isSel,
                              onSelected: (_) {
                                setDlgState(() {
                                  selectedFormat = fmt;
                                  // 用户切换到新格式时,如果 baseUrl 仍为空,自动填入默认值
                                  if (baseUrlCtrl.text.isEmpty) {
                                    baseUrlCtrl.text =
                                        LlmProviderConfig.defaultBaseUrlFor(
                                          fmt,
                                        );
                                  }
                                });
                              },
                              visualDensity: VisualDensity.compact,
                            );
                          }).toList(),
                    ),
                    if (selectedFormat == 'sd_api') ...[
                      const SizedBox(height: TesseraSpace.s2),
                      Text(
                        l10n.settingsProviderSdApiHttpWarning,
                        style: TesseraTypography.bodySm(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                    const SizedBox(height: TesseraSpace.s4),
                    // 名称
                    _DialogLabel(l10n.settingsProviderNameLabel),
                    const SizedBox(height: TesseraSpace.s2),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        hintText: l10n.settingsProviderNameHint,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                      ),
                    ),
                    const SizedBox(height: TesseraSpace.s4),
                    // Base URL
                    _DialogLabel(l10n.settingsBaseUrl),
                    const SizedBox(height: TesseraSpace.s2),
                    TextField(
                      controller: baseUrlCtrl,
                      decoration: InputDecoration(
                        hintText: LlmProviderConfig.defaultBaseUrlFor(
                          selectedFormat,
                        ),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                      ),
                    ),
                    const SizedBox(height: TesseraSpace.s4),
                    // API Key
                    _DialogLabel(
                      needsApiKey
                          ? l10n.settingsApiKey
                          : l10n.settingsApiKeyOptional,
                    ),
                    const SizedBox(height: TesseraSpace.s2),
                    TextField(
                      controller: apiKeyCtrl,
                      obscureText: true,
                      enabled: needsApiKey,
                      decoration: InputDecoration(
                        hintText: needsApiKey
                            ? l10n.settingsApiKeyHint
                            : l10n.settingsApiKeyNotNeeded,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(TesseraRadius.md),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx, {
                      'format': selectedFormat,
                      'name': nameCtrl.text.trim(),
                      'apiKey': apiKeyCtrl.text.trim(),
                      'baseUrl': baseUrlCtrl.text.trim(),
                    });
                  },
                  child: Text(l10n.settingsProviderAdd),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      await ref
          .read(settingsProvider.notifier)
          .addProviderConfig(
            format: result['format']!,
            name: result['name']!,
            apiKey: result['apiKey']!,
            baseUrl: result['baseUrl']!,
          );
    }
  }

  /// 编辑提供商
  Future<void> _showEditProviderDialog(
    BuildContext context,
    String providerId,
    LlmProviderConfig config,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController(text: config.name);
    final apiKeyCtrl = TextEditingController(text: config.apiKey);
    final baseUrlCtrl = TextEditingController(text: config.baseUrl);

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) {
        final needsApiKey = LlmProviderConfig.formatNeedsApiKey(config.format);
        return AlertDialog(
          title: Text(l10n.settingsEditProvider(config.displayName)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DialogLabel(l10n.settingsProviderNameLabel),
                const SizedBox(height: TesseraSpace.s2),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    hintText: l10n.settingsProviderNameHint,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(TesseraRadius.md),
                    ),
                  ),
                ),
                const SizedBox(height: TesseraSpace.s4),
                _DialogLabel(l10n.settingsBaseUrl),
                const SizedBox(height: TesseraSpace.s2),
                TextField(
                  controller: baseUrlCtrl,
                  decoration: InputDecoration(
                    hintText: LlmProviderConfig.defaultBaseUrlFor(
                      config.format,
                    ),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(TesseraRadius.md),
                    ),
                  ),
                ),
                const SizedBox(height: TesseraSpace.s4),
                _DialogLabel(
                  needsApiKey
                      ? l10n.settingsApiKey
                      : l10n.settingsApiKeyOptional,
                ),
                const SizedBox(height: TesseraSpace.s2),
                TextField(
                  controller: apiKeyCtrl,
                  obscureText: true,
                  enabled: needsApiKey,
                  decoration: InputDecoration(
                    hintText: l10n.settingsApiKeyEditHint,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(TesseraRadius.md),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx, {
                  'name': nameCtrl.text.trim(),
                  'baseUrl': baseUrlCtrl.text.trim(),
                  'apiKey': apiKeyCtrl.text.trim(),
                });
              },
              child: Text(l10n.commonSave),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await ref
          .read(settingsProvider.notifier)
          .updateProviderConfig(
            providerId,
            name: result['name'],
            apiKey: result['apiKey'],
            baseUrl: result['baseUrl'],
            clearName: result['name']!.isEmpty,
            clearApiKey: result['apiKey']!.isEmpty,
            clearBaseUrl: result['baseUrl']!.isEmpty,
          );
    }
  }

  Future<void> _confirmDeleteProvider(
    String providerId,
    LlmProviderConfig config,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.settingsDeleteConfirmTitle),
        content: Text(l10n.settingsDeleteConfirm(config.displayName)),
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
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref
          .read(settingsProvider.notifier)
          .removeProviderConfig(providerId);
    }
  }

  // ==================== 回答风格 / 执行思路 预设 ====================

  Widget _buildStyleTile(ThemeData theme, SettingsData state) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      leading: Icon(
        Icons.record_voice_over_outlined,
        color: theme.colorScheme.primary,
      ),
      title: Text(l10n.settingsResponseStyleLabel),
      subtitle: Text(
        l10n.styleName(state.responseStyle),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TesseraRadius.md),
      ),
      tileColor: theme.colorScheme.surfaceContainer,
      onTap: () => _showStyleDialog(theme, state),
    );
  }

  Widget _buildApproachTile(ThemeData theme, SettingsData state) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      leading: Icon(
        Icons.psychology_outlined,
        color: theme.colorScheme.primary,
      ),
      title: Text(l10n.settingsResponseApproachLabel),
      subtitle: Text(
        l10n.approachName(state.responseApproach),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TesseraRadius.md),
      ),
      tileColor: theme.colorScheme.surfaceContainer,
      onTap: () => _showApproachDialog(theme, state),
    );
  }

  void _showStyleDialog(ThemeData theme, SettingsData state) {
    final l10n = AppLocalizations.of(context)!;
    final current = state.responseStyle;
    showDialog<ResponseStyle>(
      context: context,
      builder: (ctx) {
        return RadioGroup<ResponseStyle>(
          groupValue: current,
          onChanged: (v) {
            if (v != null && v != current) {
              ref.read(settingsProvider.notifier).setResponseStyle(v);
            }
            Navigator.pop(ctx);
          },
          child: SimpleDialog(
            title: Text(l10n.settingsResponseStyleLabel),
            children: [
              for (final s in ResponseStyle.values)
                RadioListTile<ResponseStyle>(
                  title: Text(l10n.styleName(s)),
                  subtitle: Text(
                    l10n.styleDescription(s),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  value: s,
                  selected: current == s,
                ),
            ],
          ),
        );
      },
    );
  }

  void _showApproachDialog(ThemeData theme, SettingsData state) {
    final l10n = AppLocalizations.of(context)!;
    final current = state.responseApproach;
    showDialog<ResponseApproach>(
      context: context,
      builder: (ctx) {
        return RadioGroup<ResponseApproach>(
          groupValue: current,
          onChanged: (v) {
            if (v != null && v != current) {
              ref.read(settingsProvider.notifier).setResponseApproach(v);
            }
            Navigator.pop(ctx);
          },
          child: SimpleDialog(
            title: Text(l10n.settingsResponseApproachLabel),
            children: [
              for (final a in ResponseApproach.values)
                RadioListTile<ResponseApproach>(
                  title: Text(l10n.approachName(a)),
                  subtitle: Text(
                    l10n.approachDescription(a),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  value: a,
                  selected: current == a,
                ),
            ],
          ),
        );
      },
    );
  }

  // ==================== 自定义提示词 ====================

  Widget _buildCustomPromptTile(ThemeData theme, SettingsData state) {
    final l10n = AppLocalizations.of(context)!;
    final prompt = state.userCustomPrompt;
    final hasContent = prompt.trim().isNotEmpty;

    return ListTile(
      leading: Icon(Icons.auto_awesome, color: theme.colorScheme.primary),
      title: Text(l10n.customPromptEditTitle),
      subtitle: Text(
        hasContent
            ? '${l10n.customPromptLength(prompt.length)} · ${prompt.length > 60 ? '${prompt.substring(0, 60)}…' : prompt}'
            : l10n.notSetting,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TesseraRadius.md),
      ),
      tileColor: theme.colorScheme.surfaceContainer,
      onTap: () => _showEditCustomPromptDialog(context),
    );
  }

  Future<void> _showEditCustomPromptDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.read(settingsProvider);
    final textCtrl = TextEditingController(text: state.userCustomPrompt);

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.customPromptEditTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DialogLabel(l10n.systemPrompt),
                const SizedBox(height: TesseraSpace.s2),
                Text(
                  l10n.customPromptHint,
                  style: TesseraTypography.bodySm(
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: TesseraSpace.s3),
                TextField(
                  controller: textCtrl,
                  maxLines: 8,
                  minLines: 3,
                  decoration: InputDecoration(
                    hintText: l10n.customPromptHintTemplate,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(TesseraRadius.md),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, textCtrl.text),
              child: Text(l10n.commonSave),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await ref
          .read(settingsProvider.notifier)
          .setUserCustomPrompt(result.trim());
    }
  }

  // ==================== 关于对话框 ====================

  void _showAboutDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showAboutDialog(
      context: context,
      applicationName: 'Tessera',
      applicationVersion: '1.0.0',
      applicationLegalese: '\u00a9 2026 NaivG',
      children: [
        const SizedBox(height: TesseraSpace.s2),
        Text(
          l10n.chatWelcomeSubtitle,
          style: TesseraTypography.bodyMd(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

// ==================== 辅助组件 ====================

/// 设置页面的分组标题
class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader(this.label);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TesseraSpace.s2),
      child: Text(
        label,
        style: TesseraTypography.titleLg(color: scheme.onSurface),
      ),
    );
  }
}

/// 对话框中的标签
class _DialogLabel extends StatelessWidget {
  final String label;
  const _DialogLabel(this.label);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      label,
      style: TesseraTypography.titleSm(
        color: scheme.onSurface,
      ).copyWith(fontWeight: FontWeight.w600),
    );
  }
}
