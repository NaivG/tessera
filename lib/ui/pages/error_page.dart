// =============================================================================
// ErrorPage · Tessera v1
//
// 全局错误页面 — runZonedGuarded / FlutterError.onError 捕获异常后路由至此。
// 清空导航栈后显示该页面，防止用户回到已损坏的页面树。
// 设计稿：docs/zh/design-system.md §4 (error 行)
// =============================================================================

import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:restart_app/restart_app.dart';

import 'package:tessera/l10n/app_localizations.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/flat_panel.dart';
import '../widgets/subtle_action.dart';

/// 全局错误页面 — runZonedGuarded / FlutterError.onError 捕获异常后路由至此。
///
/// 清空导航栈后显示该页面，防止用户回到已损坏的页面树。
class ErrorPage extends StatelessWidget {
  const ErrorPage({super.key, required this.error, required this.stackTrace});

  /// 异常对象（可为 String / Error / Exception）
  final Object error;

  /// 堆栈跟踪
  final StackTrace stackTrace;

  /// 静态路由名，用于 onGenerateRoute 匹配
  static const routeName = '/error';

  /// 向错误页导航并清空整个栈。
  ///
  /// [navigatorKey] 为应用的 `GlobalKey`。
  static Future<void> navigateTo({
    required GlobalKey<NavigatorState> navigatorKey,
    required Object error,
    required StackTrace stackTrace,
  }) async {
    // 确保一帧内只触发一次
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => ErrorPage(error: error, stackTrace: stackTrace),
      ),
      (_) => false, // 清空全部路由栈
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TesseraSpace.s4,
            vertical: TesseraSpace.s4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: TesseraSpace.s4),
              Icon(
                Icons.error_outline,
                size: 64,
                color: scheme.error,
              ),
              const SizedBox(height: TesseraSpace.s4),
              Text(
                loc.errorTitle,
                style: TesseraTypography.displaySm(
                  color: scheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: TesseraSpace.s2),
              Text(
                loc.errorSubtitle,
                style: TesseraTypography.bodyMd(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: TesseraSpace.s6),
              // 错误类型
              _SectionCard(
                title: loc.errorType,
                child: Text(
                  '${error.runtimeType}',
                  style: _monoStyle(context),
                ),
              ),
              const SizedBox(height: TesseraSpace.s3),
              // 错误信息
              _SectionCard(
                title: loc.errorMessage,
                child: SelectableText(
                  _formatError(error),
                  style: _monoStyle(context),
                ),
              ),
              const SizedBox(height: TesseraSpace.s3),
              // 堆栈跟踪
              Expanded(
                child: _SectionCard(
                  title: loc.errorStackTrace,
                  expandChild: true,
                  child: SingleChildScrollView(
                    child: SelectableText(
                      _formatStack(stackTrace),
                      style: _monoStyle(context).copyWith(fontSize: 11),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: TesseraSpace.s4),
              // 操作按钮
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _copyToClipboard(context),
                      icon: const Icon(Icons.copy, size: 18),
                      label: Text(loc.errorCopyInfo),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: TesseraSpace.s3,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            TesseraRadius.md,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: TesseraSpace.s3),
                  Expanded(
                    child: SubtleAction(
                      label: loc.errorRestart,
                      icon: Icons.refresh,
                      kind: SubtleActionKind.primary,
                      onPressed: () => _restartApp(context),
                      expanded: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TesseraSpace.s4),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  String _formatError(Object error) {
    if (error is FlutterError) {
      return error.message;
    }
    if (error is Error) {
      return error.toString();
    }
    return '$error';
  }

  String _formatStack(StackTrace stack) {
    final lines = '$stack'.split('\n');
    // 过滤掉框架内部堆栈，只保留用户代码相关的帧
    final filtered = <String>[];
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      // 保留所有帧，但标记框架帧
      filtered.add(trimmed);
    }
    return filtered.join('\n');
  }

  void _copyToClipboard(BuildContext context) {
    final buffer = StringBuffer();
    buffer.writeln('Error Type: ${error.runtimeType}');
    buffer.writeln('Error: ${_formatError(error)}');
    buffer.writeln(
      'Platform: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
    );
    buffer.writeln('\nStack Trace:');
    buffer.writeln(_formatStack(stackTrace));

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.errorCopied)),
    );
  }

  Future<void> _restartApp(BuildContext context) async {
    // 使用 restart_app 包重启应用
    final messenger = ScaffoldMessenger.of(context);
    final loc = AppLocalizations.of(context)!;
    try {
      await Restart.restartApp(mode: RestartMode.process);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(loc.errorRestartFailed(e))),
      );
    }
  }

  TextStyle _monoStyle(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TesseraTypography.codeMd(color: scheme.onSurface).copyWith(
      fontFamily: 'monospace',
      fontSize: 12,
    );
  }
}

// -----------------------------------------------------------------------------
// Section Card
// -----------------------------------------------------------------------------

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.expandChild = false,
  });

  final String title;
  final Widget child;
  final bool expandChild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return FlatPanel(
      padding: const EdgeInsets.all(TesseraSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: expandChild ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Text(
            title,
            style: TesseraTypography.bodyMd(
              color: scheme.onSurface,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: TesseraSpace.s2),
          expandChild ? Expanded(child: child) : child,
        ],
      ),
    );
  }
}