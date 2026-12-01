import 'package:flutter/material.dart';

import '../models/drop.dart';
import '../services/drop_service.dart';
import '../services/file_saver.dart';
import '../util/format.dart';
import 'errors.dart';
import 'services_scope.dart';
import 'splash_screen.dart';
import 'theme.dart';
import 'widgets/drop_contents.dart';
import 'widgets/ui_kit.dart';

/// Opens a public-link drop (`?p=<token>`) without signing in.
///
/// The drop burns when the receiver taps "Open", not on page load, so link
/// previews or an accidental visit don't use up the single open. Files stay
/// downloadable for [DropService.publicDownloadWindow] after that.
class PublicReceiveScreen extends StatefulWidget {
  const PublicReceiveScreen({super.key, required this.token, this.onLeave});

  final String token;

  /// Called by "Open Burner" when shown as the app's start page. When null
  /// (pushed from the Receive page), the screen simply pops.
  final VoidCallback? onLeave;

  @override
  State<PublicReceiveScreen> createState() => _PublicReceiveScreenState();
}

class _PublicReceiveScreenState extends State<PublicReceiveScreen> {
  bool _loading = true;
  bool _opening = false;
  bool _opened = false;
  Drop? _drop;
  String? _error;
  final _progress = <String, double>{};
  final _saved = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _drop == null && _error == null) _lookup();
  }

  Future<void> _lookup() async {
    try {
      final drop = await ServicesScope.of(context).drops.findPublic(widget.token);
      if (!mounted) return;
      setState(() {
        _drop = drop;
        if (drop == null) {
          _error = 'This link has expired or was already opened.';
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open() async {
    setState(() => _opening = true);
    try {
      await ServicesScope.of(context).drops.openPublic(_drop!);
      if (mounted) setState(() => _opened = true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _drop = null;
        _error = 'This link was just opened by someone else, or it expired.';
      });
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _download(DropFile file) async {
    final drops = ServicesScope.of(context).drops;
    setState(() => _progress[file.path] = 0);
    try {
      final bytes = await drops.downloadPublic(file, onProgress: (got, total) {
        if (mounted && total > 0) setState(() => _progress[file.path] = got / total);
      });
      final where =
          await saveDownloadedFile(file.name, bytes, mimeType: file.contentType);
      if (!mounted) return;
      if (where != null) {
        setState(() => _saved.add(file.path));
        showMessage(context, where);
      }
    } catch (e) {
      if (mounted) showMessage(context, describeError(e), error: true);
    } finally {
      if (mounted) setState(() => _progress.remove(file.path));
    }
  }

  Future<void> _downloadAll() async {
    for (final f in _drop!.files) {
      if (!_saved.contains(f.path)) await _download(f);
      if (!mounted) return;
    }
  }

  void _leave() {
    if (widget.onLeave != null) {
      widget.onLeave!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.onLeave == null,
        titleSpacing: Space.lg,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BurnerFlame(size: 26),
            const SizedBox(width: Space.sm),
            Text('Burner', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.xxxl),
          children: [
            ContentWidth(
              maxWidth: 560,
              child: AnimatedSwitcher(
                duration: Motion.of(context, Motion.medium),
                child: KeyedSubtree(
                  key: ValueKey('${_loading}_${_drop != null}_$_opened'),
                  child: _body(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(Space.xxxl),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final drop = _drop;
    if (drop == null) {
      return BurnerCard(
        child: EmptyState(
          icon: Icons.local_fire_department_outlined,
          title: 'Nothing here',
          message: _error ?? 'This link has expired or was already opened.',
          action: OutlinedButton(onPressed: _leave, child: const Text('Open Burner')),
        ),
      );
    }

    if (_opened) {
      final minutes = DropService.publicDownloadWindow.inMinutes;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropContentsView(
            drop: drop,
            justBurned: true,
            showCode: false,
            burnedMessage: 'The link no longer works. '
                '${drop.hasFiles ? 'Download the files within $minutes minutes. ' : ''}'
                'Save what you need before leaving this page.',
            progress: _progress,
            saved: _saved,
            onDownload: _download,
            onDownloadAll: _downloadAll,
          ),
          const SizedBox(height: Space.xl),
          TextButton(onPressed: _leave, child: const Text('Get Burner')),
        ],
      );
    }

    final parts = [
      if (drop.hasFiles)
        '${drop.files.length} file${drop.files.length == 1 ? '' : 's'} · ${formatBytes(drop.totalBytes)}',
      if (drop.hasText) 'a text note',
    ];
    return BurnerCard(
      padding: const EdgeInsets.all(Space.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: PulseRings(
              size: 128,
              child: IconBadge(Icons.mark_email_unread_rounded, size: 64),
            ),
          ),
          const SizedBox(height: Space.md),
          Text('Someone sent you a burner', style: t.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: Space.sm),
          Text(parts.join(' and '),
              style: t.titleMedium?.copyWith(color: c.textMuted), textAlign: TextAlign.center),
          const SizedBox(height: Space.xl),
          Container(
            padding: const EdgeInsets.all(Space.lg),
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.local_fire_department_outlined, color: c.accent),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(
                    'It opens only once. After you open it the link stops working, '
                    'so open it on the device where you want to keep it.',
                    style: t.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          GradientButton(
            label: 'Open',
            icon: Icons.lock_open_rounded,
            busy: _opening,
            onPressed: _open,
          ),
          const SizedBox(height: Space.md),
          Text(
            'Expires in ${formatRemaining(drop.expiresAt)}',
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: c.textFaint),
          ),
        ],
      ),
    );
  }
}
