// =============================================================================
// BaiduSearchEngine — 第一方 web_search 工具的百度实现（实验性）
//
// 设计:直接移植 http_test.dart / baidu_test 的解析逻辑
//   - 端点: `https://www.baidu.com/s`
//   - 容器: `#content_left .result-op.c-container`(富结果:词典/百科/AI)
//           `#content_left .result.c-container`(标准网页结果)
//     注意:不能加 > 子选择器,因为部分结果套在 .c-group-wrapper 内
//   - 标题: `h3.t a` → 回退到 `h3 a`
//   - 真实 URL: 优先取容器的 `mu` 属性(干净的真实目标 URL),
//     回退到 `href`(百度的跳转链接)
//   - 摘要: 多级兜底策略 — 见 [_extractBaiduSnippet]
//
// 注意事项:
//   - 百度对请求头敏感,必须发送 UA + Accept 头,
//     否则返回空内容或刷新页。
//   - 百度默认 GB2132,需要 `ie=utf-8` 强制 UTF-8 编码。
//   - 分页通过 `pn` query 参数控制(pn=10 为第二页)。
//   - 得益于优秀的页面组件设计, 导致百度搜索引擎非常不稳定
//
// 注册入口:[WebSearchEngineRegistry] 的 `_registerDefault()`。
// =============================================================================

import 'dart:async';

import 'package:html/dom.dart' show Element;
import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;

import '../web_search_engine.dart';

/// 百度搜索引擎实现(基于 www.baidu.com 的网页版搜索)
class BaiduSearchEngine implements WebSearchEngine {
  static const String _endpoint = 'https://www.baidu.com/s';

  /// 百度默认请求头 — 模拟 Firefox,强制 pc 模式
  /// 
  /// 后续人工测试这几个参数应该都是为百度的页面小程序服务的, 也就是说搜索层面这几个参数没有影响
  static const Map<String, String> _defaultHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:152.0) Gecko/20100101 Firefox/152.0',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8', // 建议不要修改这个
    'Accept-Language': 'zh-CN,zh;q=0.9,zh-TW;q=0.8,en-US;q=0.8,en;q=0.8,zh-HK;q=0.7',
    // 'Accept-Encoding': 'gzip, deflate',
    'Host': 'www.baidu.com', // 不知道会不会检查这个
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
  String get id => 'baidu';

  @override
  String get displayName => 'Baidu';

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
    // 注入 wd + ie=utf-8 — 强制 UTF-8 编码,默认是 GB2132
    final opts = <String, String>{
      'wd': q,
      'ie': 'utf-8',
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
        'Baidu HTTP ${resp.statusCode}: ${_truncate(resp.body, 200)}',
      );
    }

    return _parseBaiduResults(resp.body, count);
  }

  /// 解析百度 HTML 结果
  ///
  /// 模仿 baidu_test 的解析逻辑:
  ///   - 容器: `#content_left .result-op.c-container, #content_left .result.c-container`
  ///   - 标题: `h3.t a` → 回退到 `h3 a`
  ///   - 真实 URL: 容器 `mu` 属性 → 回退到 `href`
  ///   - 摘要: 多级兜底 — 见 [_extractBaiduSnippet]
  static List<SearchResult> _parseBaiduResults(String html, int count) {
    final document = parser.parse(html);
    final items = document.querySelectorAll(
        '#content_left .result-op.c-container, #content_left .result.c-container');
    if (items.isEmpty) return const [];

    final results = <SearchResult>[];
    for (final item in items) {
      // 标题
      final titleEl = item.querySelector('h3.t a') ?? item.querySelector('h3 a');
      if (titleEl == null) continue;
      final title = titleEl.text.trim();
      if (title.isEmpty) continue;

      // 真实 URL — 优先 mu 属性(干净的目标 URL),回退到 href(百度跳转链接)
      final link = item.attributes['mu'] ?? titleEl.attributes['href'] ?? '';
      if (link.isEmpty) continue;

      // 摘要 — 多级兜底
      final snippet = _extractBaiduSnippet(item);

      results.add(SearchResult(title: title, url: link, snippet: snippet));
      if (results.length >= count) break;
    }
    return results;
  }

  /// 百度搜索结果摘要有多种渲染模式,需要用多个策略兜底提取。
  static String _extractBaiduSnippet(Element item) {
    // 策略1(优先): data-module="abstract" 容器下的 cu-line-clamp 区域
    // 这是 www_index (标准网页) 最稳定的摘要位置
    final mod = item.querySelector('[data-module="abstract"]');
    if (mod != null) {
      final clamp =
          mod.querySelector('.cu-line-clamp-2, .cu-line-clamp-3');
      if (clamp != null) {
        return _normalize(clamp.text);
      }
    }

    // 策略2: 直接查找整个 item 下的 cu-line-clamp(适用于部分富结果)
    final clamp = item.querySelector(
        '.cu-line-clamp-2, .cu-line-clamp-3, .cu-line-clamp-4');
    if (clamp != null) {
      return _normalize(clamp.text);
    }

    // 策略3: 旧版 c-abstract 类(百度旧版页面兼容)
    final abs = item.querySelector('.c-abstract');
    if (abs != null) {
      return _normalize(abs.text);
    }

    // 策略4: 部分富结果(如 bk_polysemy 百科)没有标准摘要区域,
    // 尝试从描述性质的元素提取前几行文本
    final desc = item.querySelector('.c-color');
    if (desc != null) {
      return _normalize(desc.text);
    }

    // 失败返回,理论上不会发生
    return 'None description found for this result.';
  }

  /// 规范化文本:折叠空白字符
  static String _normalize(String s) =>
      s.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String _truncate(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}…';
}
