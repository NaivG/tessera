// =============================================================================
// WebNetworkPolicy — 第一方 web 工具的域名 / SSRF 访问控制
//
// 规则:
//   1. 域名白名单(可选)
//      - useAllowlist=false → 允许所有域名
//      - useAllowlist=true  → 必须匹配 allowedDomains 中任一模式
//        支持通配符: "*.example.com"(子域), "example.com"(exact),
//        "*"(全通配)。
//   2. SSRF 防护(始终启用,无法关闭)
//      - 解析 host 到 IP,若任一解析结果属于私有/回环/链路本地段,
//        一律拒绝。
//      - 拒绝: 127.0.0.0/8, 10.0.0.0/8, 172.16.0.0/12,
//              192.168.0.0/16, 169.254.0.0/16, 0.0.0.0,
//              IPv6 ::1, fc00::/7, fe80::/10。
//      - 解析失败 → 拒绝(防 DNS rebinding 与抓取错误)。
//
// 调用入口: [WebNetworkPolicy.assertAllowed] — 不通过抛 [WebRequestDeniedException]。
// =============================================================================

import 'dart:io';

import '../models/web_config.dart';

/// 域名白名单 / SSRF 联合校验
class WebNetworkPolicy {
  /// 简单 host 模式匹配(只处理 *.example.com / example.com / *)
  ///
  /// 接受 null/空 [patterns] 表示「未启用白名单」,调用方自行决定。
  static bool isHostAllowed(String host, List<String> patterns) {
    final h = host.toLowerCase().trim();
    if (h.isEmpty) return false;

    for (final raw in patterns) {
      final p = raw.trim().toLowerCase();
      if (p.isEmpty) continue;
      if (p == '*') return true;
      if (p.startsWith('*.')) {
        final suffix = p.substring(1); // ".example.com"
        if (h.endsWith(suffix)) {
          // h == "example.com" → 不算子域
          if (h.length > suffix.length) return true;
        }
      } else if (p == h) {
        return true;
      }
    }
    return false;
  }

  /// 根据 [WebConfig] 判断 host 是否被白名单放行
  static bool isAllowedByConfig(String host, WebConfig config) {
    if (!config.useAllowlist) return true;
    return isHostAllowed(host, config.allowedDomains);
  }

  /// 检查 host 是否解析到私有 / 保留 IP
  static Future<HostCheckResult> checkHost(String host) async {
    // IPv6 字面量包裹在方括号里,先剥掉
    var bare = host.trim();
    if (bare.startsWith('[') && bare.endsWith(']')) {
      bare = bare.substring(1, bare.length - 1);
    }

    // 1) 若直接是 IP 字面量,优先判断(避免不必要的 DNS)
    final direct = InternetAddress.tryParse(bare);
    if (direct != null) {
      if (_isPrivateAddress(direct)) {
        return HostCheckResult.deny(
          bare,
          '${direct.address} is private/reserved address(SSRF PROTECTION)',
        );
      }
      return HostCheckResult.allow(bare);
    }

    // 2) 域名 — 解析一次
    try {
      final addrs = await InternetAddress.lookup(bare)
          .timeout(const Duration(seconds: 5));
      if (addrs.isEmpty) {
        return HostCheckResult.deny(bare, 'DNS resolution failed');
      }
      for (final addr in addrs) {
        if (_isPrivateAddress(addr)) {
          return HostCheckResult.deny(
            bare,
            '${addr.address} is private/reserved address(SSRF PROTECTION)',
          );
        }
      }
      return HostCheckResult.allow(bare);
    } on SocketException catch (e) {
      return HostCheckResult.deny(bare, 'DNS resolution failed: ${e.message}');
    } catch (e) {
      return HostCheckResult.deny(bare, 'Resolution error: $e');
    }
  }

  /// 综合校验:白名单 + SSRF。任一不过,抛 [WebRequestDeniedException]。
  static Future<void> assertAllowed(String host, WebConfig config) async {
    if (!isAllowedByConfig(host, config)) {
      throw WebRequestDeniedException(
        'Domain "$host" is not in whitelist(useAllowlist=true,'
        'allowedDomains=${config.allowedDomains})',
      );
    }
    final check = await checkHost(host);
    if (!check.allowed) {
      throw WebRequestDeniedException('"$host" request denied:${check.reason}');
    }
  }

  // ---------------------------------------------------------------------------
  // 内部 — 私有 IP 判断
  // ---------------------------------------------------------------------------

  static bool _isPrivateAddress(InternetAddress addr) {
    if (addr.type == InternetAddressType.IPv6) {
      final s = addr.address.toLowerCase();
      // ::1, ::, fc00::/7, fe80::/10
      if (s == '::1' || s == '::') return true;
      if (s.startsWith('fc') || s.startsWith('fd')) return true; // fc00::/7
      if (s.startsWith('fe80:')) return true; // fe80::/10
      return false;
    }

    // IPv4
    final parts = addr.address.split('.');
    if (parts.length != 4) return true; // 解析不出来视为不安全

    int? p(int i) => int.tryParse(parts[i]);
    final a = p(0), b = p(1);
    if (a == null || b == null) return true;

    if (a == 127) return true; // 127.0.0.0/8
    if (a == 10) return true; // 10.0.0.0/8
    if (a == 172 && b >= 16 && b <= 31) return true; // 172.16.0.0/12
    if (a == 192 && b == 168) return true; // 192.168.0.0/16
    if (a == 169 && b == 254) return true; // 169.254.0.0/16
    if (a == 0) return true; // 0.0.0.0/8
    if (a >= 224) return true; // 224.0.0.0/4 multicast + 240/4 reserved
    return false;
  }
}

/// 单次 host 校验结果
class HostCheckResult {
  final String host;
  final bool allowed;
  final String reason;

  const HostCheckResult._({
    required this.host,
    required this.allowed,
    required this.reason,
  });

  factory HostCheckResult.allow(String host) =>
      HostCheckResult._(host: host, allowed: true, reason: '');

  factory HostCheckResult.deny(String host, String reason) =>
      HostCheckResult._(host: host, allowed: false, reason: reason);
}

/// 网络策略拒绝时抛出
class WebRequestDeniedException implements Exception {
  final String message;

  WebRequestDeniedException(this.message);

  @override
  String toString() => 'WebRequestDeniedException: $message';
}