// =============================================================================
// McpRegistry — MCP 服务器的运行时注册表。
//
// 设计:
//   - 工厂单例,严格镜像 lib/plugin/plugin_registry.dart:38-45 的 _internal 模式
//     (避免与 mcp_dart 的传输生命周期通过 Riverpod Notifier 打架)。
//   - 持有所有已配置的 McpServerConfig + 已连接的 McpClientWrapper
//   - 启动时由 ChatNotifier.init() 拉取配置 → connectAllEnabled → registerTo
//
// 行为:
//   - 工具名通过 `{serverId}__{toolName}` 命名空间化避免冲突
//   - 失败连接的服务其工具不暴露(registerTo 只读已连接的 client)
//   - 调用错误通过 ToolResult(isError:true) 透传给 LLM
//
// =============================================================================

import 'package:flutter/foundation.dart';

import '../core/tool_registry.dart';
import '../models/mcp_server_config.dart';
import '../models/tool.dart';
import 'mcp_client.dart';
import 'mcp_tool_adapter.dart';

class McpRegistry {
  // ---------------------------------------------------------------------------
  // 单例
  // ---------------------------------------------------------------------------

  McpRegistry._internal();
  static final McpRegistry _instance = McpRegistry._internal();
  factory McpRegistry() => _instance;

  // ---------------------------------------------------------------------------
  // 内部状态
  // ---------------------------------------------------------------------------

  /// 所有已配置的 MCP 服务器(configId → config)
  final Map<String, McpServerConfig> _configs = {};

  /// 已成功连接并通过 listTools 的客户端(configId → wrapper)
  final Map<String, McpClientWrapper> _clients = {};

  /// 工具名(带 serverId 前缀) → configId,用于分发调用
  final Map<String, String> _toolOwners = {};

  /// cwd 解析器:对 cwd 留空的 server 返回回退路径(通常是当前激活
  /// workspace 的 rootPath)。由 ChatNotifier.build() 注入,确保所有
  /// `connectOne` 调用(无论来自 MCP 编辑表、MCP 页面还是 chat 同步)
  /// 都走同一套回退逻辑。
  String? Function(McpServerConfig)? _cwdResolver;

  /// 最近一次 registerTo 注册到的 ToolRegistry;null 表示尚未注册。
  /// 仅追踪一个实例(chat provider 持有单例 _toolRegistry)。
  ToolRegistry? _registeredTo;

  /// 当前注册到 _registeredTo 中的命名空间工具名集合。
  /// registerTo 重入时据此清掉已下线 server 的过时 handler。
  final Set<String> _registeredToolNames = {};

  // ---------------------------------------------------------------------------
  // 配置加载与连接
  // ---------------------------------------------------------------------------

  /// 从持久层拉取的最新配置同步到内部缓存。
  ///
  /// 注:已连接但不在新列表里的服务器会断开。
  Future<void> loadFrom(List<McpServerConfig> configs) async {
    _configs
      ..clear()
      ..addEntries(configs.map((c) => MapEntry(c.id, c)));

    // 断开已不在新配置里的客户端
    final removedIds = _clients.keys
        .where((id) => !_configs.containsKey(id))
        .toList();
    for (final id in removedIds) {
      await disconnect(id);
    }
  }

  /// 并发连接所有 enabled 的服务器(eagerError:false,单点失败不阻塞)。
  ///
  /// 同步收敛:先断开当前已连接但不在 enabled 集合里的 wrapper
  /// (典型场景:用户把 server 从 enabled 切到 disabled,或被删除后 _configs 残留)。
  /// 已存在且仍 enabled 的连接不会被这条路径断开。
  Future<void> connectAllEnabled() async {
    final enabledIds = _configs.values
        .where((c) => c.enabled)
        .map((c) => c.id)
        .toSet();
    final stale = _clients.keys.where((id) => !enabledIds.contains(id)).toList();
    for (final id in stale) {
      await disconnect(id);
    }

    final targets = _configs.values.where((c) => c.enabled).toList();
    await Future.wait(targets.map(_connectOneSafely), eagerError: false);
  }

  /// 测试或重新连接单个服务器;替换已有 wrapper。
  /// 抛出异常时由调用方负责展示。
  ///
  /// [cwdOverride]: 直接指定工作目录,跳过 resolver。若提供,优先于
  /// `config.cwd` 与 `_cwdResolver`。
  Future<int> connectOne(McpServerConfig config, {String? cwdOverride}) async {
    await _disconnectIfPresent(config.id);
    final resolved = cwdOverride ?? _resolveCwd(config);
    final wrapper = McpClientWrapper(config, cwdOverride: resolved);
    final count = await wrapper.connect();
    _clients[config.id] = wrapper;
    _rebuildToolOwners();
    return count;
  }

  /// 安装/移除全局 cwd resolver。ChatNotifier 在 build() 注入,
  /// 让所有 stdio server 在 cwd 留空时自动回退到当前激活 workspace。
  void setCwdResolver(String? Function(McpServerConfig)? resolver) {
    _cwdResolver = resolver;
  }

  /// 解析 server 的最终工作目录:cwdOverride > config.cwd > resolver。
  /// 返回 null 表示所有路径都不可用,`McpClientWrapper.connect()` 会抛错。
  String? _resolveCwd(McpServerConfig config) {
    if (config.cwd != null && config.cwd!.isNotEmpty) return config.cwd;
    return _cwdResolver?.call(config);
  }

  Future<void> _connectOneSafely(McpServerConfig config) async {
    try {
      await connectOne(config);
      debugPrint(
        '[McpRegistry] connected "${config.name}" '
        '(${_clients[config.id]?.tools.length ?? 0} tools)',
      );
    } catch (e) {
      debugPrint('[McpRegistry] failed to connect "${config.name}": $e');
    }
  }

  /// 断开某个服务器并清理其工具映射。
  Future<void> disconnect(String serverId) async {
    await _disconnectIfPresent(serverId);
    _clients.remove(serverId);
    _toolOwners.removeWhere((_, owner) => owner == serverId);
  }

  Future<void> _disconnectIfPresent(String serverId) async {
    final wrapper = _clients.remove(serverId);
    if (wrapper != null) {
      try {
        await wrapper.close();
      } catch (e) {
        debugPrint('[McpRegistry] close "$serverId" failed: $e');
      }
    }
  }

  /// 重新构建工具 → serverId 的索引(配置变更后调用)。
  void _rebuildToolOwners() {
    _toolOwners.clear();
    for (final entry in _clients.entries) {
      final cfg = _configs[entry.key];
      if (cfg == null) continue;
      for (final tool in entry.value.tools) {
        final namespaced = _namespace(cfg.id, tool.name);
        _toolOwners[namespaced] = cfg.id;
      }
    }
  }

  /// 拼接命名空间工具名:`{serverId}__{toolName}`
  String _namespace(String serverId, String toolName) {
    return '${serverId}__$toolName';
  }

  // ---------------------------------------------------------------------------
  // ToolRegistry 集成
  // ---------------------------------------------------------------------------

  /// 已连接服务器的工具定义(供 LLM 看到 + 注入到 _currentTools)。
  List<ToolDefinition> get allEnabledToolDefinitions {
    final out = <ToolDefinition>[];
    for (final entry in _clients.entries) {
      final cfg = _configs[entry.key];
      if (cfg == null) continue;
      final wrapper = entry.value;
      for (final tool in wrapper.tools) {
        final namespaced = _namespace(cfg.id, tool.name);
        final paramsJson = tool.inputSchema.toJson();
        out.add(
          ToolDefinition(
            name: namespaced,
            description: '[mcp:${cfg.name}] ${tool.description ?? ''}'.trim(),
            parameters: _parametersFromSchema(paramsJson),
            tags: {'mcp', cfg.id},
            capabilities: {'mcp.${cfg.id}.${tool.name}'},
          ),
        );
      }
    }
    return out;
  }

  /// 把 MCP 的 JSON Schema 节点转换成 Tessera ToolDefinition 期望的
  /// `{propName: {type, description, required, ...}}` 平铺形式。
  ///
  /// Tessera 的 ToolDefinition.to*Schema() 内部会调用 normalizeProperty,
  /// 所以我们这里尽量保留原始字段(type / description / required 等)。
  Map<String, dynamic> _parametersFromSchema(Map<String, dynamic> schema) {
    final props = schema['properties'];
    if (props is! Map) return const {};
    final required = (schema['required'] as List?)?.cast<String>() ?? const [];
    final out = <String, dynamic>{};
    for (final entry in props.entries) {
      final value = entry.value;
      if (value is Map) {
        final m = Map<String, dynamic>.from(value);
        if (required.contains(entry.key)) {
          m['required'] = true;
        }
        out[entry.key.toString()] = m;
      }
    }
    return out;
  }

  /// 把所有 MCP 工具注册到 [ToolRegistry]。
  ///
  /// 每个工具的 handler:
  ///   - 校验 owner 存在 + 已连接
  ///   - 用 unnamespaced 名转发到 wrapper.callTool
  ///   - 把 CallToolResult 通过 convertMcpResult 转 ToolResult
  ///
  /// 自清理:每次调用前先 unregister 之前注册过但当前不再启用的 handler,
  /// 防止禁用/删除 server 后 stale handler 仍残留在 registry。
  void registerTo(ToolRegistry registry) {
    // 切换到新的 ToolRegistry:把旧的全清掉。
    final previous = _registeredTo;
    if (previous != null && !identical(previous, registry)) {
      for (final name in _registeredToolNames) {
        previous.unregister(name);
      }
      _registeredToolNames.clear();
    }
    _registeredTo = registry;

    // 计算当前应在线的命名空间集合。
    final currentNames = <String>{
      for (final def in allEnabledToolDefinitions) def.name,
    };

    // 移除上次注册过、但已不在 current 中的 handler(server 被禁用/删除)。
    final stale = _registeredToolNames
        .where((n) => !currentNames.contains(n))
        .toList();
    for (final name in stale) {
      registry.unregister(name);
    }

    // 注册当前启用集合。
    for (final def in allEnabledToolDefinitions) {
      registry.register(def, (call) async {
        final ownerId = _toolOwners[call.name];
        if (ownerId == null) {
          return ToolResult(
            toolCallId: call.id,
            content: 'MCP tool not found: ${call.name}',
            isError: true,
          );
        }
        final wrapper = _clients[ownerId];
        if (wrapper == null || !wrapper.isConnected) {
          final name = _configs[ownerId]?.name ?? ownerId;
          return ToolResult(
            toolCallId: call.id,
            content: 'MCP server "$name" is not connected',
            isError: true,
          );
        }
        try {
          final unnamespaced = call.name.split('__').last;
          final mcpResult = await wrapper.callTool(
            unnamespaced,
            call.arguments,
          );
          return await convertMcpResult(call.id, mcpResult);
        } catch (e) {
          return ToolResult(
            toolCallId: call.id,
            content: 'MCP call failed: $e',
            isError: true,
          );
        }
      });
    }

    // 同步跟踪集合。
    _registeredToolNames
      ..clear()
      ..addAll(currentNames);
  }

  // ---------------------------------------------------------------------------
  // 管理 API(供 UI 调用)
  // ---------------------------------------------------------------------------

  List<McpServerConfig> get allConfigs => _configs.values.toList();

  McpServerConfig? getConfig(String id) => _configs[id];

  /// 当前已连接的客户端(管理页状态徽章用)
  McpClientWrapper? getClient(String id) => _clients[id];

  bool isConnected(String id) => _clients[id]?.isConnected ?? false;

  int connectedToolCount(String id) => _clients[id]?.tools.length ?? 0;

  /// 关闭所有连接并清空状态。
  Future<void> reset() async {
    for (final id in _clients.keys.toList()) {
      await _disconnectIfPresent(id);
    }
    _clients.clear();
    _configs.clear();
    _toolOwners.clear();
    // 同步清掉注册表中的 MCP handler 与跟踪集合,避免下次 init 时拿到 stale 名。
    final reg = _registeredTo;
    if (reg != null) {
      for (final name in _registeredToolNames) {
        reg.unregister(name);
      }
    }
    _registeredToolNames.clear();
    _registeredTo = null;
  }
}
