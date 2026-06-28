// =============================================================================
// engines — web_search 引擎实现 barrel
//
// 一次性 re-export 所有搜索引擎实现,便于 [WebSearchEngineRegistry] 注册。
//
// 新增引擎:
//   1. 在本目录新建 `xxx_search_engine.dart` 实现 `WebSearchEngine`
//   2. 在本文件末尾追加一行 `export 'xxx_search_engine.dart';`
//   3. 在 `web_search_engine.dart` 的 `_registerDefault()` 里调用 `register(...)`
// =============================================================================

export 'baidu.dart';
export 'bing.dart';
export 'duckduckgo.dart';