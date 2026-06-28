// =============================================================================
// web_tools — 第一方 web_fetch / web_search 工具
//
// 注册方式与 workspace_tools 一致:
//   registerWebTools(registry, configResolver: () => ref.read(webConfigProvider));
//
// 两个工具都遵循同一组前置校验(由 [WebNetworkPolicy] 完成):
//   - URL 必须是 http(s),无空白
//   - host 在白名单内(若启用)
//   - SSRF 防护:host 不能解析到私有 / 回环 IP
//
// web_fetch 的内容处理规则(从原 Lua 插件移植):
//   - text/html / application/xhtml+xml / text/xml → html2md.convert()
//   - text/plain / application/json 原样返回
//   - 缺失 CT 且 body 较小(<64KB)且起始像 HTML → 视为 HTML
//   - 其他(image/* / pdf / zip / octet-stream)→ 拒绝并提示 format=raw
//   - HTML body > 5MB → 拒绝转换,提示 format=raw
//   - 输出 > maxChars → 截断并附加 [TRUNCATED: x of y chars shown]
//
// web_search 通过 [WebSearchEngineRegistry] 调用具体引擎;目前内置
// Bing(默认 / fallback)、DuckDuckGo、Baidu 三个实现,后续可注入更多。
// 输出 markdown 编号列表。
// =============================================================================

import 'dart:async';
import 'dart:io';

import 'package:html2md/html2md.dart' as html2md;
import 'package:http/http.dart' as http;

import '../models/message.dart';
import '../models/tool.dart';
import '../models/web_config.dart';
import 'tool_registry.dart';
import 'web_network_policy.dart';
import 'web_search_engine.dart';

// -----------------------------------------------------------------------------
// 默认值
// -----------------------------------------------------------------------------

const int _defaultMaxHtmlBytes = 5 * 1024 * 1024; // 5 MB

/// markdown 模式下放行的 content-type 前缀(小写)
const List<String> _safeMarkdownPrefixes = [
  'text/html',
  'application/xhtml',
  'text/xml',
  'text/plain',
  'application/json',
];

// -----------------------------------------------------------------------------
// Tool definitions
// -----------------------------------------------------------------------------

/// 抓取 URL 内容,自动识别 text/html 转 Markdown
const webFetchTool = ToolDefinition(
  name: 'web_fetch',
  description:
      'Fetch a URL and return its content. text/html is automatically '
      'converted to Markdown; text/plain and application/json are returned '
      'as-is; binary content is rejected (use format="raw" to fetch bytes). '
      'JavaScript is NOT executed (no SPA support).',
  tags: {'web'},
  capabilities: {'web.fetch'},
  parameters: {
    'url': {
      'type': 'string',
      'description':
          'Target URL, must start with http:// or https:// and contain no whitespace.',
      'required': true,
    },
    'format': {
      'type': 'string',
      'description':
          'Output format: "markdown" (default, HTML→Markdown) or "raw" (skip conversion).',
      'required': false,
    },
    'max_chars': {
      'type': 'integer',
      'description':
          'Maximum return characters (>=1). Default from settings; truncated output is annotated.',
      'required': false,
    },
    'timeout': {
      'type': 'integer',
      'description': 'Request timeout in seconds. Default from settings.',
      'required': false,
    },
    'headers': {
      'type': 'object',
      'description':
          'Additional HTTP request headers as key→value map (e.g. {Cookie: "..."}).',
      'required': false,
    },
    'user_agent': {
      'type': 'string',
      'description': 'Override the default User-Agent.',
      'required': false,
    },
  },
);

/// 调用搜索引擎(支持 Bing、DuckDuckGo、Baidu;在 Settings → Network 选择)
const webSearchTool = ToolDefinition(
  name: 'web_search',
  description:
      'Search the web and return up to 10 results per call. Output is a '
      'markdown numbered list of {title, link, snippet}. Configure the '
      'active search engine and options in Settings → Network.',
  tags: {'web'},
  capabilities: {'web.search'},
  parameters: {
    'query': {
      'type': 'string',
      'description': 'Search query string.',
      'required': true,
    },
    'count': {
      'type': 'integer',
      'description':
          'Number of results to return (1-20). Defaults to 10.',
      'required': false,
    },
    'engine': {
      'type': 'string',
      'description':
          'Search engine id override (default from settings).',
      'required': false,
    },
    'options': {
      'type': 'object',
      'description':
          'Engine-specific options as key→value map '
          '(e.g. for Bing: {mkt: "zh-CN", cc: "CN", setlang: "zh-CN"}).',
      'required': false,
    },
  },
);

// -----------------------------------------------------------------------------
// Shared http.Client (避免每次请求新建 socket pool)
// -----------------------------------------------------------------------------

final http.Client _client = http.Client();

// -----------------------------------------------------------------------------
// Public registration
// -----------------------------------------------------------------------------

/// 把当前 WebConfig 暴露给 handler 的闭包签名
typedef WebConfigResolver = WebConfig Function();

/// 注册 web_fetch / web_search 到 [ToolRegistry]。
///
/// [configResolver] 在每次工具调用时被调用,获取最新的 [WebConfig] —— 这样
/// 用户在设置页面调整白名单 / 开关后,下一次工具调用即生效,无需重启。
///
/// [engines] 可选,默认使用 [WebSearchEngineRegistry.instance]。
void registerWebTools(
  ToolRegistry registry, {
  required WebConfigResolver configResolver,
  WebSearchEngineRegistry? engines,
}) {
  final engineRegistry = engines ?? WebSearchEngineRegistry.instance;

  registry.register(
    webFetchTool,
    (call) => _handleFetch(call, configResolver),
  );
  registry.register(
    webSearchTool,
    (call) => _handleSearch(call, configResolver, engineRegistry),
  );
}

// =============================================================================
// web_fetch handler
// =============================================================================

Future<ToolResult> _handleFetch(
  ToolCall call,
  WebConfigResolver configResolver,
) async {
  final config = configResolver();
  if (!config.webFetchEnabled) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch is disabled in Settings → Network.',
    );
  }

  // 1. 解析 url
  final rawUrl = (call.arguments['url'] as String? ?? '').trim();
  if (rawUrl.isEmpty) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'Missing required parameter "url".',
    );
  }
  if (rawUrl.contains(RegExp(r'\s'))) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'url must not contain whitespace.',
    );
  }
  final Uri uri;
  try {
    uri = Uri.parse(rawUrl);
  } catch (e) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'Invalid url: $e',
    );
  }
  if (uri.scheme != 'http' && uri.scheme != 'https') {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'url scheme must be http:// or https:// (got "${uri.scheme}").',
    );
  }
  final host = uri.host;
  if (host.isEmpty) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'url has no host.',
    );
  }

  // 2. 网络策略校验(白名单 + SSRF)
  try {
    await WebNetworkPolicy.assertAllowed(host, config);
  } on WebRequestDeniedException catch (e) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch denied: ${e.message}',
    );
  }

  // 3. 解析可选参数
  final format = (call.arguments['format'] as String? ?? 'markdown').toLowerCase();
  if (format != 'markdown' && format != 'raw') {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'format must be "markdown" or "raw" (got "$format").',
    );
  }
  final maxChars = (call.arguments['max_chars'] as num?)?.toInt() ??
      config.defaultMaxChars;
  if (maxChars < 1) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'max_chars must be >= 1.',
    );
  }
  final timeout = (call.arguments['timeout'] as num?)?.toInt() ??
      config.defaultTimeoutSec;
  if (timeout < 1) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'timeout must be >= 1.',
    );
  }
  final userAgent = (call.arguments['user_agent'] as String? ?? '').trim();
  final extraHeaders = _asStringMap(call.arguments['headers']);

  // 4. 合并 headers
  final headers = <String, String>{
    'User-Agent': userAgent.isNotEmpty ? userAgent : config.defaultUserAgent,
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
    if (extraHeaders != null) ...extraHeaders,
  };

  // 5. 发起请求
  try {
    final req = http.Request('GET', uri);
    req.headers.addAll(headers);
    final streamed = await _client
        .send(req)
        .timeout(Duration(seconds: timeout));
    final resp = await http.Response.fromStream(streamed);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      return ToolResult(
        toolCallId: call.id,
        isError: true,
        content: 'web_fetch failed: HTTP ${resp.statusCode}',
      );
    }

    var body = resp.body;
    var contentType = (resp.headers['content-type'] ?? '').toLowerCase();
    final semi = contentType.indexOf(';');
    if (semi >= 0) contentType = contentType.substring(0, semi).trim();

    // 6. 应用 format
    if (format == 'markdown') {
      if (!_isSafeContentType(contentType)) {
        return ToolResult(
          toolCallId: call.id,
          isError: true,
          content:
              'refusing to convert non-text content-type "$contentType" '
              '(use format="raw" to fetch binary).',
        );
      }
      final shouldConvert = contentType.contains('html') ||
          contentType.contains('xml');
      final shouldConvertByBody = contentType.isEmpty &&
          body.length < 65536 &&
          _looksLikeHtml(body);
      if (shouldConvert || shouldConvertByBody) {
        if (body.length > _defaultMaxHtmlBytes) {
          return ToolResult(
            toolCallId: call.id,
            isError: true,
            content:
                'HTML body is ${body.length} bytes (limit $_defaultMaxHtmlBytes); '
                'refusing to convert. Use format="raw" to fetch as-is.',
          );
        }
        try {
          body = html2md.convert(body);
        } catch (e) {
          return ToolResult(
            toolCallId: call.id,
            isError: true,
            content: 'html2md.convert failed: $e',
          );
        }
      }
    }

    // 7. 截断
    if (body.length > maxChars) {
      final origLen = body.length;
      body = body.substring(0, maxChars) +
          '\n\n[TRUNCATED: $maxChars of $origLen chars shown]';
    }
    return ToolResult(toolCallId: call.id, content: body);
  } on TimeoutException {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch timed out after ${timeout}s.',
    );
  } on SocketException catch (e) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch socket error: ${e.message}',
    );
  } on HandshakeException catch (e) {
    // TLS 握手失败 — 常见于 GFW RESET、证书拦截、TLS 中间人干扰
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch TLS handshake failed '
          '(likely blocked by network policy / GFW): ${e.message}',
    );
  } on HttpException catch (e) {
    // HTTP/2 协议错误 — 服务器协议层异常
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch HTTP protocol error: ${e.message}',
    );
  } on http.ClientException catch (e) {
    // 客户端错误 — 无效 URI / 响应解析失败 / 连接被对端重置
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch client error: ${e.message}',
    );
  } on FormatException catch (e) {
    // 内容格式异常 — body 截断 / charset 解码失败 / html2md 解析失败
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch response parse failed: ${e.message}',
    );
  } catch (e) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_fetch failed: $e',
    );
  }
}

bool _isSafeContentType(String ct) {
  if (ct.isEmpty) return true; // 缺省让 body 嗅探决定
  for (final p in _safeMarkdownPrefixes) {
    if (ct.startsWith(p)) return true;
  }
  return false;
}

bool _looksLikeHtml(String body) {
  final head = body.substring(0, body.length < 2048 ? body.length : 2048);
  final lower = head.toLowerCase();
  return lower.contains('<!doctype html') ||
      lower.contains('<html') ||
      lower.contains('<head');
}

Map<String, String>? _asStringMap(dynamic v) {
  if (v is Map) {
    return v.map((k, val) => MapEntry(k.toString(), val.toString()));
  }
  return null;
}

// =============================================================================
// web_search handler
// =============================================================================

Future<ToolResult> _handleSearch(
  ToolCall call,
  WebConfigResolver configResolver,
  WebSearchEngineRegistry engines,
) async {
  final config = configResolver();
  if (!config.webSearchEnabled) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search is disabled in Settings → Network.',
    );
  }

  final query = (call.arguments['query'] as String? ?? '').trim();
  if (query.isEmpty) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'Missing required parameter "query".',
    );
  }

  final count = (call.arguments['count'] as num?)?.toInt() ?? 10;
  if (count < 1 || count > 20) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'count must be between 1 and 20 (got $count).',
    );
  }

  final engineId =
      (call.arguments['engine'] as String? ?? '').trim().isNotEmpty
          ? (call.arguments['engine'] as String).trim()
          : config.searchEngineId;
  final engine = engines.get(engineId) ?? engines.fallback;

  final userOptions = <String, String>{
    ...config.searchEngineOptions,
    if (call.arguments['options'] is Map)
      ..._asStringMap(call.arguments['options']) ?? const {},
  };

  // 网络策略校验 — engine.endpoint 的 host
  try {
    final endpointUri = Uri.parse(engine.endpoint);
    await WebNetworkPolicy.assertAllowed(endpointUri.host, config);
  } on WebRequestDeniedException catch (e) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search denied: ${e.message}',
    );
  } catch (_) {
    // Uri.parse 失败兜底 — 引擎实现可能有特殊 endpoint
  }

  try {
    final results = await engine.search(
      query,
      count: count,
      options: userOptions,
      userAgent: config.defaultUserAgent,
      timeout: config.defaultTimeoutSec,
    );
    if (results.isEmpty) {
      return ToolResult(
        toolCallId: call.id,
        content: 'No results for "$query" (engine=${engine.id}).',
      );
    }
    final lines = <String>[];
    for (var i = 0; i < results.length; i++) {
      lines.add(results[i].toMarkdownLine(i + 1));
    }
    return ToolResult(
      toolCallId: call.id,
      content: lines.join('\n'),
    );
  } on TimeoutException {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search timed out after ${config.defaultTimeoutSec}s.',
    );
  } on SocketException catch (e) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search socket error: ${e.message}',
    );
  } on HandshakeException catch (e) {
    // TLS 握手失败 — 常见于 GFW RESET、证书拦截、TLS 中间人干扰
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search TLS handshake failed '
          '(likely blocked by network policy / GFW): ${e.message}',
    );
  } on HttpException catch (e) {
    // HTTP/2 协议错误 — 服务器协议层异常
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search HTTP protocol error: ${e.message}',
    );
  } on http.ClientException catch (e) {
    // 客户端错误 — 无效 URI / 响应解析失败 / 连接被对端重置
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search client error: ${e.message}',
    );
  } on FormatException catch (e) {
    // 内容格式异常 — body 截断 / charset 解码失败 / HTML 解析失败
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search response parse failed: ${e.message}',
    );
  } catch (e) {
    return ToolResult(
      toolCallId: call.id,
      isError: true,
      content: 'web_search failed: $e',
    );
  }
}