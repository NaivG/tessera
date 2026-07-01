# Plugin System

Tessera's Lua plugin system.

## Overview

Tessera's plugin system is a sandboxed **Lua 5.3** runtime — powered by the [`luax`](https://github.com/NaivG/luax) Dart package, maintained by the project owner (see [Lua Runtime](#lua-runtime) for details) — that lets you extend the app at runtime in two ways:

- **TOOL** — a function the main chat model can invoke via function-calling. Results are returned as text and merged back into the conversation as a `ToolResult`.
- **SKILL** — a short markdown description appended to the system prompt so the model knows *when* to use your TOOLs.

Each plugin is a folder containing a `plugin.json` manifest and a Lua entry script. Plugins can be **bundled** with the app (shipped under `assets/plugins/`) or **user-installed** as `.plugin` ZIPs (extracted into the app's documents directory). Hot-enable / hot-disable from the Plugins page — no app restart required.

| Layer | Source |
|---|---|
| Manifest schema | [`lib/plugin/plugin_metadata.dart`](../../lib/plugin/plugin_metadata.dart) |
| Lua sandbox + bridge | [`lib/plugin/lua_plugin_host.dart`](../../lib/plugin/lua_plugin_host.dart) |
| Filesystem install/uninstall | [`lib/plugin/plugin_manager.dart`](../../lib/plugin/plugin_manager.dart) |
| Lifecycle / tool dispatch | [`lib/plugin/plugin_registry.dart`](../../lib/plugin/plugin_registry.dart) |
| Optional Lua modules (http/json/html2md/base64) | [`lib/plugin/addons/`](../../lib/plugin/addons/) |
| Lua runtime (fork) | [`luax`](https://github.com/NaivG/luax) (sourced via `pubspec.yaml`) |
| UI surface | [`lib/ui/pages/plugin_page.dart`](../../lib/ui/pages/plugin_page.dart) |

## Plugin Manifest (`plugin.json`)

Every plugin folder starts with a manifest. The schema is defined by [`PluginMetadata.fromJson`](../../lib/plugin/plugin_metadata.dart):

```json
{
  "id": "com.tessera.time",
  "name": "Time Tools",
  "version": "1.0.0",
  "author": "Tessera",
  "description": "Provides current-time, strftime formatting, and timezone conversion tools",
  "entryPoint": "main.lua",
  "homepage": ""
}
```

| Field | Required | Default | Notes |
|---|---|---|---|
| `id` | **yes** | `""` | Reverse-DNS, e.g. `com.tessera.example` — must be unique; also used (sanitized) as the on-disk directory name |
| `name` | no | `""` | Display name shown in the Plugins page |
| `version` | no | `"0.0.0"` | Semver string |
| `author` | no | `""` | Author / maintainer |
| `description` | no | `""` | Short summary shown in the UI |
| `entryPoint` | no | `"main.lua"` | Lua script path, relative to the plugin folder |
| `homepage` | no | `null` | Optional URL |

All string fields are tolerant of missing keys; only `id` is strictly required.

## The `tessera` Bridge API

When your Lua script runs, a global table named `tessera` is injected into the Lua VM by [`LuaPluginHost._setupBridge()`](../../lib/plugin/lua_plugin_host.dart). It exposes three calls:

```lua
-- 1) Log a debug message (visible in the Flutter log)
tessera.log("Time Plugin loaded")

-- 2) Register a SKILL — text appended to the system prompt.
--    `tags` and `capabilities` are indexed by the Discover system
--    so the LLM can find this skill by keyword or capability.
tessera.register_skill({
  name = "Time Tools",
  description = "When the user asks about the current time, timestamps, or timezone conversions, use the get_current_time / format_time / convert_timezone tools.",
  tags         = { "time", "datetime" },
  capabilities = { "time.current", "time.format" },
})

-- 3) Register a TOOL — an LLM-callable function.
--    Tags and capabilities are also indexed for the Discover system.
tessera.register_tool({
  name = "get_current_time",
  description = "Return the current time in a given IANA timezone.",
  tags         = { "time" },
  capabilities = { "time.current" },
  parameters = {
    timezone = { type = "string", description = "IANA tz, e.g. Asia/Shanghai", required = false },
    format   = { type = "string", description = "iso / timestamp / human",        required = false },
  },
  handler = function(args)
    local tz  = args["timezone"] or "UTC"
    local fmt = args["format"]   or "iso"
    -- ...compute and return a string...
    return "2026-06-05T14:23:45+08:00"
  end,
})
```

A `handler` is just a Lua function: it receives the LLM's argument map as a Lua table and must return a `string`. The host wraps the result in a `ToolResult` (defined in [`lib/models/tool.dart`](../../lib/models/tool.dart)) and feeds it back to the main model.

`PluginRegistry.buildSkillBlocks()` then concatenates every registered skill's `name` + `description` into a compact catalog that's injected into the system prompt. The full per-skill / per-tool schemas are **not** sent in the prompt — the LLM calls the `discover` tool to get lightweight summaries, and `ToolCallValidator` returns the full schema when the LLM's call is malformed (see [Discover System](discover-system.md)).

## Multi-file Plugins

For non-trivial plugins, put helper modules in the plugin folder alongside `main.lua`. They are loaded via standard Lua 5.3 `require()`, so collisions don't happen across plugins.

Helper layout:

```
my_plugin/
├── plugin.json
├── main.lua          # entryPoint
├── calc.lua          # helper, becomes require("calc")
├── latex.lua         # helper, becomes require("latex")
└── lib/
    └── types.lua     # subdir helper, becomes require("lib.types")
```

Module loading rules implemented in [`LuaPluginHost.loadPluginFromDirectory`](../../lib/plugin/lua_plugin_host.dart):

- All helpers in the plugin folder (sorted by filename) are compiled and registered into `package.preload[<modname>]`. They do **not** execute at preload time — they execute lazily, only when something `require()`s them.
- For **installed** plugins (real filesystem path), the host also extends `package.path` with `<base>/?.lua;<base>/?/init.lua`, so `require("lib.types")` resolves to `<base>/lib/types.lua`. The cross-platform `.` → `dirSep` translation is handled by luax's `_luaSearcher`.
- For **bundled** plugins (asset path prefix `assets/...`), `package.path` is deliberately left alone — Flutter's asset bundle isn't a filesystem on web/Android/iOS, and luax's `_luaSearcher` would otherwise emit a confusing "file system not supported" error. Bundled helpers must go in `package.preload` (i.e. be a top-level helper file in the plugin folder). Recursive subdirs for bundled plugins require the source to be flattened into a top-level file.

Authoring pattern (this is the *only* supported multi-file pattern):

```lua
-- calc.lua (helper)
local M = {}
function M.add(a, b) return a + b end
function M.mul(a, b) return a * b end
return M

-- main.lua (entry point)
local calc = require("calc")          -- same-folder, package.preload hit
local types = require("lib.types")    -- subdir, package.path hit (installed only)

tessera.register_tool({
  name = "calc_add",
  description = "Add two numbers",
  parameters = {
    a = { type = "number", required = true },
    b = { type = "number", required = true },
  },
  handler = function(args)
    return tostring(calc.add(tonumber(args.a), tonumber(args.b)))
  end,
})
```

Semantics worth knowing:

- The chunk inside `package.preload[modname]` is *the compiled source* of the helper. `require()` calls it with the modname as the first arg (you can ignore it), and Lua caches the returned value in `package.loaded[modname]`. Subsequent `require()` calls hit the cache.
- A helper's top-level code (anything before `return M`) runs **once, on first require**. Plugin authors get lazy initialization for free: skip a `require()` and that helper's side effects never happen.
- Because the script is chunk-loaded (not file-loaded), error messages still use the default `[string "..."]` chunk name. Real filenames in errors are a future luax feature.

## Lifecycle

[`PluginRegistry`](../../lib/plugin/plugin_registry.dart) is a singleton that owns plugin state. The typical startup flow, called from `ChatNotifier.init()`:

```dart
final registry = PluginRegistry();
await registry.scanAll();          // Discover bundled + installed
await registry.enableAll();        // Enable installed plugins only
registry.registerTo(toolRegistry); // Expose TOOLs to the LLM
```

> **Bundled plugins are NOT loaded by default.** `enableAll()` skips entries with `PluginOrigin.bundled`. To use a bundled plugin, the user must open the Plugins page, click **Install** on the bundled card, and let `installFromAssets` copy it into `documents/plugins/`.

Internally:

1. **`scanAll()`** calls `PluginManager.scanBundled()` (reads `assets/plugins/plugins_index.json` as an allowlist) and `PluginManager.scanInstalled()` (lists `getApplicationDocumentsDirectory()/plugins/`).
2. **`enableAll()`** only calls `enable(id)` for entries whose `PluginOrigin == installed`. Bundled entries stay in `_allEntries` for display in the UI but never enter `_activeHosts` and their tools never reach the `ToolRegistry`.
3. **`enable(id)`** creates a `LuaPluginHost`, runs the per-plugin Lua startup sequence (see [Lua Runtime](#lua-runtime)), loads the entry-point script, and caches the host keyed by `pluginId`.
4. **`registerTo(toolRegistry)`** iterates each host's `toolDefinitions` and wires `callTool` as the dispatcher; `unregisterFrom` cleans up. Per-plugin toggles, uninstall, and ZIP install all go through the same `PluginRegistry`.

## Discovery & Installation

Tessera distinguishes two plugin origins (`PluginOrigin`):

- **Bundled** — listed by name in [`assets/plugins/plugins_index.json`](../../assets/plugins/plugins_index.json) (an explicit allowlist). The registry reads each folder's `plugin.json` from the asset bundle **only to list the plugin in the UI**; the plugin is not loaded until the user explicitly installs it.
- **Installed** — extracted from `.plugin` ZIPs, or copied from bundled via `installFromAssets`, into `getApplicationDocumentsDirectory()/plugins/<sanitized_id>/`. The sanitized id replaces `.` and `-` with `_`. Only installed plugins are enabled by `enableAll()`.

### Installing a bundled plugin

The Plugins page's "Bundled Sources" section lists every bundled plugin as a card with an Install button (no enable/disable switch). Clicking Install invokes `PluginRegistry.installFromAssets(assetPluginId)`:

1. `PluginManager.installFromAssets` uses `AssetManifest` to enumerate every resource declared under `assets/plugins/<id>/` (plugin.json, entry script, helper `.lua` files, subdirectories, icon, README, etc.) and writes them to `documents/plugins/<sanitized_id>/` preserving the relative path.
2. The registry flips the plugin's `PluginOrigin` from `bundled` to `installed`, updates `_pluginOrigins`, and records the relativeId in `_originallyBundled` so the bundled entry can be restored on uninstall.
3. The newly installed plugin is `enable`d automatically.

When uninstalling a plugin that was originally bundled, `uninstallPlugin` rebuilds the bundled entry from `assets/plugins/<id>/plugin.json` and re-inserts it into `_allEntries` so the user can see and re-install it from the Plugins page.

### `.plugin` distribution format

A `.plugin` file is a plain ZIP whose root (or a single nested folder) contains `plugin.json` plus the entry Lua and any optional resources (`icon.png`, `README.md`, `config.json`). The `lib/plugin/plugin_manager.dart` ZIP install path (`previewZip` → `installFromTemp`) locates `plugin.json` either at the ZIP root or in a first-level subdir.

Tessera has provide a official packager CLI [`plugins/pack_plugin.py`](../../plugins/pack_plugin.py).

Usage:

```bash
# Install lupa for Lua static check
pip install lupa

# Validate a plugin directory (manifest + Lua syntax check)
python plugins/pack_plugin.py validate plugins/my_plugin

# Build a .plugin ZIP (output defaults to ./<sanitized_id>-<version>.plugin)
python plugins/pack_plugin.py pack plugins/my_plugin -o dist/

# Skip the lupa-based Lua static check
python plugins/pack_plugin.py pack plugins/my_plugin --skip-lua-check
```

### Install flow (UI)

The **Plugins** page ([`lib/ui/pages/plugin_page.dart`](../../lib/ui/pages/plugin_page.dart)) accepts a `.plugin` ZIP via [`file_picker`](https://pub.dev/packages/file_picker), shows a confirmation dialog with name / version / author / description, then extracts and enables it. The page also lists bundled plugins with one-tap install.

## Lua Runtime

Plugins run on a sandboxed **Lua 5.3** VM provided by the
[`luax`](https://github.com/NaivG/luax) Dart package (declared in `pubspec.yaml` as a
`git:` dependency). The package is maintained by the project owner; the previous
`lua_dardo_plus` import has been replaced.

### Optional Lua addons

In addition to the standard Lua 5.3 libraries, the host exposes optional
modules under [`lib/plugin/addons/`](../../lib/plugin/addons/):

| Module | Purpose |
|---|---|
| `http` | `http.get / http.post` (status, headers, body) |
| `json` | `json.encode / json.decode` |
| `html2md` | `html2md.convert(html)` for stripping HTML into Markdown |
| `base64` | `base64.encode / base64.decode` |

These are wired up by `LuaPluginHost._setupBridge()`; plugin authors can call
them as plain Lua functions without any extra setup.

## Authoring a Plugin

### Option A — Bundled (ships with the app)

1. Create `assets/plugins/<dir>/plugin.json` and `<dir>/main.lua` (plus any helpers / resources).
2. Add the id to [`assets/plugins/plugins_index.json`](../../assets/plugins/plugins_index.json) (e.g. `["example_hello", "my_plugin"]`).
3. Add the files to the `flutter: assets:` block in [`pubspec.yaml`](../../pubspec.yaml) and run `flutter pub get`.
4. Rebuild; the new plugin will appear in the "Bundled Sources" section of the Plugins page.
5. **Bundled plugins are not loaded by default.** The user must click **Install** on the card to copy the plugin into `documents/plugins/`, after which it moves to the Installed list and becomes enabled.

### Option B — User-installable `.plugin` package

1. Make a folder with `plugin.json`, `main.lua`, and any optional `icon.png` / `README.md`.
2. Run `python plugins/pack_plugin.py validate <folder>` to check the manifest + Lua syntax, then `python plugins/pack_plugin.py pack <folder> -o <out_dir>/`.
3. Distribute the `.plugin` file. Users install via the "Install from file" card on the Plugins page. The ZIP layout must keep `plugin.json` at the ZIP root (or one level deep — the manager handles both).

### Writing `main.lua`

Call `tessera.register_skill({...})` and one or more `tessera.register_tool({...})` at top level. The handler receives a Lua table of arguments and must return a string. Beyond the bridge, plugins can use the full `os`, `string`, `math`, and `table` Lua standard libraries.

## Built-in Examples

### [`assets/plugins/example_hello/`](../../assets/plugins/example_hello/)

The canonical "Hello World" plugin — 56 lines, one SKILL, one multilingual `greeting` TOOL. Bundled with the app and indexed in `plugins_index.json`. Use it as the minimum working template:

```lua
tessera.register_skill({
  name = "Greeting Skill",
  description = "I have a greeting tool that can greet the user in different languages."
})

tessera.register_tool({
  name = "greeting",
  description = "Greet the user in a specified language",
  parameters = {
    name     = { type = "string", description = "User name to greet",  required = true  },
    language = { type = "string", description = "Language code (zh, en, ja, fr…)", required = false },
  },
  handler = function(args)
    local name = args["name"] or "World"
    local lang = args["language"] or "zh"
    -- ...lookup greeting[lang] or fall back to English...
    return "Hello, " .. name .. "!"
  end,
})
```

## See Also

- [`lib/plugin/plugin.dart`](../../lib/plugin/plugin.dart) — public barrel, the only import most callers need
- [`lib/ui/pages/plugin_page.dart`](../../lib/ui/pages/plugin_page.dart) — install / enable / uninstall UI
- [`plugins/pack_plugin.py`](../../plugins/pack_plugin.py) — official packager
- [`luax`](https://github.com/NaivG/luax) — Lua runtime package, maintained by the project owner
- [`lib/models/tool.dart`](../../lib/models/tool.dart) — `ToolDefinition` / `ToolCall` / `ToolResult` types
- [`lib/core/tool_registry.dart`](../../lib/core/tool_registry.dart) — global tool registry that the plugin host registers into
- [Discover System](discover-system.md) — how skill / tool tags and capabilities feed the `discover` tool and `ToolCallValidator`
