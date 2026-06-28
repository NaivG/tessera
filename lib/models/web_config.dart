// =============================================================================
// WebConfig — first-party web tools 的用户配置
//
// 字段分为四组:
//   1. 工具开关 (webFetchEnabled / webSearchEnabled)
//   2. 域名白名单模式 (useAllowlist / allowedDomains)
//   3. 请求默认值 (defaultUserAgent / defaultTimeoutSec / defaultMaxChars)
//   4. 搜索引擎设置 (searchEngineId / searchEngineOptions)
//
// `allowedDomains` 支持通配符模式:
//   - "example.com"        仅匹配 example.com
//   - "*.example.com"      匹配所有 example.com 子域
//   - "*"                  匹配所有
//
// 当 `useAllowlist == false` 时,白名单模式关闭,允许所有域名;
// 当 `useAllowlist == true` 且列表为空,默认拒绝所有。
// =============================================================================

import 'dart:convert';

class WebConfig {
  /// 是否启用 web_fetch 工具 (停用后 handler 返回 ToolResult 错误)
  final bool webFetchEnabled;

  /// 是否启用 web_search 工具
  final bool webSearchEnabled;

  /// 是否启用域名白名单模式
  ///
  /// - false: 允许所有域名(白名单列表被忽略)
  /// - true: 仅允许匹配白名单的域名;列表为空时拒绝所有
  final bool useAllowlist;

  /// 域名白名单模式,支持通配符
  final List<String> allowedDomains;

  /// 默认 User-Agent (单次调用未传 `user_agent` 参数时使用)
  final String defaultUserAgent;

  /// 默认请求超时秒数
  final int defaultTimeoutSec;

  /// web_fetch 默认最大返回字符数
  final int defaultMaxChars;

  /// 搜索引擎 id(对应 [WebSearchEngineRegistry.get])
  final String searchEngineId;

  /// 搜索引擎额外选项(如 Bing 的 mkt/cc/setlang 等)
  ///
  /// 透传给 [WebSearchEngine.search] 的 `options` 参数;
  /// 引擎未识别的键会被忽略。
  final Map<String, String> searchEngineOptions;

  const WebConfig({
    this.webFetchEnabled = true,
    this.webSearchEnabled = true,
    this.useAllowlist = false,
    this.allowedDomains = const [],
    this.defaultUserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:127.0) Gecko/20100101 Firefox/127.0 Tessera/1.0',
    this.defaultTimeoutSec = 20,
    this.defaultMaxChars = 100000,
    this.searchEngineId = 'bing',
    this.searchEngineOptions = const {'mkt': 'zh-CN', 'cc': 'CN', 'setlang': 'zh-CN'},
  });

  static const WebConfig _empty = WebConfig();

  factory WebConfig.empty() => _empty;

  WebConfig copyWith({
    bool? webFetchEnabled,
    bool? webSearchEnabled,
    bool? useAllowlist,
    List<String>? allowedDomains,
    String? defaultUserAgent,
    int? defaultTimeoutSec,
    int? defaultMaxChars,
    String? searchEngineId,
    Map<String, String>? searchEngineOptions,
  }) {
    return WebConfig(
      webFetchEnabled: webFetchEnabled ?? this.webFetchEnabled,
      webSearchEnabled: webSearchEnabled ?? this.webSearchEnabled,
      useAllowlist: useAllowlist ?? this.useAllowlist,
      allowedDomains: allowedDomains ?? this.allowedDomains,
      defaultUserAgent: defaultUserAgent ?? this.defaultUserAgent,
      defaultTimeoutSec: defaultTimeoutSec ?? this.defaultTimeoutSec,
      defaultMaxChars: defaultMaxChars ?? this.defaultMaxChars,
      searchEngineId: searchEngineId ?? this.searchEngineId,
      searchEngineOptions: searchEngineOptions ?? this.searchEngineOptions,
    );
  }

  Map<String, dynamic> toJson() => {
        'webFetchEnabled': webFetchEnabled,
        'webSearchEnabled': webSearchEnabled,
        'useAllowlist': useAllowlist,
        'allowedDomains': allowedDomains,
        'defaultUserAgent': defaultUserAgent,
        'defaultTimeoutSec': defaultTimeoutSec,
        'defaultMaxChars': defaultMaxChars,
        'searchEngineId': searchEngineId,
        'searchEngineOptions': searchEngineOptions,
      };

  factory WebConfig.fromJson(Map<String, dynamic> map) {
    final domainsRaw = map['allowedDomains'];
    final domains = domainsRaw is List
        ? domainsRaw.map((e) => e.toString()).toList()
        : const <String>[];

    final optionsRaw = map['searchEngineOptions'];
    Map<String, String> options;
    if (optionsRaw is Map) {
      options = optionsRaw.map(
        (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
      );
    } else {
      options = const {};
    }

    return WebConfig(
      webFetchEnabled: map['webFetchEnabled'] as bool? ?? true,
      webSearchEnabled: map['webSearchEnabled'] as bool? ?? true,
      useAllowlist: map['useAllowlist'] as bool? ?? false,
      allowedDomains: domains,
      defaultUserAgent: map['defaultUserAgent'] as String? ??
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:127.0) Gecko/20100101 Firefox/127.0 Tessera/1.0',
      defaultTimeoutSec: (map['defaultTimeoutSec'] as num?)?.toInt() ?? 20,
      defaultMaxChars: (map['defaultMaxChars'] as num?)?.toInt() ?? 100000,
      searchEngineId: map['searchEngineId'] as String? ?? 'bing',
      searchEngineOptions: options.isEmpty
          ? const {'mkt': 'zh-CN', 'cc': 'CN', 'setlang': 'zh-CN'}
          : options,
    );
  }

  String toRawJson() => jsonEncode(toJson());

  static WebConfig fromRawJson(String? raw) {
    if (raw == null || raw.isEmpty) return WebConfig.empty();
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return WebConfig.fromJson(decoded);
    } catch (_) {
      return WebConfig.empty();
    }
  }
}