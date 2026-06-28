# Web Tools

First-party `web_fetch` and `web_search` tools. Backed by the `package:http` + `package:html2md` stack.

## Tools

### `web_fetch(url, options?)`

Fetch an arbitrary HTTP/HTTPS URL and return its content. `text/html` is automatically converted to Markdown via `html2md.convert`; `text/plain` and `application/json` are returned as-is. Binary content types are rejected with a hint to use `format="raw"`.

#### Parameters

| Parameter | Type | Required | Default | Notes |
|---|---|---|---|---|
| `url` | string | yes | — | Must start with `http://` or `https://`, no whitespace |
| `format` | string | no | `"markdown"` | `"markdown"` auto-converts HTML; `"raw"` skips conversion |
| `max_chars` | integer | no | settings | `>= 1`. Truncated output is annotated with `[TRUNCATED: x of y chars shown]` |
| `timeout` | integer | no | settings | Seconds |
| `headers` | object | no | — | Extra HTTP headers as `key→value` map |
| `user_agent` | string | no | settings | Override the default User-Agent |

#### Content handling rules (`format=markdown`)

1. `text/html`, `application/xhtml+xml`, `text/xml` → `html2md.convert`
2. `text/plain`, `application/json` → returned as-is
3. Missing Content-Type, body < 64 KB, body starts like HTML → sniffed as HTML
4. `image/*`, `application/pdf`, `application/zip`, `application/octet-stream`, etc. → **rejected** (use `format="raw"`)
5. HTML body > 5 MB → **rejected** to avoid hanging the UI isolate (use `format="raw"`)

### `web_search(query, options?)`

Query the configured web search engine and return a markdown numbered list of `{title, link, snippet}`. Three engines are shipped out of the box: **Bing** (default, fallback), **DuckDuckGo**, and **Baidu** — see [Extending](#extending-search-engines) to add more.

#### Parameters

| Parameter | Type | Required | Default | Notes |
|---|---|---|---|---|
| `query` | string | yes | — | Search query |
| `count` | integer | no | `10` | `1-20` results |
| `engine` | string | no | settings | Engine id override |
| `options` | object | no | — | Engine-specific params (merged with `WebConfig.searchEngineOptions`) |

## Network Policy (`WebNetworkPolicy`)

Every tool call passes through `WebNetworkPolicy.assertAllowed(host, config)` before going to the network. The policy checks:

1. **Domain allowlist** (opt-in). When `useAllowlist = true`, only hosts matching one of the patterns in `allowedDomains` are allowed.
   - `example.com` — exact host
   - `*.example.com` — subdomains (not the root domain itself)
   - `*` — match all
   - Empty list with allowlist enabled → deny all
2. **SSRF protection** (always on). Resolves the host and rejects any address in:
   - IPv4: `127.0.0.0/8`, `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `169.254.0.0/16`, `0.0.0.0/8`, `>=224.0.0.0/4`
   - IPv6: `::1`, `fc00::/7` (ULA), `fe80::/10` (link-local)
   - DNS failures are also denied (prevents DNS-rebinding and accidental typos)

The allowlist is the **user-facing opt-in**; SSRF protection is a hard floor that cannot be disabled.

## Settings (`WebConfig`)

Stored as a single JSON blob in `shared_preferences` under the `web_config` key. Edit it in **Settings → Network**:

| Field | Default | Notes |
|---|---|---|
| `webFetchEnabled` | `true` | Master switch for `web_fetch` |
| `webSearchEnabled` | `true` | Master switch for `web_search` |
| `useAllowlist` | `false` | Toggle the domain allowlist |
| `allowedDomains` | `[]` | Patterns (see above) |
| `defaultUserAgent` | Firefox 127 + Tessera tag | Used when a tool call doesn't pass `user_agent` |
| `defaultTimeoutSec` | `20` | HTTP timeout |
| `defaultMaxChars` | `100000` | Truncation threshold for `web_fetch` |
| `searchEngineId` | `"bing"` | Active engine id |
| `searchEngineOptions` | `{mkt: zh-CN, cc: CN, setlang: zh-CN}` | Engine-specific query params |

The `WebConfig` is loaded once at app start by `_TesseraAppState.initState()` and persisted on every change.

## Discover integration

`web_fetch` and `web_search` are exposed to the model as a **first-party skill** (`tessera.core.web`) merged into the compact skill catalog built by `DiscoverManager.buildCompactCatalog`. See [Discover System](discover-system.md) for how the catalog is injected into the system prompt.

## Bing implementation notes

`BingSearchEngine.search` always appends the query parameters:

- `pc=MOZI` and `form=MOZLBR` — these are "Edge mobile" hints that significantly improve result quality (avoiding the bot-detection redirect to `cc.bing.com`)
- A Firefox 127 desktop User-Agent + modern `Accept-*` and `Sec-Fetch-*` headers

The HTML parser uses `package:html` and matches `#b_results .b_algo` containers, extracting `{title: h2 a text, link: h2 a href, snippet: .b_caption p text}`. Entries with empty title or link are skipped. Pagination is via the `first` query parameter (passed in via `options.first`).

## DuckDuckGo implementation notes

`DuckDuckGoSearchEngine.search` hits `https://www.duckduckgo.com/html` (the lite HTML endpoint — the JS lite SPA cannot be rendered over plain `http`). The HTML parser matches `.result.web-result` containers, extracting `{title: h2.result__title a text, link: uddg query param, snippet: a.result__snippet text}`. **Crucial**: DuckDuckGo wraps every result link in a redirect URL of the form `//duckduckgo.com/l/?uddg=<encoded-actual-url>` — the engine decodes the `uddg` query parameter to obtain the real target URL. `web-result` is selected and `ads-result` is filtered out. Pagination is via `s` (zero-indexed start) or `offset` query parameter.

## Baidu implementation notes

`BaiduSearchEngine.search` hits `https://www.baidu.com/s` with the following specifics:

- **Force `ie=utf-8`**: Baidu defaults to `GB2132`; without `ie=utf-8` the body may decode incorrectly.
- **Real URL via `mu` attribute**: Every result container carries a `mu` attribute on the container element with the clean target URL (cleaner than the `href`, which is a Baidu redirect). The engine prefers `mu` and falls back to `href`.
- **Multi-strategy snippet extraction**: The snippet location varies across result types. The engine tries four strategies in order:
  1. `[data-module="abstract"]` container with `.cu-line-clamp-2` or `.cu-line-clamp-3` (most stable for standard web results)
  2. Any `.cu-line-clamp-2/3/4` directly under the item (some rich results)
  3. Legacy `.c-abstract` (old-style Baidu pages)
  4. `.c-color` (fallback for `bk_polysemy` / 百科 rich results without standard snippet area)
- **Container selectors** (no `>` direct-child combinator — some results are wrapped in `.c-group-wrapper`):
  - `#content_left .result-op.c-container` — rich results (词典 / 百科 / AI)
  - `#content_left .result.c-container` — standard web results
- **Title selector**: `h3.t a` (new style) → fallback to `h3 a` (legacy)
- **Pagination**: `pn` query parameter (`pn=10` is page 2 — Baidu counts `pn` in 10-result increments).
- **Headers**: Firefox 152 desktop UA + modern `Accept-*` / `Sec-Fetch-*` headers; Baidu is sensitive to UA and returns empty content if it sees a bot fingerprint.

## Extending search engines

`WebSearchEngine` is an abstract base. To add DuckDuckGo, Google CSE, etc.:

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
    // ... HTML parse .result__body / .result__title / .result__snippet ...
  }
}

// Register at app start (or lazily in WebSearchEngineRegistry.instance):
WebSearchEngineRegistry.instance.register(DuckDuckGoEngine());
```

The engine's `endpoint` host is automatically checked against the allowlist + SSRF policy before any request.

## Tests

- `test/web_network_policy_test.dart` — pure unit tests for allowlist matching and SSRF IP classification. Runs in default `flutter test`.
- `test/web_search_bing_test.dart` — integration tests against real Bing. Tagged `@Tags(['integration'])`; run with `flutter test --tags integration`.
- `test/web_search_duckduckgo_test.dart` — integration + parser tests for DuckDuckGo.
- `test/web_search_baidu_test.dart` — integration + parser tests for Baidu (covers `mu` extraction, multi-strategy snippet fallback, both `result-op` and `result` containers).

## Source layout

```
lib/
├── core/
│   ├── web_network_policy.dart   # Allowlist + SSRF check
│   ├── web_search_engine.dart    # Abstract engine + registry
│   ├── engines/                  # Concrete search engine implementations
│   │   ├── bing.dart
│   │   ├── duckduckgo.dart
│   │   └── baidu.dart
│   └── web_tools.dart            # web_fetch / web_search ToolDefinitions + handlers
├── models/
│   └── web_config.dart           # WebConfig data class + JSON
├── providers/
│   └── web_config_provider.dart  # Riverpod Notifier for WebConfig
├── ui/
│   └── pages/
│       └── web_settings_page.dart # Settings UI
test/
├── web_network_policy_test.dart
├── web_search_bing_test.dart
├── web_search_duckduckgo_test.dart
└── web_search_baidu_test.dart
```
