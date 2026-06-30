import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_localizations.dart';
import 'providers/providers.dart';
import 'ui/pages/error_page.dart';
import 'ui/pages/library_page.dart';
import 'ui/pages/main_page.dart';
import 'ui/pages/mcp_page.dart';
import 'ui/pages/memory_page.dart';
import 'ui/pages/settings_page.dart';
import 'ui/pages/user_profile_page.dart';
import 'ui/pages/plugin_page.dart';
import 'ui/pages/stats_page.dart';
import 'ui/pages/web_settings_page.dart';
import 'ui/pages/workspace_page.dart';
import 'ui/widgets/workspace_approval_listener.dart';

// -----------------------------------------------------------------------------
// 全局错误暂存 —— 由 main.dart 中的错误处理器写入，路由生成时消费
// -----------------------------------------------------------------------------

/// 最近一次未处理异常的暂存信息
class _ErrorPayload {
  const _ErrorPayload({required this.error, required this.stackTrace});
  final Object error;
  final StackTrace stackTrace;
}

/// 最近一次未处理异常（线程不安全，仅限主 isolate 使用）
_ErrorPayload? _pendingError;

// -----------------------------------------------------------------------------
// 顶层公开 API —— main.dart 通过此入口访问私有 State 的静态成员
// -----------------------------------------------------------------------------

/// 全局 Navigator Key 的公开 getter，main.dart 中的错误处理器依赖它完成导航。
GlobalKey<NavigatorState> get globalNavigatorKey =>
    _TesseraAppState.globalNavigatorKey;

/// 暂存一个未处理异常，供下次 /error 路由消费。
void stashErrorForRouting(Object error, StackTrace stackTrace) =>
    _TesseraAppState.stashError(error, stackTrace);

/// 应用根组件 — 初始化状态并提供路由配置
class TesseraApp extends ConsumerStatefulWidget {
  const TesseraApp({super.key});

  @override
  ConsumerState<TesseraApp> createState() => _TesseraAppState();
}

class _TesseraAppState extends ConsumerState<TesseraApp> {
  // ---------------------------------------------------------------------------
  // Navigator Key —— 暴露给 main.dart 的错误处理器用于全局导航
  // ---------------------------------------------------------------------------

  /// 全局 Navigator Key，main.dart 中的错误处理器依赖此 Key 导航到错误页。
  static final GlobalKey<NavigatorState> globalNavigatorKey =
      GlobalKey<NavigatorState>();

  // ---------------------------------------------------------------------------
  // 错误暂存 API
  // ---------------------------------------------------------------------------

  /// 暂存一个未处理异常，准备被下一次路由生成消费。
  static void stashError(Object error, StackTrace stackTrace) {
    _pendingError = _ErrorPayload(error: error, stackTrace: stackTrace);
  }

  /// 消费暂存的错误信息并返回；消费后清空。
  static _ErrorPayload? consumePendingError() {
    final payload = _pendingError;
    _pendingError = null;
    return payload;
  }

  @override
  void initState() {
    super.initState();
    // 异步加载设置
    ref.read(settingsProvider.notifier).load();
    // Web 工具配置 (web_fetch / web_search 的开关 / 白名单 / 引擎等)
    ref.read(webConfigProvider.notifier).load();
    // MCP 服务器配置 (std.io + http) — 在 chat_provider.init() 中实际连接
    ref.read(mcpConfigProvider.notifier).load();
    // 工作空间的初始状态在 WorkspaceNotifier.build() 中同步从 service 读取，
    // 无需在这里显式 load()。
  }

  /// 解析主题模式
  ThemeMode _parseThemeMode(String mode) {
    return switch (mode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  /// 解析语言环境，返回 null 使用系统默认
  Locale? _resolveLocale(String localeStr) {
    if (localeStr == 'system') return null;
    return Locale(localeStr);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    if (!settings.loaded) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('zh'), Locale('en')],
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp(
      title: 'Tessera',
      debugShowCheckedModeBanner: false,
      locale: _resolveLocale(settings.locale),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('zh'), Locale('en')],
      navigatorKey: globalNavigatorKey,
      themeMode: _parseThemeMode(settings.themeMode),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Noto Sans SC',
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: ZoomPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'Noto Sans SC',
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: ZoomPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      home: const WorkspaceApprovalListener(child: MainPage()),
      onGenerateRoute: (settings) {
        if (settings.name == ErrorPage.routeName) {
          final payload = consumePendingError();
          return MaterialPageRoute<void>(
            builder: (_) => ErrorPage(
              error: payload?.error ?? '未知错误',
              stackTrace: payload?.stackTrace ?? StackTrace.empty,
            ),
          );
        }
        return null; // 回退到 routes 静态表
      },
      routes: {
        '/settings': (_) => const SettingsPage(),
        '/profile': (_) => const UserProfilePage(),
        '/library': (_) => const LibraryPage(),
        '/memory': (_) => const MemoryPage(),
        '/plugins': (_) => const PluginPage(),
        '/mcp': (_) => const McpPage(),
        '/stats': (_) => const StatsPage(),
        '/workspace': (_) => const WorkspacePage(),
        '/web-settings': (_) => const WebSettingsPage(),
      },
    );
  }
}
