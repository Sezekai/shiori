import 'package:flutter_test/flutter_test.dart';
import 'package:shiori/core/app_updater.dart';

void main() {
  test('compares versions', () {
    expect(AppUpdater.newer('1.6.0', '1.5.0'), isTrue);
    expect(AppUpdater.newer('1.10.0', '1.9.2'), isTrue);
    expect(AppUpdater.newer('1.6.0', '1.6.0'), isFalse);
    expect(AppUpdater.newer('1.5.9', '1.6.0'), isFalse);
    expect(AppUpdater.newer('2.0.0', 'dev'), isFalse);
  });

  test('reads a GitHub release', () {
    final r = AppUpdater.parseRelease({
      'tag_name': 'v1.6.0',
      'html_url': 'https://github.com/Sezekai/shiori/releases/tag/v1.6.0',
      'body': 'notes',
      'assets': [
        {'name': 'Shiori-v1.6.0-android.apk', 'size': 10, 'digest': 'sha256:aa', 'browser_download_url': 'https://x/apk'},
        {'name': 'Shiori-v1.6.0-windows.zip', 'size': 20, 'digest': 'sha256:BB', 'browser_download_url': 'https://x/zip'},
      ],
    }, '-windows.zip');
    expect(r.version, '1.6.0');
    expect(r.asset, 'Shiori-v1.6.0-windows.zip');
    expect(r.size, 20);
    expect(r.sha256, 'bb');
    expect(r.url, 'https://x/zip');
  });
}
