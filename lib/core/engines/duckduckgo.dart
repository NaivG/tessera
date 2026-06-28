// =============================================================================
// DuckDuckGoSearchEngine — 第一方 web_search 工具的 DuckDuckGo 实现
//
// 设计:移植自 http_test.dart (DuckDuckGo 抓取测试)
//
//   - 端点: `https://www.duckduckgo.com/html?q=...`
//     必须用 `/html` 子路径,因为裸 HTTP 渲染不了 JS lite 版前端。
//   - 容器: `.result.web-result`
//   - 标题: `h2.result__title a` (href 是 //duckduckgo.com/l/?uddg=<encoded>)
//   - 摘要: `a.result__snippet`
//   - 关键:href 是 DuckDuckGo 重定向 URL,需要从 query 参数 `uddg`
//     抽出真实目标 URL。
//
// 注册入口:[WebSearchEngineRegistry] 的 `_registerDefault()`。
// =============================================================================

import 'dart:async';

import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;

import '../web_search_engine.dart';

/// DuckDuckGo 搜索引擎实现(基于 www.duckduckgo.com 的 lite HTML 端点)
class DuckDuckGoSearchEngine implements WebSearchEngine {
  static const String _endpoint = 'https://www.duckduckgo.com/html';

  /// DuckDuckGo 默认请求头 — 伪装 Firefox lite 客户端
  static const Map<String, String> _defaultHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:127.0) Gecko/20100101 Firefox/127.0',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
    'Accept-Encoding': 'gzip, deflate, br',
    'DNT': '1',
    'Upgrade-Insecure-Requests': '1',
    'Sec-Fetch-Dest': 'document',
    'Sec-Fetch-Mode': 'navigate',
    'Sec-Fetch-Site': 'none',
    'Sec-Fetch-User': '?1',
  };

  /// 共享 http.Client (复用 socket pool)
  static final http.Client _client = http.Client();

  @override
  String get id => 'duckduckgo';

  @override
  String get displayName => 'DuckDuckGo';

  @override
  String get endpoint => _endpoint;

  @override
  Future<List<SearchResult>> search(
    String query, {
    int count = 10,
    Map<String, String>? options,
    String? userAgent,
    int timeout = 20,
  }) async {
    final q = query.trim();
    if (q.isEmpty) {
      throw ArgumentError('query must not be empty');
    }

    // 合并 query 与用户传入的 options
    final opts = <String, String>{
      'q': q,
      if (options != null) ...options,
    };

    final uri = Uri.parse(_endpoint).replace(queryParameters: opts);

    final headers = Map<String, String>.from(_defaultHeaders);
    if (userAgent != null && userAgent.isNotEmpty) {
      headers['User-Agent'] = userAgent;
    }

    final resp = await _client
        .get(uri, headers: headers)
        .timeout(Duration(seconds: timeout));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception(
        'DuckDuckGo HTTP ${resp.statusCode}: ${_truncate(resp.body, 200)}',
      );
    }

    return _parseDuckDuckGoResults(resp.body, count);
  }

  /// 解析 DuckDuckGo lite HTML 结果
  ///
  /// 移植自 http_test.dart:
  ///   - 容器: `.result.web-result`
  ///   - 标题: `h2.result__title a`
  ///   - 摘要: `a.result__snippet`
  static List<SearchResult> _parseDuckDuckGoResults(String html, int count) {
    final document = parser.parse(html);
    final items = document.querySelectorAll('.result.web-result');
    if (items.isEmpty) return const [];

    final results = <SearchResult>[];
    for (final item in items) {
      final titleEl = item.querySelector('h2.result__title a');
      if (titleEl == null) continue;

      final title = titleEl.text.trim();
      final link = _extractRealDuckDuckGoUrl(titleEl.attributes['href']) ?? '';
      if (title.isEmpty || link.isEmpty) continue;

      final snippetEl = item.querySelector('a.result__snippet');
      final snippet = snippetEl?.text.trim() ?? '';

      results.add(SearchResult(title: title, url: link, snippet: snippet));
      if (results.length >= count) break;
    }
    return results;
  }

  /// 从 DuckDuckGo 重定向链接中提取真实 URL
  ///
  /// DuckDuckGo lite 的 href 形如 `//duckduckgo.com/l/?uddg=<encoded-actual-url>`,
  /// 需要剥掉协议前缀后从 query 参数 `uddg` 抽出。
  static String? _extractRealDuckDuckGoUrl(String? duckUrl) {
    if (duckUrl == null || duckUrl.isEmpty) return null;
    final fullUrl = duckUrl.startsWith('//') ? 'https:$duckUrl' : duckUrl;
    final uri = Uri.tryParse(fullUrl);
    if (uri == null) return null;
    return uri.queryParameters['uddg'];
  }

  static String _truncate(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}…';
}