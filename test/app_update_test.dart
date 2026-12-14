import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mosque_app/services/app_update.dart';

http.Client _github(int status, [Map<String, dynamic>? body]) =>
    MockClient((req) async {
      expect(req.url.host, 'api.github.com');
      expect(req.url.path, '/repos/acme/masjid-app/releases/latest');
      return http.Response(jsonEncode(body ?? {}), status);
    });

Map<String, dynamic> _release(String tag, {bool apk = true}) => {
  'tag_name': tag,
  'name': 'Release $tag',
  'body': '## Fixes\n- Faster prayer times',
  'html_url': 'https://github.com/acme/masjid-app/releases/tag/$tag',
  'assets': [
    {
      'name': 'checksums.txt',
      'browser_download_url': 'https://example.com/checksums.txt',
      'size': 10,
    },
    if (apk)
      {
        'name': 'app-release.apk',
        'browser_download_url': 'https://example.com/app-release.apk',
        'size': 24000000,
      },
  ],
};

void main() {
  group('AppVersion', () {
    test('parses tags and pubspec versions', () {
      expect(AppVersion.parse('v1.2.3'), const AppVersion(1, 2, 3));
      expect(AppVersion.parse('1.2.3+7'), const AppVersion(1, 2, 3));
      expect(AppVersion.parse('2.0'), const AppVersion(2, 0, 0));
      expect(AppVersion.parse('V1.10.0-beta'), const AppVersion(1, 10, 0));
    });

    test('compares numerically, not as text', () {
      expect(AppVersion.parse('1.10.0') > AppVersion.parse('1.9.9'), isTrue);
      expect(AppVersion.parse('1.0.0') > AppVersion.parse('1.0.0'), isFalse);
    });
  });

  group('UpdateService', () {
    const current = AppVersion(1, 0, 0);

    test('finds a newer release and its APK', () async {
      final service = UpdateService(
        repo: 'acme/masjid-app',
        client: _github(200, _release('v1.1.0')),
      );
      final result = await service.check(current);
      expect(result, isA<UpdateAvailable>());
      final release = (result as UpdateAvailable).release;
      expect(release.version, const AppVersion(1, 1, 0));
      expect(release.apkUrl, 'https://example.com/app-release.apk');
      expect(release.apkSize, 24000000);
    });

    test('same or older release means up to date', () async {
      for (final tag in ['v1.0.0', 'v0.9.5']) {
        final service = UpdateService(
          repo: 'acme/masjid-app',
          client: _github(200, _release(tag)),
        );
        expect(await service.check(current), isA<UpToDate>());
      }
    });

    test('a repo with no releases yet is up to date', () async {
      final service = UpdateService(
        repo: 'acme/masjid-app',
        client: _github(404),
      );
      expect(await service.check(current), isA<UpToDate>());
    });

    test('server errors surface as a readable failure', () async {
      final service = UpdateService(
        repo: 'acme/masjid-app',
        client: _github(500),
      );
      expect(service.check(current), throwsA(isA<UpdateCheckException>()));
    });

    test('a build without a repo is reported as not configured', () async {
      final service = UpdateService(
        repo: '',
        client: MockClient((_) async => fail('must not call the network')),
      );
      expect(await service.check(current), isA<UpdatesNotConfigured>());
    });

    test('release without an APK still reports the update', () async {
      final service = UpdateService(
        repo: 'acme/masjid-app',
        client: _github(200, _release('v2.0.0', apk: false)),
      );
      final result = await service.check(current) as UpdateAvailable;
      expect(result.release.apkUrl, isNull);
    });
  });
}
