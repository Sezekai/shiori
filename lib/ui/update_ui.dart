// Shiori's update screens, on the PC and the phone, built on the kit's
// app_updater.dart (app-standards/updates, kit 1.2): ask with the size and
// what's new, download as a job with the full progress display and Stop,
// then "Restart now" / "When I quit" (PC) or Install (phone), and
// "Updated to …" on the next start.

import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/app_updater.dart';
import '../core/jobs.dart';
import '../core/log.dart';
import 'widgets.dart';

AppUpdater get _u => AppUpdater.I;

/// Set by the PC or phone start-up code.
class UpdateHost {
  /// A context under the app's navigator, for dialogs.
  static BuildContext? Function() context = () => null;

  /// True on the phone.
  static bool phone = false;

  /// Shows a short message.
  static void Function(String message, {bool error}) say = (m, {error = false}) => toast(m, error ? ToastKind.error : ToastKind.ok);

  /// Quits Shiori properly (saving everything), for "Restart now".
  static VoidCallback quit = () {};

  /// Opens a web page (the phone sets this to Android's browser).
  static Future<void> Function(String url) openUrl = (url) async {
    try {
      if (Platform.isWindows) {
        await Process.start('rundll32', ['url.dll,FileProtocolHandler', url]);
      } else if (Platform.isMacOS) {
        await Process.start('open', [url]);
      } else {
        await Process.start('xdg-open', [url]);
      }
    } catch (e) {
      AppLog.I.warn('Couldn\'t open $url: $e');
    }
  };
}

/// "When I quit": install the downloaded update when Shiori closes.
bool installOnQuit = false;

/// Bumped when the update is put back to ready after a failed install.
final ValueNotifier<int> _retry = ValueNotifier(0);
Listenable get _watch => Listenable.merge([_u, _retry]);

/// A failed install leaves the downloaded update untouched, so it stays ready
/// to try again (the kit marks it failed, which would mean downloading again).
void _keepReady() {
  if (_u.phase == UpdatePhase.failed) {
    _u.phase = UpdatePhase.ready;
    _retry.value++;
  }
}

Future<void> _showInstallError(String message) async {
  final open = await _ask<bool>('The update couldn\'t be installed', Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(message, style: ts(c: tk.sec)),
    const SizedBox(height: 10),
    Text('Shiori is still running and nothing was changed. The update is still downloaded: you can try again, or install it by hand from the download page.',
        style: ts(size: 12, c: tk.faint)),
  ]), [
    ('Download page', true, false, Icons.open_in_new),
    ('OK', false, true, null),
  ]);
  if (open == true) openReleasePage();
}

String get releasePage =>
    _u.latest?.page.isNotEmpty == true ? _u.latest!.page : 'https://github.com/${_u.cfg.repo}/releases/latest';

void openReleasePage() => UpdateHost.openUrl(releasePage);

String _mb(int b) => '${(b / 1048576).toStringAsFixed(1)} MB';

/// A few seconds after start-up, then twice a day while Shiori runs.
void checkForUpdatesRegularly() {
  Timer(const Duration(seconds: 4), _u.check);
  Timer.periodic(const Duration(hours: 12), (_) {
    if (!_u.busy) _u.check();
  });
}

/// After start-up: says what an update did, once.
void reportUpdateOnStart({required String lastVersion, required ({bool ok, String message})? result}) {
  final now = _u.cfg.current;
  if (result != null && !result.ok) {
    UpdateHost.say('The update didn\'t finish: ${result.message}', error: true);
    return;
  }
  if (lastVersion.isNotEmpty && lastVersion != now && now != 'dev' && AppUpdater.newer(now, lastVersion)) {
    UpdateHost.say('Updated to Shiori $now');
  }
}

/// A dialog in the PC's or the phone's style. Returns the chosen value.
Future<T?> _ask<T>(String title, Widget body, List<(String label, T value, bool primary, IconData? icon)> buttons) {
  final ctx = UpdateHost.context();
  if (ctx == null) return Future.value(null);
  if (UpdateHost.phone) {
    return showDialog<T>(
      context: ctx,
      builder: (c) => AlertDialog(
        backgroundColor: tk.panel,
        title: Text(title, style: ts(size: 17, w: FontWeight.w700)),
        content: body,
        actions: [
          for (final (label, value, primary, _) in buttons)
            primary
                ? FilledButton(onPressed: () => Navigator.pop(c, value), child: Text(label))
                : TextButton(onPressed: () => Navigator.pop(c, value), child: Text(label)),
        ],
      ),
    );
  }
  return showDialog<T>(
    context: ctx,
    barrierColor: Colors.black54,
    builder: (c) => AppDialog(
      title: title,
      width: 520,
      body: body,
      actions: [
        // The main choice first, so Enter picks it.
        for (final (label, value, primary, icon) in [...buttons.where((b) => b.$3), ...buttons.where((b) => !b.$3)])
          primary
              ? Btn.primary(label, icon: icon, onTap: () => Navigator.pop(c, value))
              : Btn(label, icon: icon, onTap: () => Navigator.pop(c, value)),
      ],
    ),
  );
}

/// The Update button: asks, downloads with progress, then installs.
Future<void> startUpdate() async {
  final r = _u.latest;
  if (r == null) return;
  if (_u.ready) return finishUpdate();
  if (_u.busy) return;
  final why = _u.cantUpdate;
  if (why != null) {
    final open = await _ask<bool>('Update Shiori by hand', Text(why, style: ts(c: tk.sec)), [
      ('Cancel', false, false, null),
      ('Open the download page', true, true, Icons.open_in_new),
    ]);
    if (open == true) openReleasePage();
    return;
  }
  final notes = r.notes.split('\n').where((l) => l.trim().isNotEmpty).take(10).join('\n');
  final size = r.size > 0 ? _mb(r.size) : 'size not known';
  final ok = await _ask<bool>(
    'Update to Shiori ${r.version}?',
    Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        UpdateHost.phone
            ? 'It downloads from GitHub ($size), then Android\'s installer opens: press Install. Your library, history and downloads stay as they are.'
            : 'It downloads from GitHub ($size) and is checked. Then Shiori closes, the new version goes in place of this one, and Shiori opens again. '
                'Your library, history, settings and covers aren\'t touched, and if anything goes wrong the old version is put back.',
        style: ts(c: tk.sec),
      ),
      if (notes.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('What\'s new', style: ts(w: FontWeight.w600)),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: SingleChildScrollView(child: Text(notes, style: ts(size: 12, c: tk.sec))),
        ),
      ],
    ]),
    [
      ('Cancel', false, false, null),
      ('Download${r.size > 0 ? ' ${_mb(r.size)}' : ''}', true, true, Icons.download),
    ],
  );
  if (ok != true) return;
  // The download is a job, so the status bar (PC) or the bar above the tabs
  // (phone) shows it, with Stop.
  final c = Completer<bool>();
  Jobs.I.add(Job('Downloading Shiori ${r.version}', (job) async {
    final watch = Timer.periodic(const Duration(milliseconds: 300), (_) {
      if (job.cancelled) _u.cancel();
      if (_u.phase == UpdatePhase.checking) job.setDetail(_u.step);
    });
    try {
      final ok = await _u.download(onProgress: (d, t) => job.progress(d, total: t > 0 ? t : null, detail: progressDetail()));
      c.complete(ok);
      if (!ok && _u.error != null) throw Exception(_u.error);
      return ok ? 'Shiori ${r.version} downloaded and checked' : null;
    } finally {
      watch.cancel();
      if (!c.isCompleted) c.complete(false);
    }
  }));
  if (await c.future) await finishUpdate();
}

String progressDetail() {
  final s = _u.speed;
  return '${_mb(_u.received)} of ${_u.total > 0 ? _mb(_u.total) : '?'}${s > 0 ? ' · ${(s / 1048576).toStringAsFixed(1)} MB/s' : ''}';
}

/// Downloaded: restart now (PC) or open the installer (phone).
Future<void> finishUpdate() async {
  if (!_u.ready) return;
  final v = _u.latest!.version;
  if (UpdateHost.phone) {
    if (await _u.install()) return;
    final msg = _u.error ?? 'Android\'s installer couldn\'t be opened.';
    if (_u.phase == UpdatePhase.failed) {
      // The installer didn't open: say why, and keep the APK ready.
      _keepReady();
      await _showInstallError(msg);
    } else {
      // Android wants permission first; its settings page is opening.
      UpdateHost.say(msg);
    }
    return;
  }
  final now = await _ask<bool>(
    'Restart to finish?',
    Text('Shiori $v is downloaded and checked. Shiori closes for a few seconds while it\'s put in place, then opens again.',
        style: ts(c: tk.sec)),
    [
      ('When I quit Shiori', false, false, null),
      ('Restart now', true, true, Icons.restart_alt),
    ],
  );
  if (now == true) {
    // The install starts first. Only once it has started does Shiori stop its
    // jobs and quit (its normal close saves everything and stops the jobs).
    if (await _u.install(restart: true)) {
      UpdateHost.quit();
    } else {
      final msg = _u.error ?? 'The update couldn\'t be started.';
      _keepReady();
      await _showInstallError(msg);
    }
  } else if (now == false) {
    installOnQuit = true;
    UpdateHost.say('Shiori $v goes in when you close Shiori.');
  }
}

/// The version, update progress and buttons: Settings → About on the PC,
/// More → About on the phone.
class UpdateBox extends StatelessWidget {
  const UpdateBox({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _watch,
        builder: (_, _) {
          final u = _u;
          final r = u.latest;
          final downloading = u.phase == UpdatePhase.downloading || u.phase == UpdatePhase.checking;
          final status = downloading
              ? 'Downloading Shiori ${r?.version ?? ''}…'
              : u.checking
                  ? 'Checking for updates…'
                  : u.ready
                      ? 'Shiori ${r!.version} is downloaded and ready to install.'
                      : u.available
                          ? 'Shiori ${r!.version} is out.'
                          : u.checkError != null
                              ? 'Couldn\'t check for updates: ${u.checkError}'
                              : u.checkedAt != null
                                  ? 'This is the newest version.'
                                  : '';
          final f = u.fraction;
          final left = u.timeLeft;
          return SizedBox(
            width: double.infinity,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Shiori ${u.cfg.current}', style: ts(size: 15, w: FontWeight.w600)),
              if (status.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(status, style: ts(c: u.available ? lk.acc : (u.checkError != null ? tk.warn : tk.sec))),
              ],
              if (downloading) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: Progress(value: u.phase == UpdatePhase.checking ? null : f, height: 8)),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 44,
                    child: Text(f == null ? '' : '${(f * 100).floor()}%',
                        textAlign: TextAlign.right, style: ts(tab: true, w: FontWeight.w600)),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(u.phase == UpdatePhase.checking ? u.step : progressDetail(), style: ts(size: 12, c: tk.sec, tab: true)),
                Text(
                  '${formatDuration(u.elapsed)} elapsed · ${u.phase == UpdatePhase.checking ? 'almost done' : left == null ? 'working out time left…' : '${formatDuration(left)} left'}',
                  style: ts(size: 12, c: tk.faint, tab: true),
                ),
              ],
              if (u.error != null && !downloading) ...[
                const SizedBox(height: 6),
                Text(u.error!, style: ts(size: 12, c: u.phase == UpdatePhase.failed ? tk.danger : tk.warn)),
              ],
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (downloading)
                  Btn('Stop', icon: Icons.stop_circle_outlined, onTap: () {
                    u.cancel();
                    final j = Jobs.I.current;
                    if (j != null && j.name.startsWith('Downloading Shiori')) Jobs.I.cancel(j);
                  })
                else if (u.ready)
                  Btn.primary(UpdateHost.phone ? 'Install ${r!.version}' : 'Restart to update',
                      icon: UpdateHost.phone ? Icons.install_mobile : Icons.restart_alt, onTap: finishUpdate)
                else if (u.available)
                  Btn.primary('Update to ${r!.version}', icon: Icons.system_update_alt, onTap: startUpdate),
                if (!downloading) Btn('Check for updates', icon: Icons.refresh, onTap: u.checking ? null : u.check),
                if (u.available || u.error != null) Btn.ghost('Download page', icon: Icons.open_in_new, onTap: openReleasePage),
              ]),
              if (u.available && !u.ready && !downloading)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    UpdateHost.phone
                        ? 'Downloads here, then Android\'s installer opens.'
                        : 'Downloads here, then Shiori restarts into the new version. Nothing to unzip.',
                    style: ts(size: 12, c: tk.faint),
                  ),
                ),
            ]),
          );
        },
      );
}

/// A message at the top once a check finds a newer version (PC and phone).
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});
  static bool _hidden = false;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _watch,
        builder: (_, _) {
          final u = _u;
          if (!u.available || _hidden || u.busy) return const SizedBox();
          final v = u.latest!.version;
          return StatefulBuilder(
            builder: (context, set) => Container(
              margin: UpdateHost.phone ? EdgeInsets.zero : const EdgeInsets.fromLTRB(12, 10, 12, 0),
              padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
              decoration: BoxDecoration(
                color: lk.tint(tk.panel, 0.14),
                borderRadius: UpdateHost.phone ? null : BorderRadius.circular(lk.rPanel),
                border: UpdateHost.phone ? null : Border.all(color: lk.acc.withValues(alpha: 0.45)),
              ),
              child: Row(children: [
                Icon(Icons.new_releases_outlined, color: lk.acc, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      u.ready ? 'Shiori $v is downloaded and ready to install.' : 'Shiori $v is out. You have ${u.cfg.current}.',
                      style: ts(w: FontWeight.w600, size: UpdateHost.phone ? 13 : null),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ),
                Btn.primary(u.ready ? (UpdateHost.phone ? 'Install' : 'Restart') : 'Update',
                    icon: Icons.system_update_alt, dense: true, onTap: startUpdate),
                const SizedBox(width: 4),
                IconBtn(Icons.close, tooltip: 'Hide until next time', onTap: () {
                  _hidden = true;
                  set(() {});
                }),
              ]),
            ),
          );
        },
      );
}

/// In the PC's status bar: the version, or "Update to X" when one is out.
class UpdateChip extends StatelessWidget {
  const UpdateChip({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _watch,
        builder: (_, _) {
          final u = _u;
          if (u.available && !u.busy) {
            final v = u.latest!.version;
            return Btn.primary(u.ready ? 'Restart to update' : 'Update to $v',
                icon: u.ready ? Icons.restart_alt : Icons.system_update_alt,
                dense: true,
                tooltip: u.ready ? 'Restart into Shiori $v' : 'Download and install Shiori $v',
                onTap: startUpdate);
          }
          return Tooltip(
            message: u.checking
                ? 'Checking for updates…'
                : u.checkError != null
                    ? 'Couldn\'t check for updates: ${u.checkError}'
                    : u.checkedAt == null
                        ? 'Click to check for updates'
                        : 'This is the newest version. Click to check again.',
            child: GestureDetector(
              onTap: u.checking ? null : u.check,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Text('Shiori ${u.cfg.current}', style: ts(c: tk.faint, tab: true)),
              ),
            ),
          );
        },
      );
}
