// =============================================================================
// Multi-file plugin loader 单元测试
//
// 验证 `LuaPluginHost.loadPluginFromDirectory` 走的是 `package.preload` +
// `package.path` 标准 Lua 5.3 加载机制,而不是把 helper 强行赋为全局:
//
// 1. helpers 通过 require("...") 取回,_G 里看不到 helper 名字
// 2. helper 顶层副作用只在第一次 require 时跑(lazy 加载)
// 3. 已安装插件(真实文件系统路径)扩展 package.path,跨子目录 require 工作
// 4. 捆版插件(assets/... 前缀)不扩展 package.path,避免在 web 上抛
//    "file system not supported"
// 5. helper 语法错误抛出的异常文案携带 pluginId
// 6. 多次 require 同一 helper,top-level 只跑一次(package.loaded 缓存)
//
// 所有检查都在 Lua 端做,Lua 把结果塞进 tool handler 的返回值,Dart 侧
// 解析字符串做断言。这样不需要把 _state 暴露成 public。
// =============================================================================

library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/models/message.dart';
import 'package:tessera/plugin/lua_plugin_host.dart';
import 'package:tessera/plugin/plugin_metadata.dart';

const String _kPluginId = 'com.test.multi_file';

PluginMetadata _meta() => const PluginMetadata(
      id: _kPluginId,
      name: 'Multi-file test plugin',
      version: '0.0.0',
      author: 'test',
      description: 'test',
      entryPoint: 'main.lua',
    );

/// 调 host 上名为 "probe" 的工具,返回 handler 的 string 返回值。
/// handler 负责把待检查的 Lua 状态打包成一个紧凑字符串。
Future<String> _probe(LuaPluginHost host, [Map<String, dynamic>? args]) async {
  final result = await host.callTool(ToolCall(
    id: 'probe-1',
    name: 'probe',
    arguments: args ?? const {},
  ));
  if (result.isError) {
    throw StateError('probe tool failed: ${result.content}');
  }
  return result.content;
}

/// 把 probe 返回的 `k1=v1;k2=v2;...` 拆成 Map,方便断言。
Map<String, String> _parseProbe(String s) {
  final out = <String, String>{};
  for (final part in s.split(';')) {
    if (part.isEmpty) continue;
    final i = part.indexOf('=');
    if (i < 0) continue;
    out[part.substring(0, i)] = part.substring(i + 1);
  }
  return out;
}

void main() {
  group('LuaPluginHost multi-file loader', () {
    test('helper 通过 require() 取回,_G 不被污染', () async {
      const calcLua = '''
local M = {}
function M.add(a, b) return a + b end
function M.mul(a, b) return a * b end
return M
''';

      const mainLua = '''
local calc = require("calc")

local function probe()
  local g_calc = rawget(_G, "calc")         -- must be nil
  local loaded = package.loaded["calc"]     -- must equal calc table
  local is_same = (loaded == calc)
  return table.concat({
    "g_calc_present=" .. tostring(g_calc ~= nil),
    "loaded_present=" .. tostring(loaded ~= nil),
    "loaded_same=" .. tostring(is_same),
    "add_1_2=" .. tostring(calc.add(1, 2)),
    "mul_3_4=" .. tostring(calc.mul(3, 4)),
  }, ";")
end

tessera.register_tool({
  name = "probe",
  description = "introspection",
  parameters = {},
  handler = function(_) return probe() end,
})
''';

      final host = LuaPluginHost.create(_kPluginId);
      host.metadata = _meta();
      await host.loadPluginFromDirectory(
        entryScript: mainLua,
        entryName: 'main.lua',
        helpers: const [(name: 'calc.lua', source: calcLua)],
        basePath: '/tmp/fake-installed-plugin',
      );

      final r = _parseProbe(await _probe(host));

      expect(r['g_calc_present'], 'false',
          reason: 'calc 必须在 _G 中不存在');
      expect(r['loaded_present'], 'true',
          reason: 'package.loaded["calc"] 必须有值');
      expect(r['loaded_same'], 'true',
          reason: 'package.loaded["calc"] 必须是 require() 返回的同一个表');
      expect(r['add_1_2'], '3');
      expect(r['mul_3_4'], '12');

      host.dispose();
    });

    test('helper 顶层副作用只在第一次 require 时跑(lazy + cache)', () async {
      const sideLua = '''
-- 顶层副作用:_G 计数器只在 chunk 跑时 +1
_G.__side_count = (_G.__side_count or 0) + 1
return { name = "side" }
''';

      const mainLua = '''
-- 故意 require 两次 side —— 顶层副作用必须只跑一次(package.loaded 缓存)
require("side")
require("side")

tessera.register_tool({
  name = "probe",
  description = "introspection",
  parameters = {},
  handler = function(_)
    local opt_count = _G.__opt_count or 0   -- optional_helper 永远没 require
    return "side_count=" .. tostring(_G.__side_count)
        .. ";opt_count=" .. tostring(opt_count)
  end,
})
''';

      final host = LuaPluginHost.create(_kPluginId);
      host.metadata = _meta();
      await host.loadPluginFromDirectory(
        entryScript: mainLua,
        entryName: 'main.lua',
        helpers: const [
          (name: 'side.lua', source: sideLua),
          (name: 'optional.lua', source: '_G.__opt_count = (_G.__opt_count or 0) + 1\nreturn {}\n'),
        ],
        basePath: '/tmp/fake-installed-plugin',
      );

      final s = await _probe(host);
      final r = _parseProbe(s);

      expect(r['side_count'], '1',
          reason: '两次 require(side) 必须只跑顶层副作用一次');
      expect(r['opt_count'], '0',
          reason: 'optional_helper 从未被 require,顶层副作用不应发生');

      host.dispose();
    });

    test('已安装插件(真实目录)扩展 package.path,跨子目录 require 工作',
        () async {
      final tempDir =
          await Directory.systemTemp.createTemp('tessera_pkg_path_test_');
      try {
        // 写 lib/calc.lua 到真实文件系统
        final libDir = Directory('${tempDir.path}/lib')..createSync();
        File('${libDir.path}/calc.lua').writeAsStringSync('''
local M = {}
function M.add(a, b) return a + b end
return M
''');

        // 入口用 require("lib.calc") —— 跨子目录,只能走 package.path
        const mainLua = '''
local calc = require("lib.calc")

tessera.register_tool({
  name = "probe",
  description = "introspection",
  parameters = {},
  handler = function(_)
    return "loaded=" .. tostring(package.loaded["lib.calc"] == calc)
        .. ";add_2_3=" .. tostring(calc.add(2, 3))
  end,
})
''';

        final host = LuaPluginHost.create(_kPluginId);
        host.metadata = _meta();
        await host.loadPluginFromDirectory(
          entryScript: mainLua,
          entryName: 'main.lua',
          helpers: const [], // lib/calc.lua 通过 file path require
          basePath: tempDir.path,
        );

        final r = _parseProbe(await _probe(host));
        expect(r['loaded'], 'true',
            reason: 'package.loaded["lib.calc"] 必须等于 require 返回的表');
        expect(r['add_2_3'], '5');

        host.dispose();
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('捆版插件(assets/... 前缀)不扩展 package.path', () async {
      const mainLua = '''
tessera.register_tool({
  name = "probe",
  description = "introspection",
  parameters = {},
  handler = function(_)
    return "path=" .. tostring(package.path)
  end,
})
''';

      final host = LuaPluginHost.create(_kPluginId);
      host.metadata = _meta();
      await host.loadPluginFromDirectory(
        entryScript: mainLua,
        entryName: 'main.lua',
        helpers: const [],
        basePath: 'assets/plugins/example_hello/',
      );

      final r = _parseProbe(await _probe(host));
      final path = r['path'] ?? '';
      expect(path.contains('assets/plugins/example_hello/'), isFalse,
          reason: 'assets/ 前缀不能进入 package.path,'
              '否则 web/asset-only 平台 _luaSearcher 会抛 '
              '"file system not supported"');

      host.dispose();
    });

    test('helper 语法错误抛出的异常文案携带 pluginId', () async {
      const brokenLua = 'local x = ( --- 不闭合';

      const mainLua = '''
tessera.register_tool({
  name = "probe",
  description = "introspection",
  parameters = {},
  handler = function(_) return "ok" end,
})
''';

      final host = LuaPluginHost.create(_kPluginId);
      host.metadata = _meta();

      Object? caught;
      try {
        await host.loadPluginFromDirectory(
          entryScript: mainLua,
          entryName: 'main.lua',
          helpers: const [(name: 'broken.lua', source: brokenLua)],
          basePath: '/tmp/fake',
        );
      } catch (e) {
        caught = e;
      }

      expect(caught, isNotNull, reason: 'helper 语法错误必须抛异常');
      expect(caught.toString(), contains(_kPluginId),
          reason: '异常文案必须携带 pluginId 便于排错');

      host.dispose();
    });
  });
}