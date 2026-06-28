# Web 工具

第一方 `web_fetch` / `web_search` 工具,基于 `package:http` + `package:html2md`。

## 工具

### `web_fetch(url, options?)`

抓取任意 HTTP/HTTPS URL,返回内容。`text/html` 自动经 `html2md.convert` 转为 Markdown;`text/plain` 与 `application/json` 原样返回;二进制类型会被拒绝并提示改用 `format="raw"`。

#### 参数

| 参数 | 类型 | 必填 | 默认 | 说明 |
|---|---|---|---|---|
| `url` | string | 是 | — | 必须以 `http://` 或 `https://` 开头,不含空白 |
| `format` | string | 否 | `"markdown"` | `"markdown"` 自动 HTML→MD;`"raw"` 跳过任何转换 |
| `max_chars` | integer | 否 | 设置 | `>= 1`,超出截断并附 `[TRUNCATED: x of y chars shown]` |
| `timeout` | integer | 否 | 设置 | 秒 |
| `headers` | object | 否 | — | 附加 HTTP 头,键→值映射 |
| `user_agent` | string | 否 | 设置 | 覆盖默认 User-Agent |

#### 内容处理规则 (`format=markdown`)

1. `text/html`、`application/xhtml+xml`、`text/xml` → `html2md.convert`
2. `text/plain`、`application/json` → 原样返回
3. Content-Type 缺失、body < 64 KB 且起始像 HTML → body 嗅探判定为 HTML
4. `image/*`、`application/pdf`、`application/zip`、`application/octet-stream` 等 → **拒绝**(改用 `format="raw"`)
5. HTML body > 5 MB → **拒绝**(避免主 isolate 卡死,改用 `format="raw"`)

### `web_search(query, options?)`

调用已配置的搜索引擎,返回 markdown 编号列表 `{title, link, snippet}`。开箱内置三个引擎:**Bing**(默认 / fallback)、**DuckDuckGo**、**Baidu** — 参考 [扩展搜索引擎](#扩展搜索引擎) 添加更多。

#### 参数

| 参数 | 类型 | 必填 | 默认 | 说明 |
|---|---|---|---|---|
| `query` | string | 是 | — | 查询字符串 |
| `count` | integer | 否 | `10` | `1-20` 条 |
| `engine` | string | 否 | 设置 | 临时覆盖引擎 id |
| `options` | object | 否 | — | 引擎特定参数(与 `WebConfig.searchEngineOptions` 合并) |

## 网络策略 (`WebNetworkPolicy`)

每次工具调用在发出请求前都会经过 `WebNetworkPolicy.assertAllowed(host, config)`。该策略检查:

1. **域名白名单**(可选)。`useAllowlist=true` 时,只有匹配 `allowedDomains` 中任一模式的 host 才被允许。
   - `example.com` — 精确匹配
   - `*.example.com` — 匹配子域(**不**含根域本身)
   - `*` — 全部
   - 白名单开启 + 列表为空 → 全部拒绝
2. **SSRF 防护**(始终启用,无法关闭)。解析 host 后拒绝任何落在下列段内的地址:
   - IPv4: `127.0.0.0/8`、`10.0.0.0/8`、`172.16.0.0/12`、`192.168.0.0/16`、`169.254.0.0/16`、`0.0.0.0/8`、`>=224.0.0.0/4`
   - IPv6: `::1`、`fc00::/7` (ULA)、`fe80::/10` (link-local)
   - DNS 解析失败也拒绝(防止 DNS rebinding 与拼写错误)

白名单是面向用户的可选开关;SSRF 防护是不可关闭的硬底线。

## 设置 (`WebConfig`)

存储为 `shared_preferences` 中单条 JSON blob,键名 `web_config`。在 **设置 → 网络** 编辑:

| 字段 | 默认 | 说明 |
|---|---|---|
| `webFetchEnabled` | `true` | `web_fetch` 总开关 |
| `webSearchEnabled` | `true` | `web_search` 总开关 |
| `useAllowlist` | `false` | 是否启用域名白名单 |
| `allowedDomains` | `[]` | 模式列表(见上) |
| `defaultUserAgent` | Firefox 127 + Tessera 标记 | 工具调用未指定 `user_agent` 时使用 |
| `defaultTimeoutSec` | `20` | HTTP 超时 |
| `defaultMaxChars` | `100000` | `web_fetch` 截断阈值 |
| `searchEngineId` | `"bing"` | 当前引擎 id |
| `searchEngineOptions` | `{mkt: zh-CN, cc: CN, setlang: zh-CN}` | 引擎特定查询参数 |

`WebConfig` 在应用启动时由 `_TesseraAppState.initState()` 加载一次,后续每次修改都立即持久化。

## Discover 集成

`web_fetch` / `web_search` 作为**第一方技能**(`tessera.core.web`)合并到 `DiscoverManager.buildCompactCatalog` 生成的紧凑技能目录中,详细机制参考 [Discover 系统](discover-system.md)。

## Bing 实现说明

`BingSearchEngine.search` 始终注入下列 query 参数:

- `pc=MOZI` 与 `form=MOZLBR` — Edge mobile 标记,可显著提升结果质量(避免被识别为爬虫重定向到 `cc.bing.com`)
- Firefox 127 桌面 User-Agent + 现代 `Accept-*` / `Sec-Fetch-*` 请求头

HTML 解析基于 `package:html`,匹配 `#b_results .b_algo` 容器,提取 `{title: h2 a 文本, link: h2 a href, snippet: .b_caption p 文本}`。标题或链接为空的条目会被跳过。分页通过 `first` 查询参数控制(从 `options.first` 传入)。

## DuckDuckGo 实现说明

`DuckDuckGoSearchEngine.search` 命中 `https://www.duckduckgo.com/html`(lite HTML 端点 — JS lite SPA 无法通过裸 `http` 渲染)。HTML 解析匹配 `.result.web-result` 容器,提取 `{title: h2.result__title a 文本, link: uddg query 参数, snippet: a.result__snippet 文本}`。**关键**:DuckDuckGo 把所有结果链接包成 `//duckduckgo.com/l/?uddg=<encoded-actual-url>` 重定向 URL,引擎解码 `uddg` query 参数拿到真实目标 URL。`web-result` 被选中,`ads-result` 被过滤。分页通过 `s`(从 0 开始的起始偏移)或 `offset` query 参数控制。

## Baidu 实现说明

`BaiduSearchEngine.search` 命中 `https://www.baidu.com/s`,细节如下:

- **强制 `ie=utf-8`**:百度默认 `GB2132`,不传 `ie=utf-8` 时 body 解码可能错乱。
- **`mu` 属性抽取真实 URL**:每个结果容器在容器元素上挂一个 `mu` 属性,值是干净的目标 URL(比 `href` 干净,`href` 是百度跳转链接)。引擎优先用 `mu`,回退到 `href`。
- **多级摘要兜底**:摘要位置因结果类型而异。引擎按顺序尝试四种策略:
  1. `[data-module="abstract"]` 容器下的 `.cu-line-clamp-2` 或 `.cu-line-clamp-3`(标准网页结果最稳)
  2. item 直接下的 `.cu-line-clamp-2/3/4`(部分富结果)
  3. 旧版 `.c-abstract`(旧版百度页面)
  4. `.c-color`(`bk_polysemy` / 百科 等无标准摘要区域的富结果兜底)
- **容器选择器**(不加 `>` 直接子选择器 — 部分结果套在 `.c-group-wrapper` 内):
  - `#content_left .result-op.c-container` — 富结果(词典 / 百科 / AI)
  - `#content_left .result.c-container` — 标准网页结果
- **标题选择器**:`h3.t a`(新版) → 回退到 `h3 a`(旧版)
- **分页**:`pn` query 参数(`pn=10` 为第二页 — 百度按 10 条/页递增)
- **请求头**:Firefox 152 桌面 UA + 现代 `Accept-*` / `Sec-Fetch-*` 请求头;百度对 UA 敏感,识别为爬虫指纹时返回空内容。

## 扩展搜索引擎

`WebSearchEngine` 是抽象基类。添加 DuckDuckGo / Google CSE / 自定义 endpoint:

```dart
class DuckDuckGoEngine implements WebSearchEngine {
  @override
  String get id => 'duckduckgo';
  @override
  String get displayName => 'DuckDuckGo';
  @override
  String get endpoint => 'https://www.duckduckgo.com/html';

  @override
  Future<List<SearchResult>> search(
    String query, {
    int count = 10,
    Map<String, String>? options,
    String? userAgent,
    int timeout = 20,
  }) async {
    // ... 解析 .result__body / .result__title / .result__snippet ...
  }
}

// 应用启动时注册(或延迟到 WebSearchEngineRegistry.instance):
WebSearchEngineRegistry.instance.register(DuckDuckGoEngine());
```

引擎的 `endpoint` host 会在请求前自动通过白名单 + SSRF 校验。

## 测试

- `test/web_network_policy_test.dart` — 白名单匹配与 SSRF IP 分类的纯单元测试,默认 `flutter test` 会跑。
- `test/web_search_bing_test.dart` — 真实访问 Bing 的集成测试,用 `@Tags(['integration'])` 标记,通过 `flutter test --tags integration` 运行。
- `test/web_search_duckduckgo_test.dart` — DuckDuckGo 集成 + 解析器测试。
- `test/web_search_baidu_test.dart` — Baidu 集成 + 解析器测试(覆盖 `mu` 属性抽取、多级摘要兜底、`result-op` 与 `result` 两种容器)。

## 源码布局

```
lib/
├── core/
│   ├── web_network_policy.dart   # 白名单 + SSRF 校验
│   ├── web_search_engine.dart    # 抽象引擎 + 注册表
│   ├── engines/                  # 具体搜索引擎实现
│   │   ├── bing.dart
│   │   ├── duckduckgo.dart
│   │   └── baidu.dart
│   └── web_tools.dart            # web_fetch / web_search ToolDefinition + handler
├── models/
│   └── web_config.dart           # WebConfig 数据类 + JSON
├── providers/
│   └── web_config_provider.dart  # Riverpod Notifier
├── ui/
│   └── pages/
│       └── web_settings_page.dart # 设置页
test/
├── web_network_policy_test.dart
├── web_search_bing_test.dart
├── web_search_duckduckgo_test.dart
└── web_search_baidu_test.dart
```
