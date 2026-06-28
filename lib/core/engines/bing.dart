// =============================================================================
// BingSearchEngine — 第一方 web_search 工具的 Bing 实现
//
// 设计:直接移植 http_test.dart / bing_test.dart 的解析逻辑
//   - 容器 `#b_results .b_algo`
//   - 标题 `h2 a`
//   - 摘要 `.b_caption p`
// 并加入 Firefox 风格 UA + `pc=MOZI&form=MOZLBR` 参数伪装 Firefox。
//
// 注册入口:[WebSearchEngineRegistry] 的 `_registerDefault()`。
// =============================================================================

import 'dart:async';

import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;

import '../web_search_engine.dart';

/// Bing 搜索引擎实现
class BingSearchEngine implements WebSearchEngine {
  static const String _endpoint = 'https://www.bing.com/search';

  /// Bing 默认请求头 — 伪装 Firefox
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
    'TE': 'trailers',
  };

  /// 共享 http.Client (复用 socket pool)
  static final http.Client _client = http.Client();

  @override
  String get id => 'bing';

  @override
  String get displayName => 'Bing';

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

    // 合并默认 + 用户传入的 options;
    // 注入 pc=MOZI & form=MOZLBR — 伪装 Firefox
    final opts = <String, String>{
      'q': q,
      'pc': 'MOZI',
      'form': 'MOZLBR',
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
        'Bing HTTP ${resp.statusCode}: ${_truncate(resp.body, 200)}',
      );
    }

    return _parseBingResults(resp.body, count);
  }

  /// 解析 Bing HTML 结果
  ///
  /// 模仿 bing_test.dart:
  ///   - 容器: `#b_results .b_algo`
  ///   - 标题: `h2 a`
  ///   - 摘要: `.b_caption p`
  static List<SearchResult> _parseBingResults(String html, int count) {
    final document = parser.parse(html);
    final items = document.querySelectorAll('#b_results .b_algo');
    if (items.isEmpty) return const [];

    final results = <SearchResult>[];
    for (final item in items) {
      final titleEl = item.querySelector('h2 a');
      if (titleEl == null) continue;

      final title = titleEl.text.trim();
      final link = titleEl.attributes['href'] ?? '';
      if (title.isEmpty || link.isEmpty) continue;

      final snippetEl = item.querySelector('.b_caption p');
      final snippet = snippetEl?.text.trim() ?? '';

      results.add(SearchResult(title: title, url: link, snippet: snippet));
      if (results.length >= count) break;
    }
    return results;
  }

  static String _truncate(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}…';
}