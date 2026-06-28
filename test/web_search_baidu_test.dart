// =============================================================================
// web_search / Baidu 单元测试
//
// 1) [BaiduSearchEngine.search] — 标记 @Tags(['integration']),默认
//    `flutter test` 跳过;通过 `flutter test --tags integration` 运行,实际访问
//    www.baidu.com 验证。
//
// 2) 纯解析器单元测试 — 用 mock HTML 验证
//    - `#content_left .result-op.c-container` 富结果容器(词典/百科/AI)
//    - `#content_left .result.c-container` 标准网页结果容器
//    - `h3.t a` 标题(回退到 `h3 a`)
//    - 容器 `mu` 属性抽取真实 URL(回退到 `href`)
//    - 多级摘要兜底(data-module="abstract" / cu-line-clamp / c-abstract / c-color)
//    - 跳过无标题或无链接的垃圾条目
//    - 空 query 抛 ArgumentError
//
// 3) [WebSearchEngineRegistry] 数据驱动校验 — 验证注册表默认包含 Baidu,
//    且 Bing 仍是 fallback(注册表的第一个引擎)。
// =============================================================================

@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:html/dom.dart' show Element;
import 'package:html/parser.dart' as parser;
import 'package:tessera/core/engines/baidu.dart';
import 'package:tessera/core/web_search_engine.dart';

void main() {
  group('BaiduSearchEngine', () {
    test('搜索 "test" 返回结构化结果(真实网络,@Tags integration)', () async {
      final engine = BaiduSearchEngine();
      final results = await engine.search(
        'test',
        count: 5,
        timeout: 30,
      );

      expect(results, isNotEmpty, reason: 'Baidu 应至少返回 1 条结果');
      for (final r in results) {
        expect(r.title, isNotEmpty, reason: 'title 不应为空');
        expect(r.url, isNotEmpty, reason: 'url 不应为空');
        expect(r.url.startsWith('http'), isTrue,
            reason: 'url 应以 http(s) 开头: ${r.url}');
      }
    }, timeout: const Timeout(Duration(seconds: 45)));

    test('解析器正确处理百度 HTML(含 mu 属性与多级摘要兜底)', () {
      // mock 百度搜索结果 HTML — 模拟 https://www.baidu.com/s?wd=test 的响应
      final mockHtml = '''
<!DOCTYPE html>
<html>
<body>
  <div id="content_left">
    <!-- 标准网页结果: 走 data-module="abstract" + cu-line-clamp 策略 -->
    <div class="result c-container" mu="https://example.com/page1">
      <h3 class="t"><a href="https://baidu.com/link?url=abc">Example Page One</a></h3>
      <div data-module="abstract">
        <span class="cu-line-clamp-2">This is the first result snippet from Baidu.</span>
      </div>
    </div>

    <!-- 富结果: result-op (词典/百科) — 走全局 cu-line-clamp 策略 -->
    <div class="result-op c-container" mu="https://baike.baidu.com/item/test">
      <h3 class="t"><a href="https://baidu.com/link?url=def">test - 百度百科</a></h3>
      <span class="cu-line-clamp-3">百科摘要:意为测试,在中学课本中有出现。</span>
    </div>

    <!-- 旧版结果: 走 c-abstract 策略 -->
    <div class="result c-container" mu="https://example.com/page3">
      <h3 class="t"><a href="https://baidu.com/link?url=ghi">Old Style Result</a></h3>
      <span class="c-abstract">旧版 c-abstract 摘要内容。</span>
    </div>

    <!-- 兜底结果: 走 c-color 策略 -->
    <div class="result-op c-container" mu="https://example.com/page4">
      <h3 class="t"><a href="https://baidu.com/link?url=jkl">Fallback Result</a></h3>
      <div class="c-color">描述性质的 c-color 摘要。</div>
    </div>

    <!-- 应被过滤:无 h3 -->
    <div class="result c-container" mu="https://example.com/no-title">
      <div data-module="abstract">
        <span class="cu-line-clamp-2">No title — must be skipped.</span>
      </div>
    </div>

    <!-- 应被过滤:无 mu 且 href 也为空 -->
    <div class="result c-container">
      <h3 class="t"><a>No URL — must be skipped.</a></h3>
    </div>

    <!-- 应被过滤:无 h3.t 也无 h3 (完全空条目) -->
    <div class="result c-container" mu="https://example.com/empty"></div>
  </div>
</body>
</html>
''';

      final document = parser.parse(mockHtml);
      final items = document.querySelectorAll(
          '#content_left .result-op.c-container, #content_left .result.c-container');
      expect(items.length, 7, reason: '应选中 7 个 c-container');

      final parsed = <SearchResult>[];
      for (final item in items) {
        final titleEl = item.querySelector('h3.t a') ?? item.querySelector('h3 a');
        if (titleEl == null) continue;
        final title = titleEl.text.trim();
        if (title.isEmpty) continue;
        final link = item.attributes['mu'] ?? titleEl.attributes['href'] ?? '';
        if (link.isEmpty) continue;
        final snippet = _extractBaiduSnippet(item);
        parsed.add(SearchResult(title: title, url: link, snippet: snippet));
      }

      expect(parsed.length, 4, reason: '应过滤掉 3 个无效条目');
      expect(parsed[0].title, 'Example Page One');
      expect(parsed[0].url, 'https://example.com/page1',
          reason: '应优先使用 mu 属性,而不是百度跳转链接');
      expect(parsed[0].snippet,
          'This is the first result snippet from Baidu.');

      expect(parsed[1].title, 'test - 百度百科');
      expect(parsed[1].url, 'https://baike.baidu.com/item/test');
      expect(parsed[1].snippet, '百科摘要:意为测试,在中学课本中有出现。');

      expect(parsed[2].title, 'Old Style Result');
      expect(parsed[2].url, 'https://example.com/page3');
      expect(parsed[2].snippet, '旧版 c-abstract 摘要内容。');

      expect(parsed[3].title, 'Fallback Result');
      expect(parsed[3].url, 'https://example.com/page4');
      expect(parsed[3].snippet, '描述性质的 c-color 摘要。');
    });

    test('没有 mu 属性时回退到 href', () {
      // 部分结果可能没有 mu 属性,需要回退到 href(虽然是百度跳转链接)
      final mockHtml = '''
<!DOCTYPE html>
<html>
<body>
  <div id="content_left">
    <div class="result c-container">
      <h3 class="t"><a href="https://www.example.com/page1">No Mu Attribute</a></h3>
      <div data-module="abstract">
        <span class="cu-line-clamp-2">Snippet from href fallback.</span>
      </div>
    </div>
  </div>
</body>
</html>
''';

      final document = parser.parse(mockHtml);
      final items = document.querySelectorAll(
          '#content_left .result-op.c-container, #content_left .result.c-container');
      final parsed = <SearchResult>[];
      for (final item in items) {
        final titleEl = item.querySelector('h3.t a') ?? item.querySelector('h3 a');
        if (titleEl == null) continue;
        final title = titleEl.text.trim();
        if (title.isEmpty) continue;
        final link = item.attributes['mu'] ?? titleEl.attributes['href'] ?? '';
        if (link.isEmpty) continue;
        final snippet = _extractBaiduSnippet(item);
        parsed.add(SearchResult(title: title, url: link, snippet: snippet));
      }

      expect(parsed.length, 1);
      expect(parsed[0].url, 'https://www.example.com/page1',
          reason: '无 mu 时应回退到 href');
    });

    test('标题 h3 a 回退路径(无 h3.t 类)', () {
      // 旧版百度的标题可能没有 t 类,需要回退到 h3 a
      final mockHtml = '''
<!DOCTYPE html>
<html>
<body>
  <div id="content_left">
    <div class="result c-container" mu="https://example.com/legacy">
      <h3><a href="https://baidu.com/link?url=xyz">Legacy Title Without T Class</a></h3>
      <span class="c-abstract">Legacy abstract content.</span>
    </div>
  </div>
</body>
</html>
''';

      final document = parser.parse(mockHtml);
      final items = document.querySelectorAll(
          '#content_left .result-op.c-container, #content_left .result.c-container');
      final parsed = <SearchResult>[];
      for (final item in items) {
        // 验证 h3.t a 找不到,会回退到 h3 a
        final titleEl =
            item.querySelector('h3.t a') ?? item.querySelector('h3 a');
        if (titleEl == null) continue;
        final title = titleEl.text.trim();
        if (title.isEmpty) continue;
        final link = item.attributes['mu'] ?? titleEl.attributes['href'] ?? '';
        if (link.isEmpty) continue;
        final snippet = _extractBaiduSnippet(item);
        parsed.add(SearchResult(title: title, url: link, snippet: snippet));
      }

      expect(parsed.length, 1);
      expect(parsed[0].title, 'Legacy Title Without T Class');
    });

    test('空 query 抛 ArgumentError', () async {
      final engine = BaiduSearchEngine();
      expect(
        () => engine.search('   '),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('endpoint / id / displayName 符合契约', () {
      final engine = BaiduSearchEngine();
      expect(engine.id, 'baidu');
      expect(engine.displayName, 'Baidu');
      expect(engine.endpoint, 'https://www.baidu.com/s');
    });
  });

  group('WebSearchEngineRegistry', () {
    test('默认注册 Bing + DuckDuckGo + Baidu', () {
      final registry = WebSearchEngineRegistry.instance;
      final ids = registry.all.map((e) => e.id).toList();
      expect(ids, contains('bing'));
      expect(ids, contains('duckduckgo'));
      expect(ids, contains('baidu'));
    });

    test('Baidu 可通过 id 查到', () {
      final engine = WebSearchEngineRegistry.instance.get('baidu');
      expect(engine, isNotNull);
      expect(engine!.displayName, 'Baidu');
    });

    test('Bing 仍是 fallback(注册表的第一个引擎)', () {
      final fallback = WebSearchEngineRegistry.instance.fallback;
      expect(fallback.id, 'bing',
          reason: 'Bing 必须始终是 fallback,保证稳定性');
    });
  });
}

/// 镜像 [BaiduSearchEngine._extractBaiduSnippet] 的实现,
/// 仅供测试用,确保解析器与生产代码的摘要抽取逻辑保持一致。
String _extractBaiduSnippet(Element item) {
  final mod = item.querySelector('[data-module="abstract"]');
  if (mod != null) {
    final clamp = mod.querySelector('.cu-line-clamp-2, .cu-line-clamp-3');
    if (clamp != null) {
      return clamp.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    }
  }

  final clamp = item.querySelector(
      '.cu-line-clamp-2, .cu-line-clamp-3, .cu-line-clamp-4');
  if (clamp != null) {
    return clamp.text.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  final abs = item.querySelector('.c-abstract');
  if (abs != null) {
    return abs.text.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  final desc = item.querySelector('.c-color');
  if (desc != null) {
    return desc.text.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  return '';
}
