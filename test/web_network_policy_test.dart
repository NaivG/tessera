// =============================================================================
// web_network_policy 单元测试 — 纯字符串匹配,无需网络
// =============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/core/web_network_policy.dart';

void main() {
  group('WebNetworkPolicy.isHostAllowed', () {
    test('空 patterns 全部拒绝', () {
      expect(WebNetworkPolicy.isHostAllowed('example.com', const []), isFalse);
      expect(
        WebNetworkPolicy.isHostAllowed('a.b.example.com', const []),
        isFalse,
      );
    });

    test('exact match', () {
      expect(
        WebNetworkPolicy.isHostAllowed('example.com', const ['example.com']),
        isTrue,
      );
      expect(
        WebNetworkPolicy.isHostAllowed('EXAMPLE.com', const ['example.com']),
        isTrue,
        reason: '大小写不敏感',
      );
      expect(
        WebNetworkPolicy.isHostAllowed('sub.example.com',
            const ['example.com']),
        isFalse,
        reason: '子域不被 exact 匹配',
      );
    });

    test('*. 通配符匹配子域', () {
      expect(
        WebNetworkPolicy.isHostAllowed('sub.example.com',
            const ['*.example.com']),
        isTrue,
      );
      expect(
        WebNetworkPolicy.isHostAllowed('a.b.example.com',
            const ['*.example.com']),
        isTrue,
      );
      expect(
        WebNetworkPolicy.isHostAllowed('example.com',
            const ['*.example.com']),
        isFalse,
        reason: '根域不被 *. 匹配',
      );
    });

    test('混合模式', () {
      const patterns = ['*.bing.com', 'github.com'];
      expect(
        WebNetworkPolicy.isHostAllowed('www.bing.com', patterns),
        isTrue,
      );
      expect(WebNetworkPolicy.isHostAllowed('github.com', patterns), isTrue);
      expect(
        WebNetworkPolicy.isHostAllowed('gist.github.com', patterns),
        isFalse,
        reason: 'gist 子域未被允许',
      );
    });

    test('* 匹配全部', () {
      expect(
        WebNetworkPolicy.isHostAllowed('anything.test', const ['*']),
        isTrue,
      );
    });

    test('空白 pattern 被忽略', () {
      expect(
        WebNetworkPolicy.isHostAllowed('example.com',
            const ['', '   ', 'example.com']),
        isTrue,
      );
    });
  });

  group('WebNetworkPolicy.checkHost (SSRF)', () {
    test('IPv4 字面量 — 私有地址被拒', () async {
      for (final ip in [
        '127.0.0.1',
        '127.1.2.3',
        '10.0.0.1',
        '172.16.0.1',
        '172.31.255.255',
        '192.168.1.1',
        '169.254.169.254', // AWS metadata
        '0.0.0.0',
        '224.0.0.1', // multicast
      ]) {
        final r = await WebNetworkPolicy.checkHost(ip);
        expect(r.allowed, isFalse, reason: '应拒绝 $ip (${r.reason})');
      }
    });

    test('IPv4 字面量 — 公网地址通过', () async {
      for (final ip in ['8.8.8.8', '1.1.1.1', '9.9.9.9']) {
        final r = await WebNetworkPolicy.checkHost(ip);
        expect(r.allowed, isTrue, reason: '$ip 应通过 (${r.reason})');
      }
    });

    test('IPv6 — loopback 与 link-local 被拒', () async {
      for (final ip in ['::1', 'fe80::1', 'fc00::1']) {
        final r = await WebNetworkPolicy.checkHost(ip);
        expect(r.allowed, isFalse, reason: '应拒绝 $ip');
      }
    });

    test('未知 host 返回 deny(防止 DNS rebinding)', () async {
      final r =
          await WebNetworkPolicy.checkHost('this-domain-definitely-does-not-exist-12345.invalid');
      expect(r.allowed, isFalse);
      expect(r.reason, isNotEmpty);
    });
  });
}