// =============================================================================
// McpServerConfig — MCP (Model Context Protocol) 服务器配置
//
// 与 lib/models/web_config.dart 的风格保持一致 —— 纯数据 + toJson/fromJson。
//
// 字段按传输方式分组:
//   - 公共: id, name, transport, enabled
//   - stdio: command(必须绝对路径), args, cwd, env
//   - http:  url, authToken (转 Authorization: Bearer ...)
//
// 为节省 JSON 空间,空字段在序列化时省略。
// =============================================================================

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// MCP 服务器传输方式
enum McpTransport {
  /// 本地 stdio 进程(仅桌面端,Web / 移动端 v1 禁用 — 参见
  /// [McpServerConfig.isStdioSupported])
  stdio,

  /// 远程 HTTP / SSE (streamable HTTP)
  http,
}

class McpServerConfig {
  /// 唯一 ID(uuid v4)。内部禁止 "__",用于工具命名空间前缀。
  final String id;

  /// 用户可见名称 ("GitHub", "MySQL" 等)
  final String name;

  /// 传输方式
  final McpTransport transport;

  /// 是否启用。禁用时不在启动时连接,工具也不暴露给 LLM。
  final bool enabled;

  // ----- stdio -----

  /// 启动命令(必须为绝对路径,桌面端硬性要求)
  final String? command;

  /// 命令参数
  final List<String> args;

  /// 工作目录
  final String? cwd;

  /// 环境变量
  final Map<String, String> env;

  // ----- http -----

  /// 服务 URL(https://... 或 http://localhost:...)
  final String? url;

  /// Bearer token(转 "Authorization: Bearer ...")
  final String? authToken;

  const McpServerConfig({
    required this.id,
    required this.name,
    required this.transport,
    this.enabled = true,
    this.command,
    this.args = const [],
    this.cwd,
    this.env = const {},
    this.url,
    this.authToken,
  });

  McpServerConfig copyWith({
    String? id,
    String? name,
    McpTransport? transport,
    bool? enabled,
    String? command,
    List<String>? args,
    String? cwd,
    Map<String, String>? env,
    String? url,
    String? authToken,
  }) {
    return McpServerConfig(
      id: id ?? this.id,
      name: name ?? this.name,
      transport: transport ?? this.transport,
      enabled: enabled ?? this.enabled,
      command: command ?? this.command,
      args: args ?? this.args,
      cwd: cwd ?? this.cwd,
      env: env ?? this.env,
      url: url ?? this.url,
      authToken: authToken ?? this.authToken,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'name': name,
      'transport': transport.name,
      'enabled': enabled,
    };
    if (command != null && command!.isNotEmpty) {
      map['command'] = command;
    }
    if (args.isNotEmpty) {
      map['args'] = args;
    }
    if (cwd != null && cwd!.isNotEmpty) {
      map['cwd'] = cwd;
    }
    if (env.isNotEmpty) {
      map['env'] = env;
    }
    if (url != null && url!.isNotEmpty) {
      map['url'] = url;
    }
    if (authToken != null && authToken!.isNotEmpty) {
      map['authToken'] = authToken;
    }
    return map;
  }

  factory McpServerConfig.fromJson(Map<String, dynamic> map) {
    final transportStr = map['transport'] as String? ?? 'stdio';
    final transport = McpTransport.values.firstWhere(
      (t) => t.name == transportStr,
      orElse: () => McpTransport.stdio,
    );

    final argsRaw = map['args'];
    final args = argsRaw is List
        ? argsRaw.map((e) => e.toString()).toList()
        : const <String>[];

    final envRaw = map['env'];
    Map<String, String> env;
    if (envRaw is Map) {
      env = envRaw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
    } else {
      env = const {};
    }

    return McpServerConfig(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      transport: transport,
      enabled: map['enabled'] as bool? ?? true,
      command: map['command'] as String?,
      args: args,
      cwd: map['cwd'] as String?,
      env: env,
      url: map['url'] as String?,
      authToken: map['authToken'] as String?,
    );
  }

  /// 简短的展示文本(用于设置页列表)
  String describe() {
    switch (transport) {
      case McpTransport.stdio:
        return command ?? '';
      case McpTransport.http:
        return url ?? '';
    }
  }

  /// 当前平台是否支持 stdio 传输。
  ///
  /// 仅 Windows / macOS / Linux 桌面端返回 true;Web、Android、iOS 返回 false。
  /// 与 [lib/services/workspace_service.dart] 的 [WorkspaceService.isPlatformSupported]
  /// 同款检查方式(先判 `kIsWeb`,再判 `Platform.isAndroid/isIOS`)。
  ///
  /// dart:io 已经在文件顶部以 `show Platform` 形式按需引入,避免污染 web 产物。
  static bool get isStdioSupported =>
      !kIsWeb && !Platform.isAndroid && !Platform.isIOS;
}
