import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'app_notifier.dart';

/// Desktop notifications through `notify-send` (libnotify-bin, installed on
/// Ubuntu). With `--action` and `--wait` (libnotify 0.8+) the buttons work
/// and the chosen one is reported back; older versions just show the text.
class LinuxNotifier implements AppNotifier {
  final _events = StreamController<NotificationEvent>.broadcast();
  final _running = <String, Process>{};
  bool? _supportsActions;

  @override
  Stream<NotificationEvent> get events => _events.stream;

  @override
  Future<bool> requestPermission() async => true;

  Future<bool> _actionsSupported() async {
    final known = _supportsActions;
    if (known != null) return known;
    try {
      final help = await Process.run('notify-send', ['--help']);
      return _supportsActions = '${help.stdout}${help.stderr}'.contains('--action');
    } on ProcessException {
      return _supportsActions = false;
    }
  }

  @override
  Future<void> show(AppNotification n) async {
    final withActions = n.buttons.isNotEmpty && await _actionsSupported();
    final args = [
      '--app-name=Peteca',
      '--icon=burner',
      // Critical stays on screen until answered (GNOME), like a dialog.
      '--urgency=${n.urgent ? 'critical' : 'normal'}',
      if (n.timeout != null && !n.urgent) '--expire-time=${n.timeout!.inMilliseconds}',
      if (withActions) ...[
        '--wait',
        '--action=default=Open',
        for (final b in n.buttons) '--action=${b.id}=${b.label}',
      ],
      n.title,
      [n.body, ...n.lines].join('\n'),
    ];
    await _stop(n.id);

    try {
      final process = await Process.start('notify-send', args);
      _running[n.id] = process;
      final timeout = n.timeout;
      if (timeout != null) {
        Timer(timeout, () {
          if (_running[n.id] == process) _stop(n.id);
        });
      }
      if (!withActions) return;
      final out = await process.stdout.transform(utf8.decoder).join();
      if (_running[n.id] != process) return; // replaced or cancelled
      _running.remove(n.id);
      final chosen = out.trim();
      if (chosen.isNotEmpty) {
        _events.add(NotificationEvent(
          id: n.id,
          buttonId: chosen == 'default' ? '' : chosen,
          payload: n.payload,
        ));
      }
    } on ProcessException {
      // notify-send is not installed: nothing to show it with.
    }
  }

  Future<void> _stop(String id) async {
    _running.remove(id)?.kill();
  }

  @override
  Future<void> cancel(String id) => _stop(id);

  @override
  Future<void> dispose() async {
    for (final id in _running.keys.toList()) {
      await _stop(id);
    }
    await _events.close();
  }
}
