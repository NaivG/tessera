# MCP 服务器

Tessera 可以连接外部 [Model Context Protocol](https://modelcontextprotocol.io/) (MCP) 服务器,并把它们的工具通过与第一方工具（web_fetch / web_search / workspace_*）**相同**的 function-calling 流程暴露给 LLM。

## 何时选 MCP 而不是 Lua 插件

| 需求 | 选择 |
|---|---|
| 纯 Dart、无外部进程、热重载友好、进程内沙箱 | [Lua 插件](plugin-system.md) |
| 复用已有的 MCP 服务器（官方 `@modelcontextprotocol/*` 服务器、社区服务器、自研） | MCP 服务器 |
| 需要用 Python / Node / Go / Rust 写 stdio 工具 | MCP 服务器 |
| 需要远程 HTTP / SSE 端点 + OAuth | MCP 服务器（v2 — v1 用静态 Bearer token） |

两套系统共用下游：工具都注册进 [`ToolRegistry`](../../lib/core/tool_registry.dart),通过 [`discover` meta-tool](discover-system.md) 被模型发现,以带命名空间的名字出现在 LLM 的 `tools` schema 里。

## 支持的传输方式（v1）

| 传输 | 用途 | 例子 |
|---|---|---|
| **stdio** | Tessera 拉起的本地子进程。**仅桌面端** —— v1 在 Web / Android / iOS 上禁用（参见 [限制](#限制推迟到-v2)）。 | `@modelcontextprotocol/server-filesystem`、自研 Python 服务器 |
| **HTTP / SSE** | 远程 Streamable HTTP 端点。全平台可用。 | 云端 MCP 网关、内网服务 |

## 添加一个 MCP 服务器

1. **设置 → 额外功能 → MCP 服务器**
2. 点击 **+ 添加服务器**
3. 选择传输方式：
   - **stdio** — 填 `command`（桌面端必须是绝对路径,如 `/usr/bin/python` 或 `C:\python.exe`）、`args`（每行一个）、可选的 `cwd` 与 `env`（每行 `KEY=VALUE`）
   - **HTTP** — 填 `url`（本地开发用 `http://localhost:8080`,生产用 `https://...`）和可选的 `authToken`（会作为 `Authorization: Bearer ...` 发送）
4. 点击 **测试连接** —— Tessera 启动子进程（或建立 HTTP 会话）,执行 MCP 的 `initialize` 握手 + `listTools`,并回报发现的工具数量
5. 点击 **保存** 持久化配置

已保存的服务器会在 Tessera 下次启动时（`ChatNotifier.init()` 中）自动重连。

## 工具命名空间

不同 MCP 服务器可能提供同名工具。为避免歧义,每个 MCP 工具以 `{serverId}__{toolName}` 注册,其中 `serverId` 是创建时分配的 uuid v4。

举例:如果两个 MCP 服务器都暴露 `list` 工具,LLM 看到的是：

- `b5e1...__list`（服务器 A）
- `7a42...__list`（服务器 B）

工具描述会带 `[mcp:服务器显示名]` 前缀,模型可以据此归属调用。Tags 和 capabilities 自动派生：

```dart
tags:       {'mcp', '<serverId>'}
capabilities: {'mcp.<serverId>.<toolName>'}
```

这些会通过 `DiscoverManager` 自动流入 —— **无需**改系统提示词。

## 结果处理

| MCP 内容 | Tessera 渲染 |
|---|---|
| `TextContent` | 拼接到工具结果文本中 |
| `ImageContent` | 解码 base64 → `MediaLibrary` → 图片气泡（与 `image_generate` 同管线） |
| `AudioContent` | 解码 base64 → `MediaLibrary` → 音频附件 |
| `EmbeddedResource` / `ResourceLink` / 其他 | JSON 编码进文本结果 |
| `result.isError == true` | 返回为 `ToolResult(isError: true)` —— 模型能看到错误并重试/降级 |

当文本部分为空时,把整个 `result.toJson()` JSON 编码后写入 content 字段,模型仍能拿到结构化载荷。

## 失败模式

| 现象 | 原因 | 修复 |
|---|---|---|
| 保存按钮提示"请先测试连接后再保存" | 没测试就保存了 | 点击 **测试连接** |
| 测试提示"command 必须为绝对路径" | 桌面端用了相对路径 | 改成绝对路径 |
| 测试提示"URL 必须以 http:// 或 https:// 开头" | 缺协议头 | 加 `http://` 或 `https://` |
| 工具调用返回 `isError: true` "MCP server ... is not connected" | 子进程死了（被外部 kill 等） | 在 MCP 页重新测试；连接徽章会反映 |
| 工具始终不出现 | 启动时该服务器连接失败 | 打开 MCP 页 → 看"未连接"徽章 → 关闭后重新启用 |

## 安全

| 风险 | v1 缓解措施 |
|---|---|
| **任意 stdio 执行** —— 恶意 MCP 服务器能跑 OS 用户能跑的所有代码 | 只添加你信任的服务器。`command` 必须是绝对路径（避免 `PATH` 解析的意外）。 |
| **Bearer token 明文存于 shared_preferences** | 与 `webConfig.authToken` 同安全边界；多人共用设备时不要贴长期生产 token。 |
| **明文 HTTP** | 允许（用于本地开发服务器）,但**没有** SSRF 防护；**不要**把它指向不受信任的 URL。 |

## 限制（推迟到 v2）

- OAuth / `OAuthClientProvider`（mcp_dart 已支持 —— v1 用静态 `authToken`）
- 基于任务的工具执行（`tasks/call`）
- Web / 移动端的 stdio 在 **v1 已禁用**（UI 隐藏 stdio 段,`McpServerConfig.isStdioSupported` 在这些平台返回 false）。已有的 stdio 配置保留但内存中强制 disabled,在桌面端打开同一份 shared_preferences 会自动恢复 enabled。
- MCP 资源 / 提示词（v1 只暴露 `tools`）
- 指数退避自动重连（v1：进程死了就死了,下次聊天再测试）
- 逐工具确认弹窗（MCP 工具等同第一方工具处理）

## 架构

```
lib/
├── mcp/
│   ├── mcp_client.dart          — McpClientWrapper（封装 mcp_dart 的 McpClient + Transport）
│   ├── mcp_tool_adapter.dart    — CallToolResult → ToolResult 转换
│   └── mcp_registry.dart        — 工厂单例、生命周期、ToolRegistry 集成
├── models/
│   └── mcp_server_config.dart   — JSON 序列化的服务器配置
├── providers/
│   └── mcp_config_provider.dart — Riverpod Notifier,经 SettingsService 持久化
├── services/
│   └── settings_service.dart    — +getMcpServers / +setMcpServers
└── ui/
    ├── pages/mcp_page.dart         — 列表 + 增删改 UI
    └── widgets/mcp_server_edit_sheet.dart — stdio/HTTP 表单,保存前测试
```

集成方式镜像现有的 **Plugin** 注册表（`lib/plugin/plugin_registry.dart`）—— 工厂单例而不是 Riverpod 管理的 notifier,把 mcp_dart 的传输生命周期与 Riverpod 的重建 churn 解耦。

## 相关阅读

- [插件系统](plugin-system.md) —— 替代的扩展机制
- [发现系统](discover-system.md) —— MCP 工具如何被模型编目
- [工作空间工具](workspace-tools.md) —— 沙箱文件工具（独立子系统）
