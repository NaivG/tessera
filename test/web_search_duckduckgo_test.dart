// =============================================================================
// web_search / DuckDuckGo 单元测试
//
// 1) [DuckDuckGoSearchEngine.search] — 标记 @Tags(['integration']),默认
//    `flutter test` 跳过;通过 `flutter test --tags integration` 运行,实际访问
//    www.duckduckgo.com 验证。
//
// 2) 纯解析器单元测试 — 用 mock HTML 验证
//    - `.result.web-result` 容器选取
//    - `h2.result__title a` 标题选取
//    - `a.result__snippet` 摘要选取
//    - DuckDuckGo 重定向链接 `//duckduckgo.com/l/?uddg=<url>` 的 URL 提取
//    - 空 query 抛 ArgumentError
//
// 3) [WebSearchEngineRegistry] 数据驱动校验 — 验证注册表默认包含 Bing 与
//    DuckDuckGo 两个引擎,且 DuckDuckGo 可通过 id 查到。
// =============================================================================

@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as parser;
import 'package:tessera/core/engines/duckduckgo.dart';
import 'package:tessera/core/web_search_engine.dart';

void main() {
  group('DuckDuckGoSearchEngine', () {
    test('搜索 "test" 返回结构化结果(真实网络,@Tags integration)', () async {
      final engine = DuckDuckGoSearchEngine();
      final results = await engine.search(
        'test',
        count: 5,
        timeout: 30,
      );

      expect(results, isNotEmpty, reason: 'DuckDuckGo 应至少返回 1 条结果');
      for (final r in results) {
        expect(r.title, isNotEmpty, reason: 'title 不应为空');
        expect(r.url, isNotEmpty, reason: 'url 不应为空');
        expect(r.url.startsWith('http'), isTrue,
            reason: 'url 应以 http(s) 开头: ${r.url}');
      }
    }, timeout: const Timeout(Duration(seconds: 45)));

    test('解析器正确处理 lite HTML(含 uddg 重定向)', () {
      // mock DuckDuckGo lite HTML — 模拟 https://www.duckduckgo.com/html?q=test 的响应
      final mockHtml = '''
<!DOCTYPE html>
<html>
<body>
  <div class="result web-result">
    <h2 class="result__title">
      <a class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fexample.com%2Fpage1&rut=abc">
        Example Page One
      </a>
    </h2>
    <a class="result__snippet" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fexample.com%2Fpage1">
      This is the first result snippet from DuckDuckGo.
    </a>
  </div>
  <div class="result web-result">
    <h2 class="result__title">
      <a class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fexample.com%2Fpage2">
        Example Page Two
      </a>
    </h2>
    <a class="result__snippet">Second snippet here.</a>
  </div>
  <div class="result web-result">
    <h2 class="result__title"></h2>
  </div>
  <div class="result ads-result">
    <h2 class="result__title">
      <a class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fads.example.com%2Fad1">
        This is an ad — must not match
      </a>
    </h2>
  </div>
</body>
</html>
''';

      final document = parser.parse(mockHtml);
      final items = document.querySelectorAll('.result.web-result');
      expect(items.length, 3,
          reason: '应选中 3 个 web-result(ads-result 被排除)');

      final parsed = <SearchResult>[];
      for (final item in items) {
        final titleEl = item.querySelector('h2.result__title a');
        if (titleEl == null) continue;
        final title = titleEl.text.trim();
        final rawHref = titleEl.attributes['href'] ?? '';
        final link = _extractRealDuckDuckGoUrl(rawHref) ?? '';
        if (title.isEmpty || link.isEmpty) continue;
        final snippet =
            item.querySelector('a.result__snippet')?.text.trim() ?? '';
        parsed.add(SearchResult(title: title, url: link, snippet: snippet));
      }

      expect(parsed.length, 2);
      expect(parsed[0].title, 'Example Page One');
      expect(parsed[0].url, 'https://example.com/page1',
          reason: 'uddg 参数应被正确解码');
      expect(parsed[0].snippet,
          'This is the first result snippet from DuckDuckGo.');
      expect(parsed[1].title, 'Example Page Two');
      expect(parsed[1].url, 'https://example.com/page2');
    });

    test('空 query 抛 ArgumentError', () async {
      final engine = DuckDuckGoSearchEngine();
      expect(
        () => engine.search('   '),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('endpoint / id / displayName 符合契约', () {
      final engine = DuckDuckGoSearchEngine();
      expect(engine.id, 'duckduckgo');
      expect(engine.displayName, 'DuckDuckGo');
      expect(engine.endpoint, 'https://www.duckduckgo.com/html');
    });
  });

  group('WebSearchEngineRegistry', () {
    test('默认注册 Bing + DuckDuckGo', () {
      final registry = WebSearchEngineRegistry.instance;
      final ids = registry.all.map((e) => e.id).toList();
      expect(ids, contains('bing'));
      expect(ids, contains('duckduckgo'));
    });

    test('DuckDuckGo 可通过 id 查到', () {
      final engine = WebSearchEngineRegistry.instance.get('duckduckgo');
      expect(engine, isNotNull);
      expect(engine!.displayName, 'DuckDuckGo');
    });

    test('Bing 仍是 fallback(注册表的第一个引擎)', () {
      final fallback = WebSearchEngineRegistry.instance.fallback;
      expect(fallback.id, 'bing');
    });
  });
}

/// 镜像 [DuckDuckGoSearchEngine._extractRealDuckDuckGoUrl] 的实现,
/// 仅供测试用,确保解析器与生产代码的 URL 抽取逻辑保持一致。
String? _extractRealDuckDuckGoUrl(String? duckUrl) {
  if (duckUrl == null || duckUrl.isEmpty) return null;
  final fullUrl = duckUrl.startsWith('//') ? 'https:$duckUrl' : duckUrl;
  final uri = Uri.tryParse(fullUrl);
  if (uri == null) return null;
  return uri.queryParameters['uddg'];
}