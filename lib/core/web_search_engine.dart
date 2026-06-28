// =============================================================================
// WebSearchEngine — 第一方 web_search 工具的搜索引擎抽象
//
// 设计:
//   - 抽象 [WebSearchEngine] 接口统一了 query / count / options。
//   - [WebSearchEngineRegistry] 单例,内置 [BingSearchEngine] 与
//     [DuckDuckGoSearchEngine] 两个实现,后续可在 `lib/core/engines/`
//     下追加 Google CSE 等其他实现。
//   - 具体解析逻辑各自在 `lib/core/engines/<engine>_search_engine.dart`,
//     本文件只放接口、数据模型和注册表。
//
// 调用入口:web_search handler 通过 [WebSearchEngineRegistry.get(id)] 取得引擎,
// 再调用 [WebSearchEngine.search]。
// =============================================================================

import 'dart:convert';

import 'engines/engines.dart';

/// 单条搜索结果
class SearchResult {
  final String title;
  final String url;
  final String snippet;

  const SearchResult({
    required this.title,
    required this.url,
    required this.snippet,
  });

  /// 渲染为 markdown 列表项,与 bing_test.dart 输出一致
  String toMarkdownLine(int index) {
    final lines = <String>['$index. [$title]($url)'];
    if (snippet.isNotEmpty) lines.add('   $snippet');
    return lines.join('\n');
  }
}

/// 搜索引擎抽象基类
abstract class WebSearchEngine {
  /// 引擎 id,在 WebConfig.searchEngineId 与 [WebSearchEngineRegistry] 中匹配
  String get id;

  /// UI 显示名(语言无关)
  String get displayName;

  /// 引擎的默认 endpoint(用于 host 白名单校验)
  String get endpoint;

  /// 发起一次搜索
  ///
  /// [query]   原始查询字符串
  /// [count]   期望返回结果数(引擎自定上限)
  /// [options] 引擎特定参数(如 Bing: mkt/cc/setlang/pc/form 等)
  /// [userAgent] 请求 UA
  /// [timeout] 超时秒数
  Future<List<SearchResult>> search(
    String query, {
    int count,
    Map<String, String> options,
    String? userAgent,
    int timeout = 20,
  });
}

/// 搜索引擎注册表 — 单例,内置 Bing 与 DuckDuckGo
class WebSearchEngineRegistry {
  WebSearchEngineRegistry._();
  static final WebSearchEngineRegistry instance = WebSearchEngineRegistry._()
    .._registerDefault();

  final List<WebSearchEngine> _engines = [];
  final Map<String, WebSearchEngine> _byId = {};

  void _registerDefault() {
    // 注册顺序:第一个注册的引擎即 [fallback]。
    // Bing 始终是默认 fallback(最稳定),DuckDuckGo 与 Baidu 在其后注册。
    register(BingSearchEngine());
    register(DuckDuckGoSearchEngine());
    register(BaiduSearchEngine());
  }

  /// 注册一个新引擎(覆盖同 id)
  void register(WebSearchEngine engine) {
    _engines.removeWhere((e) => e.id == engine.id);
    _engines.add(engine);
    _byId[engine.id] = engine;
  }

  /// 按 id 查找;未注册时返回 null
  WebSearchEngine? get(String id) => _byId[id];

  /// 默认引擎(当前为 Bing)
  WebSearchEngine get fallback => _engines.first;

  /// 已注册引擎列表
  List<WebSearchEngine> get all => List.unmodifiable(_engines);
}

/// JSON 序列化辅助(供测试或调试使用)
String searchResultsToJson(List<SearchResult> rs) =>
    jsonEncode(rs.map((r) => r.toJson()).toList());

extension _SearchResultJson on SearchResult {
  Map<String, dynamic> toJson() => {
        'title': title,
        'url': url,
        'snippet': snippet,
      };
}