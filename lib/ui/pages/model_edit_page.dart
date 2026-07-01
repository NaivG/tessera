// =============================================================================
// ModelEditPage · Tessera v1
//
// 编辑模型页面：
//   - 带自动补全的模型 ID 输入框（从 API 获取所有模型 ID）
//   - 添加图标按钮
//   - 已添加模型列表（可选中/删除）
//   - 当从自动补全下拉中选择已有模型时，自动从 API 获取模型信息，
//     并弹出类型与标签选择对话框供用户确认后添加。
// 设计稿：docs/zh/design-system.md §4 (model-edit 行)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tessera/l10n/app_localizations.dart';

import '../../l10n/model_localization.dart';
import '../../models/llm_provider_config.dart';
import '../../models/model_info.dart';
import '../../utils/model_context_defaults.dart';
import '../../llm/provider_factory.dart';
import '../../providers/providers.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/flat_panel.dart';
import '../widgets/minimal_top_bar.dart';

/// 编辑模型页面
///
/// 替代原先的"添加模型"对话框，提供完整的模型编辑界面：
/// - 带自动补全的模型 ID 输入框（从 API 获取所有模型 ID）
/// - 添加图标按钮
/// - 已添加模型列表（可选中/删除）
///
/// 当从自动补全下拉中选择已有模型时，自动从 API 获取模型信息，
/// 并弹出类型与标签选择对话框供用户确认后添加。
class ModelEditPage extends ConsumerStatefulWidget {
  final String providerId;
  final LlmProviderConfig config;

  const ModelEditPage({
    super.key,
    required this.providerId,
    required this.config,
  });

  @override
  ConsumerState<ModelEditPage> createState() => _ModelEditPageState();
}

class _ModelEditPageState extends ConsumerState<ModelEditPage> {
  List<ModelInfo>? _allModels;
  bool _isLoadingModels = false;

  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _searchController.addListener(_onSearchChanged);
    _fetchModels();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
    });
  }

  SettingsData get _settings => ref.watch(settingsProvider);

  LlmProviderConfig get _config {
    final cfg = _settings.providerConfigs.where(
      (c) => c.id == widget.providerId,
    ).firstOrNull;
    return cfg ?? widget.config;
  }

  Future<void> _fetchModels() async {
    if (_isLoadingModels) return;
    setState(() => _isLoadingModels = true);
    try {
      final provider = ProviderFactory.get(widget.config.format);
      final models = await provider.listAvailableModels(
        apiKey: widget.config.apiKey,
        baseUrl: widget.config.baseUrl,
      );
      if (mounted) {
        setState(() {
          _allModels = models;
          _isLoadingModels = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _allModels = [];
          _isLoadingModels = false;
        });
      }
    }
  }

  Iterable<String> _getSuggestions(String query) {
    if (_allModels == null || _allModels!.isEmpty) return const [];
    if (query.isEmpty) return _allModels!.map((m) => m.id);
    final lower = query.toLowerCase();
    return _allModels!
        .where((m) => m.id.toLowerCase().contains(lower))
        .map((m) => m.id);
  }

  // ==================== 模型操作 ====================

  /// 从自动补全下拉中选中了一个模型 ID
  Future<void> _onModelSelected(String modelId) async {
    final trimmed = modelId.trim();
    if (trimmed.isEmpty) return;

    // 优先使用已缓存的模型信息
    ModelInfo? existing = _allModels?.cast<ModelInfo?>().firstWhere(
      (m) => m!.id == trimmed,
      orElse: () => null,
    );

    ModelInfo? fetchedInfo;
    if (existing != null) {
      fetchedInfo = existing;
    } else {
      fetchedInfo = await _fetchModelInfo(trimmed);
    }

    if (mounted) {
      _showTypeTagDialog(trimmed, fetchedInfo);
    }
  }

  /// 点击添加按钮
  Future<void> _onAddPressed(String modelId) async {
    final trimmed = modelId.trim();
    if (trimmed.isEmpty) return;

    // 优先使用已缓存的模型信息
    ModelInfo? cached = _allModels?.cast<ModelInfo?>().firstWhere(
      (m) => m!.id == trimmed,
      orElse: () => null,
    );

    ModelInfo? fetchedInfo;
    if (cached != null) {
      fetchedInfo = cached;
    } else {
      fetchedInfo = await _fetchModelInfo(trimmed);
    }

    if (mounted) {
      _showTypeTagDialog(trimmed, fetchedInfo);
    }
  }

  /// 删除模型
  Future<void> _onDeleteModel(String modelUid) async {
    final model = _config.models.firstWhere(
      (m) => m.uid == modelUid,
      orElse: () => ModelInfo(id: ''),
    );
    if (model.id.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.modelEditDeleteTitle),
        content: Text(l10n.modelEditDeleteConfirm(model.id)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.commonDelete,
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(settingsProvider.notifier).removeModel(
        widget.providerId,
        modelUid,
      );
    }
  }

  // ==================== API 调用 ====================

  Future<ModelInfo?> _fetchModelInfo(String modelId) async {
    try {
      final provider = ProviderFactory.get(_config.format);
      return await provider.getModelInfo(
        modelId,
        apiKey: _config.apiKey,
        baseUrl: _config.baseUrl,
      );
    } catch (_) {
      return null;
    }
  }

  // ==================== 类型/标签对话框 ====================

  /// 弹出模型类型与标签选择对话框
  ///
  /// [modelId] 模型 ID（只读展示）
  /// [fetchedInfo] 从 API 获取到的模型信息，用于预填充类型与标签；
  ///   为 null 时使用默认值（text 类型 + text 标签）
  Future<void> _showTypeTagDialog(
    String modelId,
    ModelInfo? fetchedInfo,
  ) async {
    final l10n = AppLocalizations.of(context)!;

    ModelType selectedType = fetchedInfo?.type ?? ModelType.text;
    final selectedTags = <ModelTag>{};
    if (fetchedInfo != null) {
      selectedTags.addAll(fetchedInfo.tags);
    }
    // LLM 类型至少要有一个 text 标签
    if (selectedType == ModelType.text && selectedTags.isEmpty) {
      selectedTags.add(ModelTag.text);
    }

    // contextWindow：API → 默认值表（getContextWindow 内置 fallback 128K）
    final controllerCtxWindow = TextEditingController(
      text: (fetchedInfo?.contextWindow ?? getContextWindow(modelId))
          .toString(),
    );

    final result = await showDialog<ModelInfo>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            final isLLM = selectedType == ModelType.text;
            final theme = Theme.of(ctx);

            return AlertDialog(
              title: Text(l10n.modelEditAddModelDialogTitle(modelId)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 模型 ID（只读）
                    _DialogLabel(l10n.modelEditModelIdLabel),
                    const SizedBox(height: TesseraSpace.s1),
                    Text(
                      modelId,
                      style: TesseraTypography.bodyMd(
                        color: theme.colorScheme.onSurface,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),

                    const SizedBox(height: TesseraSpace.s5),

                    // 类型选择
                    _DialogLabel(l10n.modelEditModelTypeLabel),
                    const SizedBox(height: TesseraSpace.s2),
                    Wrap(
                      spacing: TesseraSpace.s2,
                      runSpacing: TesseraSpace.s2,
                      children: ModelType.values.map((t) {
                        final isSel = t == selectedType;
                        return ChoiceChip(
                          label: Text(
                            l10n.modelTypeName(t),
                            style: TesseraTypography.bodySm(),
                          ),
                          selected: isSel,
                          onSelected: (_) {
                            setDlgState(() {
                              selectedType = t;
                              if (t != ModelType.text) {
                                // 非 LLM 类型的模型更专职，不需要模态标签
                                selectedTags.clear();
                              } else {
                                // LLM 类型默认至少包含 text 标签
                                if (selectedTags.isEmpty) {
                                  selectedTags.add(ModelTag.text);
                                }
                              }
                            });
                          },
                          visualDensity: VisualDensity.compact,
                        );
                      }).toList(),
                    ),

                    // 标签选择（仅 LLM 类型）
                    if (isLLM) ...[
                      const SizedBox(height: TesseraSpace.s4),
                      _DialogLabel(l10n.modelEditModalTagsLabel),
                      const SizedBox(height: TesseraSpace.s2),
                      Wrap(
                        spacing: TesseraSpace.s2,
                        runSpacing: TesseraSpace.s2,
                        children: ModelTag.values.map((tag) {
                          final isSel = selectedTags.contains(tag);
                          return FilterChip(
                            label: Text(
                              l10n.modelTagName(tag),
                              style: TesseraTypography.bodySm(),
                            ),
                            selected: isSel,
                            onSelected: (v) {
                              setDlgState(() {
                                if (v) {
                                  selectedTags.add(tag);
                                } else {
                                  // 至少保留 text 标签
                                  if (tag != ModelTag.text ||
                                      selectedTags.length > 1) {
                                    selectedTags.remove(tag);
                                  }
                                }
                              });
                            },
                            visualDensity: VisualDensity.compact,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: TesseraSpace.s2),
                      Text(
                        l10n.modelEditSelectedTags(
                          selectedTags
                              .map((t) => l10n.modelTagName(t))
                              .join(' + '),
                        ),
                        style: TesseraTypography.bodySm(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],

                    // 上下文窗口设置
                    const SizedBox(height: TesseraSpace.s5),
                    _DialogLabel('上下文窗口 (Tokens)'),
                    const SizedBox(height: TesseraSpace.s2),
                    TextField(
                      controller: controllerCtxWindow,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: '默认 128K (128000)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            TesseraRadius.sm,
                          ),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: TesseraSpace.s3,
                          vertical: TesseraSpace.s2 + TesseraSpace.s0,
                        ),
                      ),
                    ),

                    // 从 API 获取到信息的提示
                    if (fetchedInfo != null) ...[
                      const SizedBox(height: TesseraSpace.s3),
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 14,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(width: TesseraSpace.s1),
                          Expanded(
                            child: Text(
                              l10n.modelEditApiInfoFetched,
                              style: TesseraTypography.bodySm(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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
                    final ctxWinText = controllerCtxWindow.text.trim();
                    final int? ctxWin = ctxWinText.isNotEmpty
                        ? int.tryParse(ctxWinText)
                        : null;
                    Navigator.pop(
                      ctx,
                      ModelInfo(
                        id: modelId,
                        type: selectedType,
                        tags: isLLM ? selectedTags.toList() : [],
                        contextWindow: ctxWin,
                      ),
                    );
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
      await ref.read(settingsProvider.notifier).addModel(
        widget.providerId,
        result,
      );
    }
  }

  // ==================== 构建 UI ====================

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final config = _config;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            MinimalTopBar(
              title: l10n.modelEditAppBarTitle(config.displayName),
              showBackButton: true,
            ),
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
                      // ===== 添加模型区域 =====
                      Text(
                        l10n.modelEditAddModel,
                        style: TesseraTypography.titleLg(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: TesseraSpace.s2),

                      // 自动补全输入框
                      if (_isLoadingModels && _allModels == null)
                        _buildLoadingField(theme)
                      else
                        _buildAutocompleteField(theme),

                      const SizedBox(height: TesseraSpace.s6),

                      // ===== 已添加模型列表 =====
                      Text(
                        l10n.modelEditAddedModels(config.models.length),
                        style: TesseraTypography.titleLg(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: TesseraSpace.s2),

                      if (config.models.isEmpty)
                        _buildEmptyModels(theme)
                      else
                        ...config.models.map(
                          (model) => _buildModelCard(theme, model),
                        ),

                      const SizedBox(height: TesseraSpace.s4),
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

  /// 加载中的输入框
  Widget _buildLoadingField(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    return TextField(
      enabled: false,
      decoration: InputDecoration(
        hintText: l10n.modelEditFetching,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TesseraRadius.md),
        ),
        isDense: true,
        suffixIcon: Padding(
          padding: const EdgeInsets.all(TesseraSpace.s3),
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
    );
  }

  /// 搜索输入框 + 内联建议列表
  ///
  /// 替代原先的 [Autocomplete] 组件，将建议列表作为内联元素嵌入页面中，
  /// 避免 [Autocomplete] 的 [Overlay] 悬浮下拉遮挡下方内容。
  Widget _buildAutocompleteField(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    final suggestions = _getSuggestions(_searchQuery).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: l10n.modelEditSearchHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TesseraRadius.md),
            ),
            isDense: true,
            suffixIcon: IconButton(
              icon: Icon(Icons.add_circle, color: theme.colorScheme.primary),
              onPressed: () => _onAddPressed(_searchController.text),
              tooltip: l10n.modelEditAddTooltip,
            ),
          ),
          onSubmitted: (value) => _onAddPressed(value),
        ),

        // 内联建议列表
        if (suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TesseraSpace.s1),
            child: FlatPanel(
              padding: EdgeInsets.zero,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: suggestions.length,
                  itemBuilder: (context, index) {
                    final id = suggestions[index];
                    return InkWell(
                      onTap: () => _onSuggestionTap(id),
                      borderRadius: index == suggestions.length - 1
                          ? const BorderRadius.vertical(
                              bottom: Radius.circular(TesseraRadius.lg),
                            )
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TesseraSpace.s3,
                          vertical: TesseraSpace.s2 + TesseraSpace.s0,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.smart_toy_outlined, size: 18),
                            const SizedBox(width: TesseraSpace.s2),
                            Expanded(
                              child: Text(
                                id,
                                style: TesseraTypography.bodyMd(
                                  color: theme.colorScheme.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// 点击内联建议项
  Future<void> _onSuggestionTap(String modelId) async {
    // 清空输入框并隐藏建议列表
    _searchController.clear();
    // 去掉焦点以收起键盘（可选）
    _searchFocusNode.unfocus();
    await _onModelSelected(modelId);
  }

  /// 空模型列表提示
  Widget _buildEmptyModels(ThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TesseraSpace.s6),
      child: Column(
        children: [
          Icon(
            Icons.model_training,
            size: 40,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: TesseraSpace.s2),
          Text(
            l10n.modelEditNoModels,
            style: TesseraTypography.bodyMd(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: TesseraSpace.s1),
          Text(
            l10n.modelEditAddPrompt,
            style: TesseraTypography.bodySm(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  /// 单个模型卡片
  Widget _buildModelCard(ThemeData theme, ModelInfo model) {
    final l10n = AppLocalizations.of(context)!;
    final isSd = _config.format == 'sd_api';
    return Padding(
      padding: const EdgeInsets.only(bottom: TesseraSpace.s2),
      child: FlatPanel(
        padding: const EdgeInsets.symmetric(
          horizontal: TesseraSpace.s3,
          vertical: TesseraSpace.s2 + TesseraSpace.s0,
        ),
        child: Row(
          children: [
            // 模型类型图标
            _buildModelTypeIcon(theme, model.type),
            const SizedBox(width: TesseraSpace.s3 - 2),
            // 模型 ID + 类型/标签描述
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    model.id,
                    style: TesseraTypography.bodyMd(
                      color: theme.colorScheme.onSurface,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: TesseraSpace.s0 + 2),
                  Text(
                    _modelMetaLabel(model),
                    style: TesseraTypography.bodySm(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (isSd && model.generationParams != null) ...[
                    const SizedBox(height: TesseraSpace.s1),
                    Text(
                      _genParamsSummary(model.generationParams!),
                      style: TesseraTypography.bodySm(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // SD 专属：编辑生成参数
            if (isSd)
              IconButton(
                icon: Icon(
                  Icons.tune,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                onPressed: () => _onEditGenParams(model),
                tooltip: l10n.modelEditGenerationParamsTitle,
                visualDensity: VisualDensity.compact,
              ),
            // 操作按钮
            IconButton(
              icon: Icon(
                Icons.delete_outline,
                size: 20,
                color: theme.colorScheme.error,
              ),
              onPressed: () => _onDeleteModel(model.uid),
              tooltip: l10n.modelEditDeleteTooltip,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  /// 概要显示已配置的 SD 参数
  String _genParamsSummary(Map<String, dynamic> params) {
    final bits = <String>[];
    final cp = params['checkpoint_name'] as String?;
    if (cp != null && cp.isNotEmpty) bits.add(cp);
    final sampler = params['sampler_name'] as String?;
    if (sampler != null && sampler.isNotEmpty) bits.add(sampler);
    final sched = params['scheduler'] as String?;
    if (sched != null && sched.isNotEmpty) bits.add(sched);
    if (params['enable_hr'] == true) {
      final ds = params['denoising_strength'];
      final dsStr = ds is num ? ds.toStringAsFixed(2) : null;
      final hrLabel = dsStr != null
          ? 'HR×${params['hr_scale'] ?? 2}·DS $dsStr'
          : 'HR×${params['hr_scale'] ?? 2}';
      bits.add(hrLabel);
    }
    return bits.join(' · ');
  }

  /// 弹出 SD 生成参数编辑对话框
  Future<void> _onEditGenParams(ModelInfo model) async {
    final l10n = AppLocalizations.of(context)!;
    final initial = Map<String, dynamic>.from(model.generationParams ?? const {});
    // 用 Local clone 以便取消时不写入
    final draft = Map<String, dynamic>.from(initial);

    final samplerCtrl = TextEditingController(
      text: initial['sampler_name']?.toString() ?? 'Euler',
    );
    final schedulerCtrl = TextEditingController(
      text: initial['scheduler']?.toString() ?? 'Automatic',
    );
    final checkpointCtrl = TextEditingController(
      text: initial['checkpoint_name']?.toString() ?? '',
    );
    final hrScaleCtrl = TextEditingController(
      text: (initial['hr_scale'] ?? 2).toString(),
    );
    final hrUpscalerCtrl = TextEditingController(
      text: initial['hr_upscaler']?.toString() ?? 'R-ESRGAN 4x+ Anime6B',
    );
    final denoisingStrengthCtrl = TextEditingController(
      text: (initial['denoising_strength'] ?? 0.5).toString(),
    );
    var enableHr = initial['enable_hr'] == true;
    var restoreFaces = initial['restore_faces'] == true;
    var tiling = initial['tiling'] == true;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              title: Text(l10n.modelEditGenerationParamsTitle),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.modelEditGenerationParamsSubtitle,
                      style: TesseraTypography.bodySm(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: TesseraSpace.s4),
                    _DialogLabel(l10n.modelEditGenParamCheckpoint),
                    const SizedBox(height: TesseraSpace.s1),
                    TextField(
                      controller: checkpointCtrl,
                      decoration: InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            TesseraRadius.md,
                          ),
                        ),
                        hintText: 'e.g. waiIllustriousSDXL_v170',
                      ),
                    ),
                    const SizedBox(height: TesseraSpace.s3),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _DialogLabel(l10n.modelEditGenParamSampler),
                              const SizedBox(height: TesseraSpace.s1),
                              TextField(
                                controller: samplerCtrl,
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      TesseraRadius.md,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: TesseraSpace.s3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _DialogLabel(l10n.modelEditGenParamScheduler),
                              const SizedBox(height: TesseraSpace.s1),
                              TextField(
                                controller: schedulerCtrl,
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      TesseraRadius.md,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TesseraSpace.s3),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.modelEditGenParamEnableHr),
                      value: enableHr,
                      onChanged: (v) => setDlgState(() => enableHr = v),
                    ),
                    if (enableHr) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _DialogLabel(l10n.modelEditGenParamHrScale),
                                const SizedBox(height: TesseraSpace.s1),
                                TextField(
                                  controller: hrScaleCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        TesseraRadius.md,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: TesseraSpace.s3),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _DialogLabel(l10n.modelEditGenParamHrUpscaler),
                                const SizedBox(height: TesseraSpace.s1),
                                TextField(
                                  controller: hrUpscalerCtrl,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        TesseraRadius.md,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: TesseraSpace.s3),
                      _DialogLabel(l10n.modelEditGenParamDenoisingStrength),
                      const SizedBox(height: TesseraSpace.s1),
                      TextField(
                        controller: denoisingStrengthCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              TesseraRadius.md,
                            ),
                          ),
                          hintText: '0.0 – 1.0 (default 0.5)',
                        ),
                      ),
                      const SizedBox(height: TesseraSpace.s3),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.modelEditGenParamRestoreFaces),
                      value: restoreFaces,
                      onChanged: (v) => setDlgState(() => restoreFaces = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.modelEditGenParamTiling),
                      value: tiling,
                      onChanged: (v) => setDlgState(() => tiling = v),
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
                    draft['sampler_name'] = samplerCtrl.text.trim();
                    draft['scheduler'] = schedulerCtrl.text.trim();
                    draft['checkpoint_name'] = checkpointCtrl.text.trim();
                    draft['enable_hr'] = enableHr;
                    draft['restore_faces'] = restoreFaces;
                    draft['tiling'] = tiling;
                    if (enableHr) {
                      draft['hr_scale'] =
                          double.tryParse(hrScaleCtrl.text.trim()) ?? 2;
                      draft['hr_upscaler'] = hrUpscalerCtrl.text.trim();
                      draft['denoising_strength'] =
                          double.tryParse(denoisingStrengthCtrl.text.trim()) ??
                              0.5;
                    } else {
                      draft.remove('hr_scale');
                      draft.remove('hr_upscaler');
                      draft.remove('denoising_strength');
                    }
                    Navigator.pop(ctx, draft);
                  },
                  child: Text(l10n.commonSave),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      final updated = model.copyWith(generationParams: result);
      await ref
          .read(settingsProvider.notifier)
          .updateModel(widget.providerId, model.uid, updated);
    }
  }

  /// 模型类型对应的小图标
  Widget _buildModelTypeIcon(ThemeData theme, ModelType type) {
    final (IconData icon, Color color) = switch (type) {
      ModelType.text => (Icons.text_fields, Colors.indigo),
      ModelType.image => (Icons.image, Colors.teal),
      ModelType.video => (Icons.movie, Colors.deepOrange),
      ModelType.speech => (Icons.multitrack_audio, Colors.pink),
      ModelType.embedding => (Icons.grid_view, Colors.blueGrey),
      ModelType.ranking => (Icons.sort, Colors.brown),
    };

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(TesseraRadius.sm),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }

  /// 模型元信息描述文本，如 "LLM · 文本+视觉"
  String _modelMetaLabel(ModelInfo model) {
    final l10n = AppLocalizations.of(context)!;
    final typeLabel = l10n.modelTypeName(model.type);
    if (model.type != ModelType.text) return typeLabel;
    if (model.tags.isEmpty) return typeLabel;
    return '$typeLabel · ${model.tags.map((t) => l10n.modelTagName(t)).join("+")}';
  }
}

// ==================== 辅助组件 ====================

class _DialogLabel extends StatelessWidget {
  final String text;

  const _DialogLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      text,
      style: TesseraTypography.titleSm(color: scheme.onSurface).copyWith(
        fontWeight: FontWeight.w600,
      ),
    );
  }
}