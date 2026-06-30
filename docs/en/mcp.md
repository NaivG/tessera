# MCP Servers

Tessera can connect to external [Model Context Protocol](https://modelcontextprotocol.io/) (MCP) servers and expose their tools to the LLM through the same function-calling loop as first-party tools (web_fetch / web_search / workspace_*).

## When to use MCP instead of Lua plugins

| Need | Choose |
|---|---|
| Pure-Dart, no external process, hot-reload friendly, in-process sandboxing | [Lua plugin](plugin-system.md) |
| Re-use an existing MCP server (official `@modelcontextprotocol/*` servers, community servers, your own) | MCP server |
| Need stdio-based tooling written in Python / Node / Go / Rust | MCP server |
| Need a remote HTTP / SSE endpoint with OAuth | MCP server (v2 — v1 uses static Bearer tokens) |

The two systems share the same downstream plumbing: tools register into [`ToolRegistry`](../../lib/core/tool_registry.dart), get discovered through the [`discover` meta-tool](discover-system.md), and appear in the LLM's `tools` schema under namespaced names.

## Supported transports (v1)

| Transport | Use case | Examples |
|---|---|---|
| **stdio** | Local subprocess spawned by Tessera. **Desktop only** — disabled on Web / Android / iOS in v1 (see [Limitations](#limitations-deferred-to-v2)). | `@modelcontextprotocol/server-filesystem`, custom Python servers |
| **HTTP / SSE** | Remote Streamable HTTP endpoint. Available on all platforms. | Cloud-hosted MCP gateways, internal services |

## Adding an MCP server

1. **Settings → 额外功能 / Extra Features → MCP 服务器 / MCP Servers**
2. Tap **+ 添加服务器 / Add Server**
3. Pick a transport:
   - **stdio** — fill in `command` (must be an absolute path on desktop, e.g. `/usr/bin/python` or `C:\python.exe`), `args` (one per line), optional `cwd` and `env` (one `KEY=VALUE` per line)
   - **HTTP** — fill in `url` (`http://localhost:8080` for local development, `https://...` for production) and optional `authToken` (sent as `Authorization: Bearer ...`)
4. Tap **测试连接 / Test Connection** — Tessera spawns the process (or opens the HTTP session), runs the MCP `initialize` handshake + `listTools`, and reports the number of tools discovered
5. Tap **保存 / Save** to persist the configuration

Saved servers auto-reconnect the next time Tessera starts (during `ChatNotifier.init()`).

## Tool namespacing

MCP tools from different servers can collide on name. To prevent ambiguity every MCP tool is registered under `{serverId}__{toolName}`, where `serverId` is a uuid v4 assigned at creation time.

Example: if you have two MCP servers both exposing a `list` tool, the LLM sees:

- `b5e1...__list` (server A)
- `7a42...__list` (server B)

The tool description is prefixed with `[mcp:ServerDisplayName]` so the model can attribute calls. Tags and capabilities are auto-derived:

```dart
tags:       {'mcp', '<serverId>'}
capabilities: {'mcp.<serverId>.<toolName>'}
```

These flow through `DiscoverManager` automatically — no system-prompt edits needed.

## Result handling

| MCP content | Tessera rendering |
|---|---|
| `TextContent` | Concatenated into the tool result text |
| `ImageContent` | Decoded base64 → `MediaLibrary` → image bubble (mirrors `image_generate` pipeline) |
| `AudioContent` | Decoded base64 → `MediaLibrary` → audio attachment |
| `EmbeddedResource` / `ResourceLink` / other | JSON-encoded into the text result |
| `result.isError == true` | Returned as `ToolResult(isError: true)` — the model sees the error and can retry / fall back |

When the text portion is empty, the full `result.toJson()` is JSON-encoded into the content field so the model still gets a structured payload.

## Failure modes

| Symptom | Cause | Fix |
|---|---|---|
| Save button shows "请先测试连接后再保存" | You tapped Save without testing first | Tap **Test Connection** |
| Test shows "command 必须为绝对路径" | Relative path on desktop | Use an absolute path |
| Test shows "URL 必须以 http:// 或 https:// 开头" | Scheme missing | Prefix with `http://` or `https://` |
| Tool call returns `isError: true` "MCP server ... is not connected" | Subprocess died (e.g. killed externally) | Re-test from the MCP page; failure is reflected in the connection badge |
| Tool never appears | Server failed to connect at startup | Open MCP page → check badge "Disconnected" → toggle off-on to retry |

## Security

| Risk | Mitigation in v1 |
|---|---|
| **Arbitrary stdio execution** — a malicious MCP server can run any code the OS user can run | Only add servers you trust. `command` must be an absolute path (no `PATH` resolution surprises). |
| **Bearer tokens in shared_preferences** | Stored as plain text in app settings; same security boundary as `webConfig.authToken`. Don't paste long-lived production tokens if you share the device. |
| **Plain HTTP** | Allowed (for local development servers) but no SSRF protection; **don't** point this at untrusted URLs. |

## Limitations (deferred to v2)

- OAuth / `OAuthClientProvider` (mcp_dart already supports it — v1 uses static `authToken`)
- Task-based tool execution (`tasks/call`)
- stdio on Web / mobile is **disabled in v1** (the UI hides the segment and `McpServerConfig.isStdioSupported` returns false on those platforms). Existing stdio configs persist but are force-disabled in memory and round-trip back to enabled on desktop.
- MCP resources / prompts (v1 only exposes `tools`)
- Automatic reconnection with exponential backoff (v1: process dies → next chat re-tests)
- Per-tool confirmation dialogs (treat MCP tools the same as first-party tools)

## Architecture

```
lib/
├── mcp/
│   ├── mcp_client.dart          — McpClientWrapper (mcp_dart McpClient + Transport)
│   ├── mcp_tool_adapter.dart    — CallToolResult → ToolResult converter
│   └── mcp_registry.dart        — factory singleton, lifecycle, ToolRegistry integration
├── models/
│   └── mcp_server_config.dart   — JSON-serialized server config
├── providers/
│   └── mcp_config_provider.dart — Riverpod Notifier, persists via SettingsService
├── services/
│   └── settings_service.dart    — +getMcpServers / +setMcpServers
└── ui/
    ├── pages/mcp_page.dart         — list + add/edit/delete UI
    └── widgets/mcp_server_edit_sheet.dart — stdio/HTTP form with test-on-save
```

The integration mirrors the existing **Plugin** registry pattern (`lib/plugin/plugin_registry.dart`) — a factory singleton instead of a Riverpod-managed notifier, to keep mcp_dart's transport lifecycle out of Riverpod's rebuild churn.

## See also

- [Plugin System](plugin-system.md) — alternative extension mechanism
- [Discover System](discover-system.md) — how MCP tools get catalogued for the model
- [Workspace Tools](workspace-tools.md) — sandboxed file tools (separate subsystem)
