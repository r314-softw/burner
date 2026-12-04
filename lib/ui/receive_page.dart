import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/drop.dart';
import '../nearby/nearby_controllers.dart';
import '../services/file_revealer.dart';
import '../services/file_saver.dart';
import '../util/codes.dart';
import 'errors.dart';
import 'nearby/visibility_card.dart';
import 'public_receive_screen.dart';
import 'services_scope.dart';
import 'locale_controller.dart';
import 'theme.dart';
import 'widgets/drop_contents.dart';
import 'widgets/ui_kit.dart';

/// Open a drop by code (or pasted link), or receive from a nearby device.
class ReceivePage extends StatefulWidget {
  const ReceivePage({super.key, this.initialCode, this.receiver, this.openCode});

  /// Code taken from the launch URL (`?code=ABC234`), opened automatically.
  final String? initialCode;

  /// Nearby visibility; hidden when null (tests, unsupported setups).
  final NearbyReceiver? receiver;

  /// Set by the shell when a nearby transfer is delivered: opened right away.
  final ValueListenable<String?>? openCode;

  @override
  State<ReceivePage> createState() => _ReceivePageState();
}

class _ReceivePageState extends State<ReceivePage> {
  final _input = TextEditingController();
  bool _loading = false;
  String? _error;
  Drop? _drop;
  bool _justBurned = false;

  /// Per-file download progress (0..1), keyed by storage path.
  final _progress = <String, double>{};
  final _saved = <String>{};

  @override
  void initState() {
    super.initState();
    widget.openCode?.addListener(_onOpenCode);
    final code = widget.initialCode;
    if (code != null) {
      _input.text = DropCodes.format(code);
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
    }
  }

  @override
  void dispose() {
    widget.openCode?.removeListener(_onOpenCode);
    _input.dispose();
    super.dispose();
  }

  void _onOpenCode() {
    final code = widget.openCode?.value;
    if (code == null) return;
    _input.text = DropCodes.format(code);
    _open();
  }

  Future<void> _pasteAndOpen() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final value = data?.text ?? '';
    if (value.isEmpty) return;
    _input.text = value.trim();
    await _open();
  }

  Future<void> _open() async {
    final publicToken = DropCodes.parsePublicToken(_input.text);
    if (publicToken != null) {
      setState(() => _error = null);
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => PublicReceiveScreen(token: publicToken),
      ));
      return;
    }
    final code = DropCodes.parse(_input.text);
    if (code == null) {
      setState(() => _error = context.l10n.codeInvalid);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _drop = null;
      _justBurned = false;
      _progress.clear();
      _saved.clear();
    });
    final drops = ServicesScope.of(context).drops;
    try {
      final drop = await drops.find(code);
      if (drop == null) {
        setState(() => _error = context.l10n.noDropFound(DropCodes.format(code)));
        return;
      }
      setState(() => _drop = drop);
      try {
        await drops.markReceived(drop);
        if (mounted && drop.burnAfterRead) setState(() => _justBurned = true);
      } catch (e) {
        if (mounted && drop.burnAfterRead) {
          showMessage(context, context.l10n.burnFailed(describeError(e, context.l10n)), error: true);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.l10n));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<SavedFile?> _download(DropFile file) async {
    final drops = ServicesScope.of(context).drops;
    setState(() => _progress[file.path] = 0);
    try {
      final bytes = await drops.download(file, onProgress: (got, total) {
        if (mounted && total > 0) setState(() => _progress[file.path] = got / total);
      });
      final where = await saveDownloadedFile(file.name, bytes, mimeType: file.contentType);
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

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final receiver = widget.receiver;
    final l = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.xxxl),
      children: [
        ContentWidth(
          child: StaggeredColumn(
            children: [
              PageHeader(title: l.receiveTitle, subtitle: l.receiveSubtitle),
              BurnerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _input,
                      enabled: !_loading,
                      textCapitalization: TextCapitalization.characters,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _open(),
                      textAlign: TextAlign.center,
                      style: BurnerTheme.codeStyle(context, size: 28),
                      decoration: InputDecoration(
                        hintText: 'ABC-234',
                        hintStyle:
                            BurnerTheme.codeStyle(context, size: 28).copyWith(color: c.textFaint),
                        errorText: _error,
                        errorMaxLines: 3,
                        contentPadding: const EdgeInsets.symmetric(vertical: Space.xl),
                        suffixIcon: IconButton(
                          tooltip: l.pasteAndOpen,
                          icon: const Icon(Icons.content_paste_go_rounded),
                          onPressed: _loading ? null : _pasteAndOpen,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.lg),
                    GradientButton(
                      label: l.openDrop,
                      icon: Icons.lock_open_rounded,
                      busy: _loading,
                      onPressed: _open,
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: Motion.of(context, Motion.medium),
                child: _drop == null
                    ? const SizedBox.shrink()
                    : Padding(
                        key: ValueKey(_drop!.code),
                        padding: const EdgeInsets.only(top: Space.xl),
                        child: DropContentsView(
                          drop: _drop!,
                          justBurned: _justBurned,
                          progress: _progress,
                          saved: _saved,
                          onDownload: _download,
                          onDownloadAll: _downloadAll,
                        ),
                      ),
              ),
              if (receiver != null && !ServicesScope.of(context).auth.isTrial) ...[
                const SizedBox(height: Space.xl),
                SectionLabel(l.sectionNearby),
                NearbyVisibilityCard(receiver: receiver),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
