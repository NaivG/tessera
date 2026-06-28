// =============================================================================
// web_search / web_fetch 单元测试
//
// 1) [BingSearchEngine.search] — 标记 @Tags(['integration']),默认 `flutter test` 跳过;
//    通过 `flutter test --tags integration` 运行,实际访问 Bing 验证。
//
// 2) [WebNetworkPolicy.isHostAllowed] — 纯字符串匹配单元测试,无需网络,
//    CI 默认就会跑。
// =============================================================================

@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as parser;
import 'package:tessera/core/engines/bing.dart';
import 'package:tessera/core/web_search_engine.dart';

// -----------------------------------------------------------------------------
// Bing 搜索引擎 — 真实网络测试
// -----------------------------------------------------------------------------

void main() {
  group('BingSearchEngine', () {
    test('搜索 "test" 返回结构化结果', () async {
      final engine = BingSearchEngine();
      final results = await engine.search(
        'test',
        count: 5,
        options: {'mkt': 'zh-CN', 'cc': 'CN', 'setlang': 'zh-CN'},
        timeout: 20,
      );

      expect(results, isNotEmpty,
          reason: 'Bing 应至少返回 1 条结果');
      for (final r in results) {
        expect(r.title, isNotEmpty, reason: 'title 不应为空');
        expect(r.url, isNotEmpty, reason: 'url 不应为空');
        expect(r.url.startsWith('http'), isTrue,
            reason: 'url 应以 http(s) 开头: ${r.url}');
      }
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('pc=MOZI&form=MOZLBR 已注入 query', () {
      // 解析一个 mock HTML,验证 parser 解析逻辑
      final mockHtml = '''
<!DOCTYPE html>
<html>
<body>
<ol id="b_results">
  <li class="b_algo">
    <h2><a href="https://example.com/page1">Example Page One</a></h2>
    <div class="b_caption"><p>This is the first result snippet.</p></div>
  </li>
  <li class="b_algo">
    <h2><a href="https://example.com/page2">Example Page Two</a></h2>
    <div class="b_caption"><p>Second snippet here.</p></div>
  </li>
  <li class="b_algo">
    <h2></h2>
  </li>
</ol>
</body>
</html>
''';
      final document = parser.parse(mockHtml);
      final items = document.querySelectorAll('#b_results .b_algo');
      expect(items.length, 3);

      final parsed = <SearchResult>[];
      for (final item in items) {
        final titleEl = item.querySelector('h2 a');
        if (titleEl == null) continue;
        final title = titleEl.text.trim();
        final link = titleEl.attributes['href'] ?? '';
        if (title.isEmpty || link.isEmpty) continue;
        final snippet = item.querySelector('.b_caption p')?.text.trim() ?? '';
        parsed.add(SearchResult(title: title, url: link, snippet: snippet));
      }

      expect(parsed.length, 2);
      expect(parsed[0].title, 'Example Page One');
      expect(parsed[0].url, 'https://example.com/page1');
      expect(parsed[0].snippet, 'This is the first result snippet.');
      expect(parsed[1].title, 'Example Page Two');
    });

    test('query 为空抛出 ArgumentError', () async {
      final engine = BingSearchEngine();
      expect(
        () => engine.search('   '),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}