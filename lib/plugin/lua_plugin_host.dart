import 'package:flutter/foundation.dart';
import 'package:luax/lua.dart';

import '../models/message.dart';
import '../models/tool.dart';
import 'addons/addon.dart';
import 'addons/lua_value_codec.dart';
import 'plugin_metadata.dart';

// =============================================================================
// PluginSkill — 插件注入的技能描述（插入到 System Prompt 中）
// =============================================================================

/// 一个插件注册的技能模板，最终会拼入 LLM 的 System Prompt。
///
/// Skill 不再持有 tool 引用，取而代之的是通用模板 + tags/capabilities 声明。
class PluginSkill {
  final String pluginId;
  final String name;
  final String description;

  /// 自由分类（如 "research", "web"）
  final Set<String> tags;

  /// 面向的能力（如 "web.search", "research.deep"）
  final Set<String> capabilities;

  const PluginSkill({
    required this.pluginId,
    required this.name,
    required this.description,
    this.tags = const {},
    this.capabilities = const {},
  });
}

// =============================================================================
// 内部工具条目
// =============================================================================

/// 插件注册的单个工具元信息 + Lua 函数引用
class _PluginToolEntry {
  final String name;
  final String description;
  final Map<String, dynamic> parameters;
  final int luaRef;
  final Set<String> tags;
  final Set<String> capabilities;

  const _PluginToolEntry({
    required this.name,
    required this.description,
    required this.parameters,
    required this.luaRef,
    this.tags = const {},
    this.capabilities = const {},
  });
}

// =============================================================================
// LuaPluginHost — 每个插件一个独立的 Lua 沙箱
// =============================================================================

/// Lua 插件宿主。
///
/// 职责：
/// 1. 为单个插件创建隔离的 LuaState
/// 2. 注入 `tessera` 全局表提供 `register_tool` / `register_skill` / `log` 桥接
/// 3. 加载并执行插件 Lua 入口文件
/// 4. 暴露 `callTool()` 供 PluginRegistry 在 LLM 调用插件工具时分发
/// 5. 暴露 `toolDefinitions` 和 `skills` 供注册到 ToolRegistry 和 System Prompt
class LuaPluginHost {
  final String pluginId;

  PluginMetadata? metadata;

  /// 插件所在目录的绝对路径(installed)或 asset 根路径前缀(bundled)。
  /// 由 [loadPluginFromDirectory] 写入，注入到 Lua 全局 `tessera_dir`。
  /// 单文件 `loadString` 模式下保持 `null`，全局为 `""`。
  String? pluginBasePath;

  late final LuaState _state;
  bool _initialized = false;

  /// 已注册的工具条目：toolName → _PluginToolEntry
  final Map<String, _PluginToolEntry> _tools = {};

  /// 已注册的技能列表
  final List<PluginSkill> _skills = [];

  // ---------------------------------------------------------------------------
  // 构造
  // ---------------------------------------------------------------------------

  LuaPluginHost._({required this.pluginId});

  /// 创建并初始化一个插件宿主。
  ///
  /// [pluginId] 用作沙箱标识，不影响 LuaState 隔离性。
  static LuaPluginHost create(String pluginId) {
    final host = LuaPluginHost._(pluginId: pluginId);
    host._initLuaState();
    return host;
  }

  void _initLuaState() {
    _state = LuaState.newState();
    _state.openLibs();
    // 一次性挂载 addons/ 下所有标准能力 (http / json / base64)
    installAddons(_state);
    _setupBridge();
    _initialized = true;
  }

  // ---------------------------------------------------------------------------
  // Lua ↔ Dart 桥接
  // ---------------------------------------------------------------------------

  void _setupBridge() {
    // tessera = {}
    _state.newTable();

    // tessera.register_tool(def: table)
    _state.pushDartFunction(_bridgeRegisterTool);
    _state.setField(-2, 'register_tool');

    // tessera.register_skill(def: table)
    _state.pushDartFunction(_bridgeRegisterSkill);
    _state.setField(-2, 'register_skill');

    // tessera.log(...)
    _state.pushDartFunction(_bridgeLog);
    _state.setField(-2, 'log');

    _state.setGlobal('tessera');

    // 全局字符串: 插件所在目录的绝对路径 / asset 根路径前缀。
    // 由 [loadPluginFromDirectory] 在加载脚本前更新;
    // 单文件 [loadString] 模式下保持空串。
    _state.pushString(pluginBasePath ?? '');
    _state.setGlobal('tessera_dir');
  }

  // ---------------------------------------------------------------------------
  // 加载 Lua 入口
  // ---------------------------------------------------------------------------

  /// 加载并执行一段 Lua 脚本（通常是插件入口文件内容）。
  Future<void> loadString(String script) async {
    if (!_initialized) return;

    final status = _state.loadString(script);
    if (status != ThreadStatus.luaOk) {
      final err = _state.toStr(-1) ?? 'load error';
      _state.pop(1);
      throw Exception('[$pluginId] Lua syntax error: $err');
    }

    // 用 pCallAsync 让 main.lua 顶层也可以调用异步 addon (如 http.get)
    final callStatus = await _state.pCallAsync(0, 0, 0);
    if (callStatus != ThreadStatus.luaOk) {
      final err = _state.toStr(-1) ?? 'runtime error';
      _state.pop(1);
      throw Exception('[$pluginId] Lua runtime error: $err');
    }
  }

  /// 把一段 Lua 脚本编译进 `package.preload[modName]`,但不立即执行。
  ///
  /// 这是标准 Lua 5.3 的 `require` 工作流:
  /// 1. `package.preload[modName]` 持有一个 loader 函数(我们这里的 chunk)
  /// 2. 主入口脚本里 `require("modName")` 第一次调用时,luax 的 `_pkgRequire`
  ///    拿到这个 loader,执行它,把返回值缓存到 `package.loaded[modName]`
  /// 3. 后续 `require("modName")` 命中缓存
  ///
  /// 这样 helper 模块的符号 **不会** 出现在 `_G` 里——`calc.lua` 不再被
  /// 强行写成一个全局 `calc`,主入口必须显式 `local calc = require("calc")`,
  /// 自然隔离作用域,符合 Lua 模块惯例。
  ///
  /// 副作用:helper 里 `return M` 之前的代码(包括顶层 print / 状态初始化)
  /// **只在第一次 require 时跑一次**——这就是 Lua 标准 `require` 的 lazy
  /// 语义,意味着未引用的 helper 不会产生副作用。
  void _preloadIntoPackage(String modName, String source) {
    // 编译 — 编译后的 chunk 留在栈顶
    // 注:luax 的 `loadString` 在语法错误时直接抛 Dart Exception(不会
    // 返回非 luaOk 状态),所以这里要 try/catch 包一下并把 pluginId 拼进
    // 错误文案,排错时能立刻定位到是哪个插件的哪个 helper 出了问题。
    try {
      final status = _state.loadString(source);
      if (status != ThreadStatus.luaOk) {
        final err = _state.toStr(-1) ?? 'load error';
        _state.pop(1);
        throw Exception(
          '[$pluginId] module "$modName" syntax error: $err');
      }
    } catch (e) {
      // 已经是带 pluginId 的 Exception 直接抛;否则包一层
      if (e is Exception && e.toString().contains('[$pluginId]')) rethrow;
      throw Exception(
        '[$pluginId] module "$modName" syntax error: $e',
      );
    }
    // 栈: [chunk]
    // 写入 package.preload[modName] = chunk
    _state.getGlobal('package');
    _state.getField(-1, 'preload');
    _state.pushValue(-3); // 把 chunk 复制到栈顶
    _state.setField(-2, modName);
    _state.pop(2); // pop preload, package
  }

  /// 把 `basePath` 追加到 `package.path`,让 `require("lib.calc")` 之类的
  /// 点分路径能在子目录里找 `.lua` 文件。
  ///
  /// 仅当 `basePath` 是真实文件系统路径时才生效:asset 前缀 `assets/...`
  /// 跳过,因为 web / asset-only 平台上 `PlatformServices.supportsFileSystem`
  /// 为 `false`,luax 的 `_luaSearcher` 会抛 "file system not supported"——
  /// 对捆版插件来说这个错误会非常迷惑,直接走 "module not found" 更清楚。
  /// 捆版插件的 helper 必须通过上面的 [_preloadIntoPackage] 暴露。
  void _extendPackagePath(String basePath) {
    if (basePath.startsWith('assets/')) return;

    _state.getGlobal('package');
    _state.getField(-1, 'path');
    final current = _state.toStr(-1) ?? '';
    _state.pop(1);
    // `?` 是 luax 的 path_mark,`.` 在搜索时默认替换为 dirSep,所以
    // `require("lib.calc")` 在 Windows 上找 basePath\lib\calc.lua,
    // 在 Unix 上找 basePath/lib/calc.lua,跨平台一致。
    final addition = '$basePath/?.lua;$basePath/?/init.lua';
    final next = current.isEmpty ? addition : '$current;$addition';
    _state.pushString(next);
    _state.setField(-2, 'path');
    _state.pop(1); // pop package
  }

  /// 从插件目录加载入口脚本，并把同目录的 helper `.lua` 文件按文件名升序
  /// 注册到 `package.preload`,主入口用标准的 `require("modName")` 取回。
  ///
  /// 多文件插件的标准写法:
  /// ```lua
  /// -- calc.lua
  /// local M = {}
  /// function M.add(a, b) return a + b end
  /// return M
  ///
  /// -- main.lua
  /// local calc = require("calc")             -- 同目录,preload 命中
  /// local types = require("lib.types")       -- 子目录,package.path 命中
  /// ```
  ///
  /// [entryScript] — `main.lua` 全文（已由调用方读取）
  /// [entryName]   — 入口脚本文件名，例如 `"main.lua"`
  /// [helpers]     — 同目录下其他 `.lua` 文件内容，按文件名升序：
  ///   `[{ name: "calc.lua", source: "..." }, ...]`
  /// [basePath]    — 插件所在目录的可读路径，会写入 [pluginBasePath] 并暴露
  ///   为 Lua 全局 `tessera_dir`(用于插件自行拼绝对路径)。
  Future<void> loadPluginFromDirectory({
    required String entryScript,
    required String entryName,
    required List<({String name, String source})> helpers,
    required String basePath,
  }) async {
    if (!_initialized) return;

    pluginBasePath = basePath;
    // 同步把 tessera_dir 改成最新值(覆盖 _setupBridge 里的初值 "")
    _state.pushString(basePath);
    _state.setGlobal('tessera_dir');

    // 已安装插件(真实目录):扩展 package.path,让 require 能跨子目录找文件
    _extendPackagePath(basePath);

    // helpers:全部以 preload 方式注册,不立即执行
    for (final h in helpers) {
      final modName = h.name.endsWith('.lua')
          ? h.name.substring(0, h.name.length - 4)
          : h.name;
      _preloadIntoPackage(modName, h.source);
    }

    // 入口脚本
    await loadString(entryScript);
  }

  // ---------------------------------------------------------------------------
  // 工具相关
  // ---------------------------------------------------------------------------

  /// 插件注册的所有工具定义（用于注入 ToolRegistry）
  List<ToolDefinition> get toolDefinitions =>
      _tools.values.map(_toToolDefinition).toList();

  ToolDefinition _toToolDefinition(_PluginToolEntry entry) {
    return ToolDefinition(
      name: entry.name,
      description: entry.description,
      parameters: entry.parameters,
      tags: entry.tags,
      capabilities: entry.capabilities,
    );
  }

  /// LLM 调用插件工具时的分发入口。
  ///
  /// 从 Lua registry 中取出对应的 function，传入参数 table，返回字符串结果。
  Future<ToolResult> callTool(ToolCall call) async {
    final entry = _tools[call.name];
    if (entry == null) {
      return ToolResult(
        toolCallId: call.id,
        content: 'Plugin tool "${call.name}" is not registered.',
        isError: true,
      );
    }

    try {
      // 1. 从 registry 取出 Lua function
      _state.rawGetI(luaRegistryIndex, entry.luaRef);

      // 2. 将 Dart Map 转为 Lua table 压栈
      LuaValueCodec.pushDart(_state, call.arguments);

      // 3. 用 pCallAsync 调用 (1 参, 1 返回值),让 handler 内可调用异步 addon (如 http.get)
      final callStatus = await _state.pCallAsync(1, 1, 0);
      if (callStatus != ThreadStatus.luaOk) {
        final err = _state.toStr(-1) ?? 'runtime error';
        _state.pop(1);
        return ToolResult(
          toolCallId: call.id,
          content: 'Plugin tool "${call.name}" runtime error: $err',
          isError: true,
        );
      }

      // 4. 读取返回值
      final result = _state.toStr(-1) ?? '';
      _state.pop(1);
      return ToolResult(toolCallId: call.id, content: result);
    } catch (e) {
      debugPrint('[Plugin:$pluginId] tool "${call.name}" error: $e');
      return ToolResult(
        toolCallId: call.id,
        content: 'Plugin tool "${call.name}" execution error: $e',
        isError: true,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 技能相关
  // ---------------------------------------------------------------------------

  /// 插件注册的所有技能（用于注入 System Prompt）
  List<PluginSkill> get skills => List.unmodifiable(_skills);

  /// 将技能渲染为一段系统提示文本
  String renderSkillsBlock() {
    if (_skills.isEmpty) return '';
    final buf = StringBuffer();
    buf.writeln('### Plugin Skills from "${metadata?.name ?? pluginId}"');
    for (final skill in _skills) {
      final tags = skill.tags.isNotEmpty ? '[${skill.tags.join(", ")}] ' : '';
      final caps = skill.capabilities.isNotEmpty
          ? ' (${skill.capabilities.join(", ")})'
          : '';
      buf.writeln('- $tags**${skill.name}**$caps: $skill.description');
    }
    return buf.toString();
  }

  // ---------------------------------------------------------------------------
  // 桥接函数（DartFunction 签名的回调）
  // ---------------------------------------------------------------------------

  /// `tessera.register_tool(def)` — 注册一个 LLM 可调用工具。
  int _bridgeRegisterTool(LuaState ls) {
    ls.checkType(1, LuaType.luaTable);

    // 读取 name
    ls.getField(1, 'name');
    final name = ls.toStr(-1);
    ls.pop(1);

    if (name == null || name.isEmpty) {
      return ls.error2('register_tool: "name" is required');
    }

    // 读取 description
    ls.getField(1, 'description');
    final description = ls.toStr(-1) ?? '';
    ls.pop(1);

    // 读取 parameters table（可选）
    ls.getField(1, 'parameters');
    Map<String, dynamic> parameters;
    if (ls.isTable(-1)) {
      parameters = LuaValueCodec.readLua(ls, -1) as Map<String, dynamic>;
    } else {
      parameters = {};
    }
    ls.pop(1);

    // 早期校验参数 schema:type 字段必须是 JSON Schema 合规值
    // (Lua 习惯写 "table",在 [ToolDefinition.normalizeJsonSchemaType] 中
    // 会被静默归一化,这里只兜底真正非法的 type,带插件上下文抛错)
    final validationError = _validateParametersSchema(parameters);
    if (validationError != null) {
      return ls.error2(
        'register_tool: [$pluginId] tool "$name" — $validationError',
      );
    }

    // 读取 tags（可选）
    final tags = _readStringList(ls, 1, 'tags');

    // 读取 capabilities（可选）
    final capabilities = _readStringList(ls, 1, 'capabilities');

    // 读取 handler function
    ls.getField(1, 'handler');
    if (!ls.isFunction(-1)) {
      ls.pop(1);
      return ls.error2('register_tool: "handler" must be a function');
    }

    // 在 registry 中存储 handler 函数引用
    final ref = ls.ref(luaRegistryIndex);

    _tools[name] = _PluginToolEntry(
      name: name,
      description: description,
      parameters: parameters,
      luaRef: ref,
      tags: tags,
      capabilities: capabilities,
    );

    debugPrint('[Plugin:$pluginId] registered tool "$name"');
    return 0;
  }

  /// `tessera.register_skill(def)` — 注册一个技能描述。
  int _bridgeRegisterSkill(LuaState ls) {
    ls.checkType(1, LuaType.luaTable);

    ls.getField(1, 'name');
    final name = ls.toStr(-1);
    ls.pop(1);

    ls.getField(1, 'description');
    final description = ls.toStr(-1);
    ls.pop(1);

    if (name == null || name.isEmpty) return 0;

    final tags = _readStringList(ls, 1, 'tags');
    final capabilities = _readStringList(ls, 1, 'capabilities');

    _skills.add(PluginSkill(
      pluginId: pluginId,
      name: name,
      description: description ?? '',
      tags: tags,
      capabilities: capabilities,
    ));

    debugPrint('[Plugin:$pluginId] registered skill "$name"');
    return 0;
  }

  /// `tessera.log(...)` — 插件日志输出。
  int _bridgeLog(LuaState ls) {
    final n = ls.getTop();
    final parts = <String>[];
    for (int i = 1; i <= n; i++) {
      final s = ls.toStr(i);
      if (s != null) {
        parts.add(s);
      } else {
        parts.add(ls.typeName(ls.type(i)));
      }
    }
    debugPrint('[Plugin:$pluginId] ${parts.join('\t')}');
    return 0;
  }

  /// 从栈上的 Lua table 中读取一个字符串数组字段。
  ///
  /// [stackIndex] — 表在栈中的位置
  /// [fieldName]  — 要读取的字段名
  ///
  /// 如果字段不存在或不是 Lua 数组，返回空 `Set`。
  Set<String> _readStringList(LuaState ls, int stackIndex, String fieldName) {
    ls.getField(stackIndex, fieldName);
    final result = <String>{};
    if (ls.isTable(-1)) {
      // 用 next 遍历数组元素 (1-indexed)
      ls.pushNil();
      while (ls.next(-2)) {
        // key 在 -2, value 在 -1
        final v = ls.toStr(-1);
        if (v != null) result.add(v);
        ls.pop(1); // pop value, keep key for next iteration
      }
    }
    ls.pop(1); // pop the field value (table or nil)
    return result;
  }

  /// 校验 plugin 注册的 parameters schema。
  /// 委托给 [ToolDefinition.normalizeProperty] 做归一化,捕获非标准 type 抛
  /// 的 [ArgumentError] 并把"哪个参数、什么 type"翻译成可读字符串。
  /// 返回 `null` 表示通过;返回非空字符串作为错误消息。
  String? _validateParametersSchema(Map<String, dynamic> parameters) {
    for (final entry in parameters.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final prop = Map<String, dynamic>.from(value);
      final t = prop['type'];
      try {
        if (t is String) {
          ToolDefinition.normalizeJsonSchemaType(t);
        } else if (t is List) {
          for (final e in t) {
            if (e is String) ToolDefinition.normalizeJsonSchemaType(e);
          }
        }
      } on ArgumentError catch (e) {
        return 'parameter "${entry.key}" has invalid type: ${e.message ?? e}';
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 资源释放
  // ---------------------------------------------------------------------------

  /// 释放 Lua 状态和所有引用。
  void dispose() {
    debugPrint('[Plugin:$pluginId] disposing...');
    _tools.clear();
    _skills.clear();
    _initialized = false;
    // 注意：LuaDardoPlus 的 LuaState 没有显式的 close 方法，
    // 将 state 置 null 等待 GC 回收
  }
}
