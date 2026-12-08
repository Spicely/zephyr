import 'package:flutter_test/flutter_test.dart';
import 'package:zephyr/core/config/app_config.dart';
import 'package:zephyr/core/zephyr.dart';

void main() {
  setUp(() {
    AppConfig.resetForTest();
  });

  tearDown(() {
    AppConfig.resetForTest();
  });

  group('AppConfig Walle runtime override', () {
    test('falls back to local compile-time config when loader returns empty map', () async {
      await AppConfig.init(loader: () async => const <String, String>{});

      expect(AppConfig.activeBaseUrl, AppConfig.localBaseUrl);
      expect(AppConfig.activeChannel, AppConfig.localChannel);
      expect(AppConfig.activeAppId, AppConfig.localAppId);
      expect(AppConfig.activeProjectId, AppConfig.localAppId);
      expect(AppConfig.walleUid, isEmpty);
      expect(AppConfig.hasWalleOverride, isFalse);
      expect(zephyr.config.baseUrl, AppConfig.localBaseUrl);
      expect(zephyr.config.channel, AppConfig.localChannel);
      expect(zephyr.config.appId, AppConfig.localAppId);
      expect(zephyr.config.uid, isEmpty);
    });

    test('applies full trimmed Walle overrides when present', () async {
      await AppConfig.init(
        loader: () async => const <String, String>{
          'domain': '  https://override.example.org  ',
          'channel': '  WALLE01  ',
          'projectId': '  99  ',
          'uid': '  u123  ',
        },
      );

      expect(AppConfig.activeBaseUrl, 'https://override.example.org');
      expect(AppConfig.activeChannel, 'WALLE01');
      expect(AppConfig.activeAppId, '99');
      expect(AppConfig.activeProjectId, '99');
      expect(AppConfig.walleUid, 'u123');
      expect(AppConfig.hasWalleOverride, isTrue);
      expect(zephyr.config.baseUrl, 'https://override.example.org');
      expect(zephyr.config.channel, 'WALLE01');
      expect(zephyr.config.appId, '99');
      expect(zephyr.config.uid, 'u123');
    });

    test('supports partial Walle overrides with local fallback for blank fields', () async {
      await AppConfig.init(
        loader: () async => const <String, String>{
          'domain': '   ',
          'channel': 'PARTIAL_CH',
          'projectId': '',
        },
      );

      expect(AppConfig.activeBaseUrl, AppConfig.localBaseUrl);
      expect(AppConfig.activeChannel, 'PARTIAL_CH');
      expect(AppConfig.activeAppId, AppConfig.localAppId);
      expect(AppConfig.walleUid, isEmpty);
      expect(AppConfig.hasWalleOverride, isTrue);
    });

    test('ignores invalid Walle domain values and falls back to localBaseUrl', () async {
      const invalidDomains = <String>[
        'javascript:alert(1)',
        'ftp://files.example.org',
        'not-a-url',
        'https://',
        'http://',
      ];

      for (final badDomain in invalidDomains) {
        AppConfig.resetForTest();
        await AppConfig.init(
          loader: () async => <String, String>{'domain': badDomain},
        );
        expect(
          AppConfig.activeBaseUrl,
          AppConfig.localBaseUrl,
          reason: 'Domain "$badDomain" should be rejected',
        );
        expect(AppConfig.hasWalleOverride, isFalse);
      }
    });

    test('degrades safely to local config when loader throws', () async {
      await AppConfig.init(
        loader: () async => throw StateError('native bridge error'),
      );

      expect(AppConfig.activeBaseUrl, AppConfig.localBaseUrl);
      expect(AppConfig.activeChannel, AppConfig.localChannel);
      expect(AppConfig.activeAppId, AppConfig.localAppId);
      expect(AppConfig.walleUid, isEmpty);
      expect(AppConfig.hasWalleOverride, isFalse);
    });

    test('init is idempotent until resetForTest is called', () async {
      var calls = 0;
      await AppConfig.init(
        loader: () async {
          calls++;
          return const <String, String>{'channel': 'FIRST'};
        },
      );
      await AppConfig.init(
        loader: () async {
          calls++;
          return const <String, String>{'channel': 'SECOND'};
        },
      );

      expect(calls, 1);
      expect(AppConfig.activeChannel, 'FIRST');
    });

    test('ApiService.init wires activeBaseUrl and channel/appId headers from AppConfig', () async {
      await AppConfig.init(
        loader: () async => const <String, String>{
          'domain': 'https://walle-api.example.org',
          'channel': 'WALLE_API_CH',
          'projectId': '77',
        },
      );

      zephyr.apis.init();

      expect(zephyr.apis.client.baseUrl, 'https://walle-api.example.org');
      final headers = await zephyr.apis.client.headerBuilder!();
      expect(headers, <String, String>{
        'channel': 'WALLE_API_CH',
        'appId': '77',
      });
    });
  });
}
