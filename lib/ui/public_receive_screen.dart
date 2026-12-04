import 'package:flutter/material.dart';

import '../models/drop.dart';
import '../services/drop_service.dart';
import '../services/file_revealer.dart';
import '../services/file_saver.dart';
import '../util/format.dart';
import 'errors.dart';
import 'services_scope.dart';
import 'splash_screen.dart';
import 'locale_controller.dart';
import 'theme.dart';
import 'widgets/drop_contents.dart';
import 'widgets/ui_kit.dart';
import '../telemetry/telemetry.dart';

/// Opens a public-link drop (`?p=<token>`) without signing in.
///
/// The drop burns when the receiver taps "Open", not on page load, so link
/// previews or an accidental visit don't use up the single open. Files stay
/// downloadable for [DropService.publicDownloadWindow] after that.
class PublicReceiveScreen extends StatefulWidget {
  const PublicReceiveScreen({super.key, required this.token, this.onLeave});

  final String token;

  /// Called by "Open Peteca" when shown as the app's start page. When null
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

  @override
  void initState() {
    super.initState();
    Telemetry.instance.screen('public_link');
  }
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
          _error = context.l10n.linkUsedOrExpired;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.l10n));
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
        _error = context.l10n.linkJustOpened;
      });
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<SavedFile?> _download(DropFile file) async {
    final drops = ServicesScope.of(context).drops;
    setState(() => _progress[file.path] = 0);
    try {
      final bytes = await drops.downloadPublic(file, onProgress: (got, total) {
        if (mounted && total > 0) setState(() => _progress[file.path] = got / total);
      });
      final where =
          await saveDownloadedFile(file.name, bytes, mimeType: file.contentType);
      if (!mounted) return null;
      if (where != null) {
        setState(() => _saved.add(file.path));
        showSaved(context, where);
      }
      return where;
    } catch (e) {
      if (mounted) showMessage(context, describeError(e, context.l10n), error: true);
      return null;
    } finally {
      if (mounted) setState(() => _progress.remove(file.path));
    }
  }

  /// Downloads every file, then opens the folder they went to.
  Future<void> _downloadAll() async {
    SavedFile? last;
    for (final f in _drop!.files) {
      if (!_saved.contains(f.path)) last = await _download(f) ?? last;
      if (!mounted) return;
    }
    if (last != null && last.canReveal) revealSavedFile(last);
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
            Text(context.l10n.appTitle, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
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
    final l = context.l10n;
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
          title: l.nothingHere,
          message: _error ?? l.linkUsedOrExpired,
          action: OutlinedButton(onPressed: _leave, child: Text(l.openBurner)),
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
            burnedMessage: [
              l.publicBurned,
              if (drop.hasFiles) l.publicDownloadWithin(minutes),
              l.publicSaveBefore,
            ].join(' '),
            progress: _progress,
            saved: _saved,
            onDownload: _download,
            onDownloadAll: _downloadAll,
          ),
          const SizedBox(height: Space.xl),
          TextButton(onPressed: _leave, child: Text(l.getBurner)),
        ],
      );
    }

    final parts = [
      if (drop.hasFiles) l.filesSummary(drop.files.length, formatBytes(drop.totalBytes)),
      if (drop.hasText) l.aTextNote,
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
          Text(l.someoneSentYou, style: t.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: Space.sm),
          Text(parts.length == 2 ? l.joinAnd(parts[0], parts[1]) : parts.join(),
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
                    l.opensOnce,
                    style: t.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          GradientButton(
            label: l.open,
            icon: Icons.lock_open_rounded,
            busy: _opening,
            onPressed: _open,
          ),
          const SizedBox(height: Space.md),
          Text(
            l.expiresIn(formatRemaining(drop.expiresAt)),
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: c.textFaint),
          ),
        ],
      ),
    );
  }
}
