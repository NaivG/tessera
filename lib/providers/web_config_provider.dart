import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/web_config.dart';
import '../services/settings_service.dart';
import 'settings_service_provider.dart';

// =============================================================================
// WebConfigNotifier — 第一方 web 工具 (web_fetch / web_search) 的配置状态
//
// 仅持久化用户的开关、白名单、默认参数。
// 运行时再通过 [WebNetworkPolicy] 做域名/SSRF 校验。
//
// 调用 [load] 完成首次加载(在 SettingsNotifier.load 内链式调用,避免竞态)。
// =============================================================================

class WebConfigNotifier extends Notifier<WebConfig> {
  late final SettingsService _service;

  @override
  WebConfig build() {
    _service = ref.read(settingsServiceProvider);
    return WebConfig.empty();
  }

  /// 从持久层加载最新配置
  Future<void> load() async {
    final cfg = await _service.getWebConfig();
    state = cfg;
  }

  // ---------------------------------------------------------------------------
  // 工具开关
  // ---------------------------------------------------------------------------

  Future<void> setWebFetchEnabled(bool v) async {
    state = state.copyWith(webFetchEnabled: v);
    await _service.setWebConfig(state);
  }

  Future<void> setWebSearchEnabled(bool v) async {
    state = state.copyWith(webSearchEnabled: v);
    await _service.setWebConfig(state);
  }

  // ---------------------------------------------------------------------------
  // 白名单
  // ---------------------------------------------------------------------------

  Future<void> setUseAllowlist(bool v) async {
    state = state.copyWith(useAllowlist: v);
    await _service.setWebConfig(state);
  }

  Future<void> setAllowedDomains(List<String> domains) async {
    final cleaned = domains
        .map((d) => d.trim())
        .where((d) => d.isNotEmpty)
        .toList();
    state = state.copyWith(allowedDomains: cleaned);
    await _service.setWebConfig(state);
  }

  Future<void> addAllowedDomain(String pattern) async {
    final trimmed = pattern.trim();
    if (trimmed.isEmpty) return;
    if (state.allowedDomains.contains(trimmed)) return;
    await setAllowedDomains([...state.allowedDomains, trimmed]);
  }

  Future<void> removeAllowedDomain(String pattern) async {
    final next = [...state.allowedDomains]..remove(pattern);
    await setAllowedDomains(next);
  }

  // ---------------------------------------------------------------------------
  // 请求默认值
  // ---------------------------------------------------------------------------

  Future<void> setDefaultUserAgent(String v) async {
    final trimmed = v.trim();
    state = state.copyWith(defaultUserAgent: trimmed.isEmpty
        ? WebConfig.empty().defaultUserAgent
        : trimmed);
    await _service.setWebConfig(state);
  }

  Future<void> setDefaultTimeoutSec(int v) async {
    state = state.copyWith(defaultTimeoutSec: v.clamp(1, 600));
    await _service.setWebConfig(state);
  }

  Future<void> setDefaultMaxChars(int v) async {
    state = state.copyWith(defaultMaxChars: v.clamp(1000, 10 * 1024 * 1024));
    await _service.setWebConfig(state);
  }

  // ---------------------------------------------------------------------------
  // 搜索引擎
  // ---------------------------------------------------------------------------

  Future<void> setSearchEngine(String id) async {
    state = state.copyWith(searchEngineId: id);
    await _service.setWebConfig(state);
  }

  Future<void> setSearchEngineOptions(Map<String, String> options) async {
    final cleaned = <String, String>{};
    options.forEach((k, v) {
      final key = k.trim();
      if (key.isEmpty) return;
      cleaned[key] = v;
    });
    state = state.copyWith(searchEngineOptions: cleaned);
    await _service.setWebConfig(state);
  }

  Future<void> setSearchEngineOption(String key, String value) async {
    final next = Map<String, String>.from(state.searchEngineOptions);
    if (value.isEmpty) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    await setSearchEngineOptions(next);
  }

  // ---------------------------------------------------------------------------
  // 重置
  // ---------------------------------------------------------------------------

  Future<void> resetToDefaults() async {
    state = WebConfig.empty();
    await _service.setWebConfig(state);
  }
}

/// 全局 WebConfig Provider
final webConfigProvider =
    NotifierProvider<WebConfigNotifier, WebConfig>(WebConfigNotifier.new);