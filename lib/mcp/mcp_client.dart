// =============================================================================
// McpClientWrapper — 封装 mcp_dart 的 McpClient + Transport,提供 Tessera
// 需要的"配置 → 连接 → 拉取工具 → 调用 → 关闭"生命周期。
//
// 与 McpRegistry 协同:
//   - McpRegistry.connectOne() 调用本类的 connect() 拿到工具列表
//   - McpRegistry 通过 callTool() 转发工具调用
//   - 失败连接的服务其工具不暴露给 LLM
//
// 注意:本类不持久化任何状态,生命周期完全由 McpRegistry 控制。
// =============================================================================

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mcp_dart/mcp_dart.dart';

import '../models/mcp_server_config.dart';

class McpClientWrapper {
  final McpServerConfig config;

  /// 已解析的工作目录(由 McpRegistry 的 cwd resolver 在 connect 时注入)。
  /// 若不为 null,优先于 [config.cwd] 使用,以支持"cwd 留空→回退到
  /// 当前激活 workspace"的行为。
  final String? cwdOverride;

  late final McpClient _client;
  late final Transport _transport;
  List<Tool> _tools = const [];
  bool _connected = false;
  String? _lastError;

  McpClientWrapper(this.config, {this.cwdOverride});

  /// 连接服务器(必要时创建子进程或打开 HTTP 会话),
  /// 然后调用 `initialize` + `listTools` 拿到工具清单。
  ///
  /// 返回发现的工具数量。失败时抛异常,McpRegistry 会捕获并降级。
  Future<int> connect() async {
    if (config.transport == McpTransport.stdio) {
      if (!McpServerConfig.isStdioSupported) {
        // Web / Android / iOS 不支持 stdio 子进程 — 立即抛出友好错误,
        // McpRegistry._connectOneSafely 会捕获并 debugPrint,edit sheet 的
        // _onTest 也会通过 SnackBar 提示用户切换为 HTTP。
        throw StateError(
          'MCP server "${config.name}" uses stdio transport, '
          'which is not supported on this platform. '
          'Edit the server and switch to HTTP.',
        );
      }
      final command = config.command;
      if (command == null || command.isEmpty) {
        throw ArgumentError('stdio transport requires a command');
      }
      final cwd = cwdOverride ?? config.cwd;
      if (cwd == null || cwd.isEmpty) {
        // 没有显式 cwd 也没有 resolver 回退 — 启动 stdio 子进程没有可预期
        // 的工作目录,会让某些依赖 cwd 解析的 MCPserver 直接失败。
        throw StateError(
          'MCP server "${config.name}" has no working directory. '
          'Set cwd in the server config or activate a workspace.',
        );
      }
      _transport = StdioClientTransport(
        StdioServerParameters(
          command: command,
          args: config.args,
          workingDirectory: cwd,
          environment: config.env.isEmpty ? null : config.env,
        ),
      );
    } else {
      final url = config.url;
      if (url == null || url.isEmpty) {
        throw ArgumentError('http transport requires a url');
      }
      final headers = <String, String>{};
      final token = config.authToken;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      _transport = StreamableHttpClientTransport(
        Uri.parse(url),
        opts: StreamableHttpClientTransportOptions(
          requestInit: headers.isEmpty ? null : {'headers': headers},
        ),
      );
    }

    _client = McpClient(
      const Implementation(name: 'tessera', version: '0.1.0'),
    );
    _client.onerror = (Error e) {
      _lastError = e.toString();
      debugPrint('[MCP ${config.name}] error: $e');
    };
    _client.onclose = () {
      _connected = false;
      debugPrint('[MCP ${config.name}] closed');
    };

    await _client.connect(_transport);

    final result = await _client.listTools();
    _tools = result.tools;
    _connected = true;
    return _tools.length;
  }

  /// 调用某个 MCP 工具(原始名,不含 serverId 前缀)。
  Future<CallToolResult> callTool(
    String toolName,
    Map<String, dynamic> arguments,
  ) {
    return _client.callTool(
      CallToolRequest(name: toolName, arguments: arguments),
    );
  }

  /// 该服务器提供的工具列表(原始 Tool 对象)。
  List<Tool> get tools => _tools;

  bool get isConnected => _connected;

  String? get lastError => _lastError;

  Future<void> close() async {
    if (!_connected) {
      // 某些传输可能在 connect 失败时未标记 connected 但仍需关闭;
      // 但 mcp_dart 在 connect 内部失败时会调用 close(),这里保守处理。
      return;
    }
    try {
      await _client.close();
    } catch (e) {
      debugPrint('[MCP ${config.name}] close failed: $e');
    }
    _connected = false;
    _tools = const [];
  }
}
