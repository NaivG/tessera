// =============================================================================
// UserProfilePage · Tessera v1
//
// 用户档案页面 — 编辑用户基础信息。
// 信息将注入系统提示的 Block 2 (User Profile & Long‑Term Memory)，
// 用于 AI 个性化回复。
// 设计稿：docs/zh/design-system.md §4 (profile 行)
// =============================================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:tessera/l10n/app_localizations.dart';

import '../../providers/providers.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/flat_panel.dart';
import '../widgets/minimal_top_bar.dart';
import '../widgets/subtle_action.dart';

/// 用户档案页面 — 编辑用户基础信息
///
/// 信息将注入系统提示的 Block 2 (User Profile & Long‑Term Memory)，
/// 用于 AI 个性化回复。
class UserProfilePage extends ConsumerStatefulWidget {
  const UserProfilePage({super.key});

  @override
  ConsumerState<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends ConsumerState<UserProfilePage> {
  late final TextEditingController _displayNameCtrl;
  late final TextEditingController _aliasCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _preferencesCtrl;
  late final TextEditingController _factsCtrl;

  bool _saving = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(settingsProvider);
    _displayNameCtrl = TextEditingController(text: state.userDisplayName);
    _aliasCtrl = TextEditingController(text: state.userAlias);
    _roleCtrl = TextEditingController(text: state.userRole);
    _preferencesCtrl = TextEditingController(text: state.userPreferences);
    _factsCtrl = TextEditingController(text: state.userFacts);

    // 监听变更标记
    for (final ctrl in [
      _displayNameCtrl,
      _aliasCtrl,
      _roleCtrl,
      _preferencesCtrl,
      _factsCtrl,
    ]) {
      ctrl.addListener(_onFieldChanged);
    }
  }

  void _onFieldChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  @override
  void dispose() {
    for (final ctrl in [
      _displayNameCtrl,
      _aliasCtrl,
      _roleCtrl,
      _preferencesCtrl,
      _factsCtrl,
    ]) {
      ctrl.removeListener(_onFieldChanged);
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(settingsProvider.notifier).setUserProfile(
        displayName: _displayNameCtrl.text.trim(),
        alias: _aliasCtrl.text.trim(),
        role: _roleCtrl.text.trim(),
        preferences: _preferencesCtrl.text.trim(),
        facts: _factsCtrl.text.trim(),
      );
      setState(() => _hasChanges = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.profileSavedSnackbar),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.profileUnsavedDialogTitle),
        content: Text(
          AppLocalizations.of(context)!.profileUnsavedDialogContent,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(context)!.profileLeave),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(settingsProvider);
    final hasAnyContent =
        state.userDisplayName.isNotEmpty ||
        state.userAlias.isNotEmpty ||
        state.userRole.isNotEmpty ||
        state.userPreferences.isNotEmpty ||
        state.userFacts.isNotEmpty;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) navigator.pop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              MinimalTopBar(
                title: AppLocalizations.of(context)!.profileAppBarTitle,
                showBackButton: true,
                actions: [
                  if (_hasChanges)
                    TextButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: TesseraSpace.s4,
                              height: TesseraSpace.s4,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _saving
                                  ? AppLocalizations.of(context)!.profileSaving
                                  : AppLocalizations.of(context)!.profileSave,
                            ),
                    ),
                ],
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
                        // 页面说明
                        _buildInfoCard(theme),
                        const SizedBox(height: TesseraSpace.s4),

                        // 头像
                        _buildAvatarCard(theme, state.userAvatarPath),
                        const SizedBox(height: TesseraSpace.s4),

                        // 基本信息
                        _SectionHeader(
                          AppLocalizations.of(context)!.profileSectionBasic,
                        ),
                        const SizedBox(height: TesseraSpace.s3),
                        _buildTextField(
                          controller: _displayNameCtrl,
                          label: AppLocalizations.of(context)!.profileDisplayName,
                          hint: AppLocalizations.of(context)!.profileDisplayNameHint,
                          icon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: TesseraSpace.s3),
                        _buildTextField(
                          controller: _aliasCtrl,
                          label: AppLocalizations.of(context)!.profileAlias,
                          hint: AppLocalizations.of(context)!.profileAliasHint,
                          icon: Icons.alternate_email_outlined,
                        ),
                        const SizedBox(height: TesseraSpace.s3),
                        _buildTextField(
                          controller: _roleCtrl,
                          label: AppLocalizations.of(context)!.profileRole,
                          hint: AppLocalizations.of(context)!.profileRoleHint,
                          icon: Icons.work_outline,
                        ),

                        const SizedBox(height: TesseraSpace.s6),

                        // 个性化信息
                        _SectionHeader(
                          AppLocalizations.of(context)!
                              .profileSectionPersonalization,
                        ),
                        const SizedBox(height: TesseraSpace.s3),
                        _buildTextField(
                          controller: _preferencesCtrl,
                          label: AppLocalizations.of(context)!.profilePreferences,
                          hint: AppLocalizations.of(context)!
                              .profilePreferencesHint,
                          icon: Icons.tune_outlined,
                          maxLines: 4,
                        ),
                        const SizedBox(height: TesseraSpace.s3),
                        _buildTextField(
                          controller: _factsCtrl,
                          label: AppLocalizations.of(context)!.profileFacts,
                          hint: AppLocalizations.of(context)!.profileFactsHint,
                          icon: Icons.fact_check_outlined,
                          maxLines: 4,
                        ),

                        const SizedBox(height: TesseraSpace.s6),

                        // 底部操作
                        SubtleAction(
                          label: _saving
                              ? AppLocalizations.of(context)!.profileSaving
                              : AppLocalizations.of(context)!
                                  .profileSaveButton,
                          icon: _saving
                              ? null
                              : Icons.save,
                          kind: SubtleActionKind.primary,
                          onPressed: _saving ? null : _save,
                          enabled: !_saving,
                          expanded: true,
                        ),
                        const SizedBox(height: TesseraSpace.s2),

                        // 清除按钮
                        if (hasAnyContent)
                          SubtleAction(
                            label: AppLocalizations.of(context)!
                                .profileClearButton,
                            icon: Icons.delete_outline,
                            kind: SubtleActionKind.destructive,
                            onPressed: _confirmClear,
                            expanded: true,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(ThemeData theme) {
    return FlatPanel(
      background: theme.colorScheme.surfaceContainer,
      padding: const EdgeInsets.all(TesseraSpace.s4),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: TesseraSpace.s3),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.profileInfoCard,
              style: TesseraTypography.bodySm(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarCard(ThemeData theme, String? avatarPath) {
    final l10n = AppLocalizations.of(context)!;
    final hasAvatar = avatarPath != null && avatarPath.isNotEmpty;

    return FlatPanel(
      padding: const EdgeInsets.all(TesseraSpace.s4),
      child: Row(
        children: [
          // 头像预览
          InkWell(
            borderRadius: BorderRadius.circular(TesseraRadius.pill),
            onTap: () => _showAvatarSheet(hasAvatar),
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.surfaceContainerHigh,
              ),
              clipBehavior: Clip.antiAlias,
              child: hasAvatar
                  ? Image.file(
                      File(avatarPath),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.person,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  : Icon(
                      Icons.person,
                      size: 48,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
            ),
          ),
          const SizedBox(width: TesseraSpace.s4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.account_circle_outlined,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: TesseraSpace.s2),
                    Text(
                      l10n.profileAvatar,
                      style: TesseraTypography.bodyMd(
                        color: theme.colorScheme.primary,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: TesseraSpace.s2),
                Text(
                  l10n.profileAvatarHint,
                  style: TesseraTypography.bodySm(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: TesseraSpace.s3),
                Wrap(
                  spacing: TesseraSpace.s2,
                  children: [
                    SubtleAction(
                      label: l10n.profileChangeAvatar,
                      icon: Icons.image_outlined,
                      kind: SubtleActionKind.secondary,
                      onPressed: _pickAvatar,
                    ),
                    if (hasAvatar)
                      SubtleAction(
                        label: l10n.profileRemoveAvatar,
                        icon: Icons.delete_outline,
                        kind: SubtleActionKind.destructive,
                        onPressed: _removeAvatar,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAvatarSheet(bool hasAvatar) async {
    final l10n = AppLocalizations.of(context)!;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: Text(
                hasAvatar
                    ? l10n.profileChangeAvatar
                    : l10n.profileChangeAvatar,
              ),
              onTap: () => Navigator.pop(ctx, 'pick'),
            ),
            if (hasAvatar)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(ctx).colorScheme.error,
                ),
                title: Text(
                  l10n.profileRemoveAvatar,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: Text(l10n.commonCancel),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'pick') {
      await _pickAvatar();
    } else if (action == 'remove') {
      await _removeAvatar();
    }
  }

  final _imagePicker = ImagePicker();

  Future<void> _pickAvatar() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );
      if (picked == null) return;
      if (!mounted) return;

      // 读取并按需缩放（>256 缩到 256，否则原图使用）
      final bytes = await File(picked.path).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw Exception('decode failed');
      }

      img.Image output = decoded;
      const int maxSide = 256;
      if (decoded.width > maxSide || decoded.height > maxSide) {
        output = img.copyResize(
          decoded,
          width: decoded.width >= decoded.height ? maxSide : null,
          height: decoded.height > decoded.width ? maxSide : null,
          interpolation: img.Interpolation.cubic,
        );
      }

      final appDir = await getApplicationDocumentsDirectory();
      final avatarFile = File(p.join(appDir.path, 'avatar.png'));
      await avatarFile.writeAsBytes(img.encodePng(output));

      await ref
          .read(settingsProvider.notifier)
          .setUserAvatarPath(avatarFile.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.profileAvatarPickError(e.toString()))),
      );
    }
  }

  Future<void> _removeAvatar() async {
    await ref.read(settingsProvider.notifier).setUserAvatarPath(null);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    int maxLines = 1,
  }) {
    final theme = Theme.of(context);
    return FlatPanel(
      padding: const EdgeInsets.all(TesseraSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: theme.colorScheme.primary),
                const SizedBox(width: TesseraSpace.s2),
              ],
              Text(
                label,
                style: TesseraTypography.bodyMd(
                  color: theme.colorScheme.primary,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: TesseraSpace.s2),
          TextField(
            controller: controller,
            maxLines: maxLines,
            minLines: 1,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TesseraTypography.bodySm(
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.6,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(TesseraRadius.sm),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: TesseraSpace.s3,
                vertical: TesseraSpace.s2 + TesseraSpace.s0,
              ),
              isDense: true,
            ),
            style: TesseraTypography.bodyMd(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClear() async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.profileClearDialogTitle),
        content: Text(AppLocalizations.of(context)!.profileClearDialogContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              AppLocalizations.of(context)!.commonClear,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _displayNameCtrl.clear();
      _aliasCtrl.clear();
      _roleCtrl.clear();
      _preferencesCtrl.clear();
      _factsCtrl.clear();
      setState(() => _hasChanges = true);
    }
  }
}

// ==================== 辅助组件 ====================

class _SectionHeader extends StatelessWidget {
  final String text;

  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TesseraSpace.s2),
      child: Text(
        text,
        style: TesseraTypography.titleLg(color: scheme.onSurface),
      ),
    );
  }
}