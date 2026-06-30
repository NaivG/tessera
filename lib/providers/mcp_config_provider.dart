import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/mcp_server_config.dart';
import '../services/settings_service.dart';
import 'settings_service_provider.dart';

// =============================================================================
// McpConfigNotifier — MCP 服务器配置的 Riverpod 状态。
//
// 仅持久化用户的配置列表;
// 实际的连接生命周期由 McpRegistry 持有(避免与 mcp_dart 的传输生命周期
// 被打断)。
//
// 调用 [load] 完成首次加载(在 TesseraApp.initState 中触发,与
// webConfigProvider 同样的链式启动)。
// =============================================================================

class McpConfigNotifier extends Notifier<List<McpServerConfig>> {
  late final SettingsService _service;

  @override
  List<McpServerConfig> build() {
    _service = ref.read(settingsServiceProvider);
    return const [];
  }

  /// 从持久层加载最新配置
  ///
  /// 在 Web / 移动端加载时,对所有 stdio 条目强制 enabled=false(in-memory),但
  /// 不写回持久层 —— 这样用户在桌面端打开同一份 shared_preferences 时,
  /// 原配置仍按 enabled=true 连接,实现"跨设备无数据丢失"的回退。
  Future<void> load() async {
    final raw = await _service.getMcpServers();
    final supported = McpServerConfig.isStdioSupported;
    state = List.unmodifiable(raw.map((c) {
      if (!supported && c.transport == McpTransport.stdio && c.enabled) {
        return c.copyWith(enabled: false);
      }
      return c;
    }));
  }

  /// 整体覆盖保存(单条 JSON blob,镜像 loadProviderConfigs 的模式)
  Future<void> save(List<McpServerConfig> configs) async {
    state = List.unmodifiable(configs);
    await _service.setMcpServers(configs);
  }

  /// 添加或更新一条配置(按 id 匹配)
  Future<void> upsert(McpServerConfig config) async {
    final next = [...state];
    final idx = next.indexWhere((c) => c.id == config.id);
    if (idx >= 0) {
      next[idx] = config;
    } else {
      next.add(config);
    }
    await save(next);
  }

  /// 删除一条配置
  Future<void> delete(String id) async {
    final next = state.where((c) => c.id != id).toList();
    await save(next);
  }

  /// 切换 enabled 状态
  Future<void> setEnabled(String id, bool enabled) async {
    final next = state
        .map((c) => c.id == id ? c.copyWith(enabled: enabled) : c)
        .toList();
    await save(next);
  }
}

/// 全局 MCP 配置 Provider
final mcpConfigProvider =
    NotifierProvider<McpConfigNotifier, List<McpServerConfig>>(
      McpConfigNotifier.new,
    );
