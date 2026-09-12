import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/llm_provider_config.dart';
import '../models/mcp_server_config.dart';
import '../models/model_selection_config.dart';
import '../models/web_config.dart';

/// 设置服务 — 基于 shared_preferences 的用户偏好管理
class SettingsService {
  SharedPreferences? _prefs;

  // 键名常量
  static const _keyProviderConfigs = 'provider_configs';
  static const _keyThemeMode = 'theme_mode';
  static const _keyTtsEnabled = 'tts_enabled';
  static const _keySttEnabled = 'stt_enabled';
  static const _keyStreamEnabled = 'stream_enabled';
  static const _keyDeepThinkingEnabled = 'deep_thinking_enabled';
  static const _keyModelSelectionConfig = 'model_selection_config';
  static const _keyUserCustomPrompt = 'user_custom_prompt';
  static const _keyLightweightSystemPrompt = 'lightweight_system_prompt';
  static const _keyFableMode = 'fable_mode';
  static const _keyResponseStyle = 'response_style';
  static const _keyResponseApproach = 'response_approach';
  static const _keyLocale = 'locale';
  static const _keyContextWindowOverrides = 'context_window_overrides';
  static const _keyWebConfig = 'web_config';
  static const _keyMcpServers = 'mcp_servers';

  Future<SharedPreferences> get _store async {
    if (_prefs != null) return _prefs!;
    _prefs = await SharedPreferences.getInstance();
    return _prefs!;
  }

  // --- 提供商配置列表 ---

  /// 加载所有提供商配置
  Future<List<LlmProviderConfig>> loadProviderConfigs() async {
    final raw = (await _store).getString(_keyProviderConfigs);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => LlmProviderConfig.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 保存所有提供商配置
  Future<void> saveProviderConfigs(List<LlmProviderConfig> configs) async {
    final raw = jsonEncode(configs.map((e) => e.toJson()).toList());
    await (await _store).setString(_keyProviderConfigs, raw);
  }

  // --- 主题 ---

  Future<String> getThemeMode() async =>
      (await _store).getString(_keyThemeMode) ?? 'system';

  Future<void> setThemeMode(String mode) async =>
      (await _store).setString(_keyThemeMode, mode);

  // --- 语音 ---

  Future<bool> isTtsEnabled() async =>
      (await _store).getBool(_keyTtsEnabled) ?? false;

  Future<void> setTtsEnabled(bool enabled) async =>
      (await _store).setBool(_keyTtsEnabled, enabled);

  Future<bool> isSttEnabled() async =>
      (await _store).getBool(_keySttEnabled) ?? false;

  Future<void> setSttEnabled(bool enabled) async =>
      (await _store).setBool(_keySttEnabled, enabled);

  // --- 流式传输 ---

  Future<bool> isStreamEnabled() async =>
      (await _store).getBool(_keyStreamEnabled) ?? true;

  Future<void> setStreamEnabled(bool enabled) async =>
      (await _store).setBool(_keyStreamEnabled, enabled);

  // --- 深度思考 ---

  Future<bool> isDeepThinkingEnabled() async =>
      (await _store).getBool(_keyDeepThinkingEnabled) ?? false;

  Future<void> setDeepThinkingEnabled(bool enabled) async =>
      (await _store).setBool(_keyDeepThinkingEnabled, enabled);

  // --- 模型选择配置 ---

  /// 加载模型选择配置，无保存数据时返回空配置
  Future<ModelSelectionConfig> loadModelSelectionConfig() async {
    final raw = (await _store).getString(_keyModelSelectionConfig);
    if (raw == null || raw.isEmpty) return ModelSelectionConfig.empty();
    try {
      return ModelSelectionConfig.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return ModelSelectionConfig.empty();
    }
  }

  /// 保存模型选择配置
  Future<void> saveModelSelectionConfig(ModelSelectionConfig config) async {
    final raw = jsonEncode(config.toJson());
    await (await _store).setString(_keyModelSelectionConfig, raw);
  }

  // --- 轻量模式 ---

  Future<bool> isLightweightSystemPrompt() async =>
      (await _store).getBool(_keyLightweightSystemPrompt) ?? false;

  Future<void> setLightweightSystemPrompt(bool v) async =>
      (await _store).setBool(_keyLightweightSystemPrompt, v);

  // --- Fable 模式 ---

  Future<bool> isFableMode() async =>
      (await _store).getBool(_keyFableMode) ?? false;

  Future<void> setFableMode(bool v) async =>
      (await _store).setBool(_keyFableMode, v);

  // --- 回答风格预设 (Response Style) ---

  /// 读取对话风格预设的 enum 名称;未保存时返回 'original'
  Future<String> getResponseStyle() async =>
      (await _store).getString(_keyResponseStyle) ?? 'original';

  /// 保存对话风格预设的 enum 名称
  Future<void> setResponseStyle(String name) async =>
      (await _store).setString(_keyResponseStyle, name);

  // --- 执行思路预设 (Response Approach) ---

  /// 读取执行思路预设的 enum 名称;未保存时返回 'original'
  Future<String> getResponseApproach() async =>
      (await _store).getString(_keyResponseApproach) ?? 'original';

  /// 保存执行思路预设的 enum 名称
  Future<void> setResponseApproach(String name) async =>
      (await _store).setString(_keyResponseApproach, name);

  // --- 用户自定义 Prompt ---

  /// 读取用户自定义系统提示词
  Future<String> getUserCustomPrompt() async =>
      (await _store).getString(_keyUserCustomPrompt) ?? '';

  /// 保存用户自定义系统提示词
  Future<void> setUserCustomPrompt(String prompt) async =>
      (await _store).setString(_keyUserCustomPrompt, prompt);

  // --- 用户档案 ---

  static const _keyUserDisplayName = 'user_display_name';
  static const _keyUserAlias = 'user_alias';
  static const _keyUserRole = 'user_role';
  static const _keyUserPreferences = 'user_preferences';
  static const _keyUserFacts = 'user_facts';
  static const _keyUserAvatarPath = 'user_avatar_path';

  Future<String> getUserDisplayName() async =>
      (await _store).getString(_keyUserDisplayName) ?? '';

  Future<void> setUserDisplayName(String v) async =>
      (await _store).setString(_keyUserDisplayName, v);

  Future<String> getUserAlias() async =>
      (await _store).getString(_keyUserAlias) ?? '';

  Future<void> setUserAlias(String v) async =>
      (await _store).setString(_keyUserAlias, v);

  Future<String> getUserRole() async =>
      (await _store).getString(_keyUserRole) ?? '';

  Future<void> setUserRole(String v) async =>
      (await _store).setString(_keyUserRole, v);

  Future<String> getUserPreferences() async =>
      (await _store).getString(_keyUserPreferences) ?? '';

  Future<void> setUserPreferences(String v) async =>
      (await _store).setString(_keyUserPreferences, v);

  Future<String> getUserFacts() async =>
      (await _store).getString(_keyUserFacts) ?? '';

  Future<void> setUserFacts(String v) async =>
      (await _store).setString(_keyUserFacts, v);

  Future<String?> getUserAvatarPath() async =>
      (await _store).getString(_keyUserAvatarPath);

  Future<void> setUserAvatarPath(String? v) async {
    if (v == null || v.isEmpty) {
      await (await _store).remove(_keyUserAvatarPath);
    } else {
      await (await _store).setString(_keyUserAvatarPath, v);
    }
  }

  // --- 语言 ---

  Future<String> getLocale() async =>
      (await _store).getString(_keyLocale) ?? 'system';

  Future<void> setLocale(String locale) async =>
      (await _store).setString(_keyLocale, locale);

  // --- 上下文窗口覆盖 ---

  /// 获取所有上下文窗口手动覆盖值
  Future<Map<String, int>> getContextWindowOverrides() async {
    final raw = (await _store).getString(_keyContextWindowOverrides);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  /// 保存所有上下文窗口手动覆盖值
  Future<void> setContextWindowOverrides(Map<String, int> overrides) async {
    final raw = jsonEncode(overrides);
    await (await _store).setString(_keyContextWindowOverrides, raw);
  }

  // --- Web 工具配置 (web_fetch / web_search) ---

  /// 读取 WebConfig;未保存或损坏时返回空配置
  Future<WebConfig> getWebConfig() async {
    final raw = (await _store).getString(_keyWebConfig);
    return WebConfig.fromRawJson(raw);
  }

  /// 保存 WebConfig(单条 JSON blob,整体覆盖)
  Future<void> setWebConfig(WebConfig config) async {
    await (await _store).setString(_keyWebConfig, config.toRawJson());
  }

  // --- MCP 服务器配置 (std.io + http) ---

  /// 读取所有 MCP 服务器配置;未保存时返回空列表。
  Future<List<McpServerConfig>> getMcpServers() async {
    final raw = (await _store).getString(_keyMcpServers);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => McpServerConfig.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 保存所有 MCP 服务器配置(单条 JSON blob,整体覆盖)
  Future<void> setMcpServers(List<McpServerConfig> configs) async {
    final raw = jsonEncode(configs.map((c) => c.toJson()).toList());
    await (await _store).setString(_keyMcpServers, raw);
  }

  // --- 清除 ---

  Future<void> clearAll() async => (await _store).clear();
}
