import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'log.dart';

/// This build's version, set by the release build (`--dart-define`).
const appVersion = String.fromEnvironment('SHIORI_VERSION', defaultValue: 'dev');

/// Checks GitHub for a newer Shiori release. It only looks: the update
/// button opens the release page so you can download and install it yourself.
class Updates extends ChangeNotifier {
  Updates._();
  static final Updates I = Updates._();

  static const repo = 'Sezekai/shiori';
  static const releasesPage = 'https://github.com/$repo/releases/latest';

  bool checking = false;
  String? latest; // e.g. 1.5.0
  String? pageUrl; // the release page for it
  String? error;
  DateTime? checkedAt;
  bool dismissed = false;

  void dismiss() {
    dismissed = true;
    notifyListeners();
  }

  bool get available => latest != null && isNewer(latest!, appVersion);

  /// True when [a] is a later version than [b] (1.10.0 > 1.9.2).
  static bool isNewer(String a, String b) {
    List<int> parts(String v) =>
        v.replaceFirst(RegExp(r'^v'), '').split(RegExp(r'[.+-]')).take(3).map((x) => int.tryParse(x) ?? 0).toList();
    if (b == 'dev') return false;
    final x = parts(a), y = parts(b);
    for (var i = 0; i < 3; i++) {
      final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
      if (p != q) return p > q;
    }
    return false;
  }

  Future<void> check() async {
    if (checking) return;
    checking = true;
    error = null;
    notifyListeners();
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await http.getUrl(Uri.parse('https://api.github.com/repos/$repo/releases/latest'));
      req.headers.set('Accept', 'application/vnd.github+json');
      req.headers.set('User-Agent', 'Shiori/$appVersion');
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = await utf8.decodeStream(res);
      if (res.statusCode != 200) throw HttpException('GitHub answered ${res.statusCode}');
      final m = jsonDecode(body) as Map;
      latest = (m['tag_name'] as String).replaceFirst(RegExp(r'^v'), '');
      pageUrl = m['html_url'] as String? ?? releasesPage;
      checkedAt = DateTime.now();
      if (available) AppLog.I.info('Shiori $latest is available (this is $appVersion)');
    } catch (e) {
      error = 'Couldn\'t check for updates: $e';
      AppLog.I.info(error!);
    } finally {
      http.close(force: true);
      checking = false;
      notifyListeners();
    }
  }

  /// Opens the release page in the browser.
  static Future<void> openPage(String url, {Future<void> Function(String url)? android}) async {
    try {
      if (Platform.isWindows) {
        await Process.start('rundll32', ['url.dll,FileProtocolHandler', url]);
      } else if (Platform.isAndroid) {
        await android?.call(url);
      } else if (Platform.isMacOS) {
        await Process.start('open', [url]);
      } else {
        await Process.start('xdg-open', [url]);
      }
    } catch (e) {
      AppLog.I.warn('Couldn\'t open $url: $e');
    }
  }
}
