# 插件系统

本页是 Tessera Lua 插件系统的深入讲解。

## 概述

Tessera 的插件系统是一个沙箱化的 **Lua 5.3** 运行时，由 [`luax`](https://github.com/NaivG/luax) Dart 包提供（由项目作者本人维护，详见 [Lua 运行时](#lua-运行时)），让你可以在运行时通过两种方式扩展应用：

- **TOOL（工具）** —— 主对话模型可以通过 function-calling 调用的函数，结果以文本形式返回，并合并回对话中（包装为 `ToolResult`）。
- **SKILL（技能）** —— 一段简短的 Markdown 描述，会被追加到系统提示中，让模型知道**何时**该使用你注册的 TOOL。

每个插件都是一个文件夹，包含一个 `plugin.json` manifest 和一个 Lua 入口脚本。插件既可以随应用**捆版（bundled）**发布（位于 `assets/plugins/` 下），也可以让用户以 `.plugin` ZIP 包形式**自行安装**（解压到应用的 documents 目录）。在**插件**页面可以热启用 / 热禁用 —— 无需重启应用。

| 关注点 | 位置 |
|---|---|
| Manifest 数据模型 | [`lib/plugin/plugin_metadata.dart`](../../lib/plugin/plugin_metadata.dart) |
| Lua 沙箱 + 桥接 | [`lib/plugin/lua_plugin_host.dart`](../../lib/plugin/lua_plugin_host.dart) |
| 文件系统安装 / 卸载 | [`lib/plugin/plugin_manager.dart`](../../lib/plugin/plugin_manager.dart) |
| 生命周期 / 工具分发 | [`lib/plugin/plugin_registry.dart`](../../lib/plugin/plugin_registry.dart) |
| 可选 Lua 模块（http/json/html2md/base64） | [`lib/plugin/addons/`](../../lib/plugin/addons/) |
| Lua 运行时（fork） | [`luax`](https://github.com/NaivG/luax)（通过 `pubspec.yaml` 引入） |
| UI 页面 | [`lib/ui/pages/plugin_page.dart`](../../lib/ui/pages/plugin_page.dart) |

## 插件 Manifest（`plugin.json`）

每个插件目录都以一个 manifest 开头。Schema 由 [`PluginMetadata.fromJson`](../../lib/plugin/plugin_metadata.dart) 定义：

```json
{
  "id": "com.tessera.time",
  "name": "时间工具",
  "version": "1.0.0",
  "author": "Tessera",
  "description": "提供当前时间、strftime 格式化、时区转换等工具",
  "entryPoint": "main.lua",
  "homepage": ""
}
```

| 字段 | 必填 | 默认值 | 说明 |
|---|---|---|---|
| `id` | **是** | `""` | 反向域名风格，例如 `com.tessera.example` —— 必须唯一；同时作为磁盘上的目录名（经过 sanitize） |
| `name` | 否 | `""` | 插件页面中显示的名称 |
| `version` | 否 | `"0.0.0"` | semver 字符串 |
| `author` | 否 | `""` | 作者 / 维护者 |
| `description` | 否 | `""` | UI 中显示的简短说明 |
| `entryPoint` | 否 | `"main.lua"` | 相对于插件目录的 Lua 入口脚本路径 |
| `homepage` | 否 | `null` | 可选的项目首页 URL |

所有字符串字段都允许缺失，只有 `id` 是真正必填的。

## `tessera` 桥接 API

当你的 Lua 脚本运行时，[`LuaPluginHost._setupBridge()`](../../lib/plugin/lua_plugin_host.dart) 会向 Lua VM 注入一个名为 `tessera` 的全局表，对外暴露三个调用：

```lua
-- 1) 打印调试信息（输出到 Flutter 日志）
tessera.log("Time Plugin loaded")

-- 2) 注册一个 SKILL —— 文本会被追加到系统提示中。
--    `tags` 和 `capabilities` 会被发现系统索引，
--    以便 LLM 按关键字或能力查找该 skill。
tessera.register_skill({
  name = "时间工具",
  description = "当用户询问当前时间、时间戳或时区转换时，使用 get_current_time / format_time / convert_timezone 工具。",
  tags         = { "time", "datetime" },
  capabilities = { "time.current", "time.format" },
})

-- 3) 注册一个 TOOL —— 可被 LLM 调用的函数。
--    tags 与 capabilities 同样会被发现系统索引。
tessera.register_tool({
  name = "get_current_time",
  description = "返回指定 IANA 时区的当前时间。",
  tags         = { "time" },
  capabilities = { "time.current" },
  parameters = {
    timezone = { type = "string", description = "IANA 时区，如 Asia/Shanghai", required = false },
    format   = { type = "string", description = "iso / timestamp / human",        required = false },
  },
  handler = function(args)
    local tz  = args["timezone"] or "UTC"
    local fmt = args["format"]   or "iso"
    -- ...计算并返回字符串...
    return "2026-06-05T14:23:45+08:00"
  end,
})
```

`handler` 就是一个普通 Lua 函数：它以 Lua 表的形式接收 LLM 传来的参数映射，必须返回一个 `string`。宿主会把返回值包装为 [`lib/models/tool.dart`](../../lib/models/tool.dart) 中定义的 `ToolResult`，再送回主模型。

随后，`PluginRegistry.buildSkillBlocks()` 会把所有已注册技能的 `name` + `description` 拼成一个**紧凑目录**注入到系统提示中。完整的 per-skill / per-tool schema 不会随 prompt 一起发送 —— LLM 通过 `discover` 工具获取轻量摘要，`ToolCallValidator` 会在 LLM 调用参数错误时把完整 schema 返回给模型（参见 [发现系统](discover-system.md)）。

## 多文件插件

对稍大一点的插件，把辅助模块放到和 `main.lua` 同级（或子目录）的位置，通过标准 Lua 5.3 `require()` 加载。每个插件的 `_G` 因此保持干净，跨插件也不会冲突。

目录约定：

```
my_plugin/
├── plugin.json
├── main.lua          # entryPoint
├── calc.lua          # helper,require("calc") 命中
├── latex.lua         # helper,require("latex") 命中
└── lib/
    └── types.lua     # 子目录 helper,require("lib.types") 命中(仅已安装)
```

`LuaPluginHost.loadPluginFromDirectory` 里实现的模块加载规则：

- 插件目录下所有 helper（按文件名升序）会被编译并注册到 `package.preload[<modname>]`。**编译时不执行** —— 只有 `require()` 时才跑（lazy 加载）。
- 对**已安装**插件（真实文件系统路径），宿主会把 `<base>/?.lua;<base>/?/init.lua` 追加到 `package.path`，于是 `require("lib.types")` 能解析为 `<base>/lib/types.lua`。跨平台的 `.` → `dirSep` 转换由 luax 的 `_luaSearcher` 完成。
- 对**捆版**插件（asset 前缀 `assets/...`），`package.path` 故意不动 —— Flutter asset 包在 web/Android/iOS 上不是文件系统，luax 的 `_luaSearcher` 会抛 "file system not supported" 这种容易误导的错误。捆版 helper 必须走 `package.preload`（即放在插件目录顶级 .lua 文件）；子目录分级只对已安装插件生效。

推荐写法（**唯一**受支持的多文件模式）：

```lua
-- calc.lua (helper)
local M = {}
function M.add(a, b) return a + b end
function M.mul(a, b) return a * b end
return M

-- main.lua (入口)
local calc  = require("calc")        -- 同目录,package.preload 命中
local types = require("lib.types")  -- 子目录,package.path 命中(仅已安装)

tessera.register_tool({
  name = "calc_add",
  description = "两数相加",
  parameters = {
    a = { type = "number", required = true },
    b = { type = "number", required = true },
  },
  handler = function(args)
    return tostring(calc.add(tonumber(args.a), tonumber(args.b)))
  end,
})
```

几个值得知道的语义：

- `package.preload[modname]` 持的是 helper 源文件**编译后的 chunk**。`require()` 用 modname 作为第一个参数调用它（可以忽略），返回的值被 Lua 缓存到 `package.loaded[modname]`。后续 `require()` 命中缓存。
- helper 顶层代码（`return M` 之前的部分）**只在第一次 require 时跑一次**。插件作者天然拿到 lazy 初始化 —— 某个 helper 没有被 `require()` 的话，它的副作用就不会发生。
- 因为走的是 chunk 加载（不是文件加载），错误信息仍用默认的 `[string "..."]` chunk 名。错误里显示真实文件名是 luax 的未来功能。

## 生命周期

[`PluginRegistry`](../../lib/plugin/plugin_registry.dart) 是一个单例，统一管理插件状态。典型启动流程（在 `ChatNotifier.init()` 中调用）：

```dart
final registry = PluginRegistry();
await registry.scanAll();          // 扫描捆版 + 已安装
await registry.enableAll();        // 只启用 installed 插件
registry.registerTo(toolRegistry); // 把 TOOL 暴露给 LLM
```

> **Bundled 插件不会自动加载**。`enableAll()` 会跳过 `PluginOrigin.bundled` 的条目，bundled 插件必须在插件页手动点 Install 走 [installFromAssets](#bundled-插件的手动安装) 复制到 `documents/plugins/`，然后才能被启用。

内部步骤：

1. **`scanAll()`** 调用 `PluginManager.scanBundled()`（读取 [`assets/plugins/plugins_index.json`](../../assets/plugins/plugins_index.json) 这个白名单）和 `PluginManager.scanInstalled()`（枚举 `getApplicationDocumentsDirectory()/plugins/` 目录）。
2. **`enableAll()`** 只对 `PluginOrigin.installed` 的插件调 `enable(id)`——bundled 插件不进入 `_activeHosts`，其工具不会出现在 `ToolRegistry` 里。
3. **`enable(id)`** 为指定插件创建 `LuaPluginHost`，运行该插件的 Lua 启动序列（参见[Lua 运行时](#lua-运行时)），加载入口脚本，并以 `pluginId` 为 key 缓存宿主。
4. **`registerTo(toolRegistry)`** 遍历每个宿主的 `toolDefinitions`，把 `callTool` 绑为分发器；`unregisterFrom` 负责清理。单插件的开关、卸载、ZIP 安装都走同一个 `PluginRegistry`。

## 发现与安装

Tessera 区分两种插件来源（`PluginOrigin`）：

- **Bundled（捆版）** —— 通过 [`assets/plugins/plugins_index.json`](../../assets/plugins/plugins_index.json) 中的 id 白名单显式列出。注册表从 asset bundle 读取每个目录的 `plugin.json` 用来**陈列在插件页**，但**不会**自动加载；需要用户主动 Install。
- **Installed（已安装）** —— 从 `.plugin` ZIP 解压，或从 bundled 走 `installFromAssets` 复制，得到 `getApplicationDocumentsDirectory()/plugins/<sanitized_id>/`。Sanitize 后的 id 会把 `.` 和 `-` 替换为 `_`。只有 installed 插件会被 `enableAll()` 启用。

### Bundled 插件的手动安装

插件页面的「捆绑插件源」区域列出所有 bundled 插件，每张卡只有 Install 按钮，没有启用/禁用开关。点 Install 会触发 `PluginRegistry.installFromAssets(assetPluginId)`：

1. `PluginManager.installFromAssets` 用 `AssetManifest` 枚举 `assets/plugins/<id>/` 下所有声明过的资源（plugin.json / 入口脚本 / helper `.lua` / 子目录 / icon / README），按相对路径写入 `documents/plugins/<sanitized_id>/`。
2. 注册表把该插件从 bundled 切换为 installed，更新 `_pluginOrigins`，并把 relativeId 加入 `_originallyBundled`，方便后续卸载时把 bundled 条目还回去。
3. 自动 `enable` 新安装的插件。

卸载一个曾经过 bundled 路径安装的插件时，`uninstallPlugin` 会从 `assets/plugins/<id>/plugin.json` 重建 bundled 条目并放回 `_allEntries`，用户可以在插件页再次看到并重新 Install。

Tessera 提供了一个官方打包 CLI: [`plugins/pack_plugin.py`](../../plugins/pack_plugin.py)

用法: 

```bash
# 安装 lupa（用于 Lua 静态检查）
pip install lupa

# 校验插件目录（manifest + Lua 静态语法检查）
python plugins/pack_plugin.py validate plugins/my_plugin

# 打成 .plugin ZIP（默认输出到 ./<sanitized_id>-<version>.plugin）
python plugins/pack_plugin.py pack plugins/my_plugin -o dist/

# 未安装 lupa 时可跳过 Lua 静态检查
python plugins/pack_plugin.py pack plugins/my_plugin --skip-lua-check
```

### UI 安装流程

**插件**页面（[`lib/ui/pages/plugin_page.dart`](../../lib/ui/pages/plugin_page.dart)）通过 [`file_picker`](https://pub.dev/packages/file_picker) 接受 `.plugin` ZIP，弹出确认对话框展示名称 / 版本 / 作者 / 描述，确认后解压并启用。该页面同时列出所有 Bundled 插件，支持一键安装。

## Lua 运行时

插件跑在沙箱化的 **Lua 5.3** 虚拟机上，由 [`luax`](https://github.com/NaivG/luax) Dart 包提供（在 `pubspec.yaml` 中以 `git:` 依赖声明）。该包由项目作者本人维护；原先的 `lua_dardo_plus` 已被替换。

### 可选 Lua 扩展模块

除 Lua 5.3 标准库外，宿主还通过 [`lib/plugin/addons/`](../../lib/plugin/addons/) 暴露以下可选模块：

| 模块 | 用途 |
|---|---|
| `http` | `http.get / http.post`（状态码、响应头、响应体） |
| `json` | `json.encode / json.decode` |
| `html2md` | `html2md.convert(html)`，将 HTML 转换为 Markdown |
| `base64` | `base64.encode / base64.decode` |

这些模块在 `LuaPluginHost._setupBridge()` 中挂载，插件作者可以直接以普通 Lua 函数的方式调用，无需额外配置。

## 插件编写指南

### 方式 A —— Bundled（随应用发布）

1. 创建 `assets/plugins/<dir>/plugin.json` 与 `<dir>/main.lua`（以及可选的 helper / 资源）。
2. 把 id 加入 [`assets/plugins/plugins_index.json`](../../assets/plugins/plugins_index.json)（例如 `["example_hello", "my_plugin"]`）。
3. 在 [`pubspec.yaml`](../../pubspec.yaml) 的 `flutter: assets:` 块中注册这些文件，然后执行 `flutter pub get`。
4. 重新构建应用；新插件会出现在插件页面的「Bundled Sources」区域。
5. **插件默认不加载**——用户需要在该卡片点 Install，把插件复制到 `documents/plugins/`，之后才会出现在 Installed 列表并被启用。

### 方式 B —— 用户可安装的 `.plugin` 包

1. 准备一个目录，包含 `plugin.json`、`main.lua` 以及可选的 `icon.png` / `README.md`。
2. 执行 `python plugins/pack_plugin.py validate <folder>` 检查 manifest + Lua 语法，再 `python plugins/pack_plugin.py pack <folder> -o <out_dir>/` 打包。
3. 分发 `.plugin` 文件。用户在插件页面的"Install from file"卡片安装即可。ZIP 布局要求 `plugin.json` 位于 ZIP 根目录（或单层子目录 —— 两种布局 manager 都能处理）。

### 编写 `main.lua`

在顶层调用 `tessera.register_skill({...})` 与一个或多个 `tessera.register_tool({...})`。handler 接收一个 Lua 表作为参数，必须返回字符串。除了桥接 API 外，插件还可以使用完整的 Lua 标准库:`os`、`string`、`math`、`table` 等。

## 内置示例

### [`assets/plugins/example_hello/`](../../assets/plugins/example_hello/)

"Hello World" 示例插件 —— 56 行，1 个 SKILL + 1 个多语言 `greeting` TOOL。随应用 Bundled，并在 `plugins_index.json` 中注册。可作为最简模板：

```lua
tessera.register_skill({
  name = "问候技能",
  description = "我有一个 greeting 工具，可以用不同语言向用户打招呼。"
})

tessera.register_tool({
  name = "greeting",
  description = "用指定语言向用户打招呼",
  parameters = {
    name     = { type = "string", description = "要问候的用户名", required = true  },
    language = { type = "string", description = "语言代码（zh, en, ja, fr…）", required = false },
  },
  handler = function(args)
    local name = args["name"] or "World"
    local lang = args["language"] or "zh"
    -- ...查找 greetings[lang] 或回退到英文...
    return "Hello, " .. name .. "!"
  end,
})
```

## 参见

- [`lib/plugin/plugin.dart`](../../lib/plugin/plugin.dart) —— 公共 barrel，大多数调用方只需 import 一次
- [`lib/ui/pages/plugin_page.dart`](../../lib/ui/pages/plugin_page.dart) —— 安装 / 启用 / 卸载 UI
- [`plugins/pack_plugin.py`](../../plugins/pack_plugin.py) —— 官方打包工具
- [`luax`](https://github.com/NaivG/luax) —— Lua 运行时包，由项目作者本人维护
- [`lib/models/tool.dart`](../../lib/models/tool.dart) —— `ToolDefinition` / `ToolCall` / `ToolResult` 类型定义
- [`lib/core/tool_registry.dart`](../../lib/core/tool_registry.dart) —— 插件宿主注册 TOOL 时写入的全局工具表
- [发现系统](discover-system.md) —— skill / tool 的 tag 与 capability 如何喂给 `discover` 工具以及 `ToolCallValidator`
