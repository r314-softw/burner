import 'package:cross_file/cross_file.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/drop.dart';
import '../services/account_service.dart';
import '../services/drop_service.dart';
import '../services/dropmail_inbox.dart';
import '../services/send_draft.dart';
import '../services/share_intake.dart';
import '../util/format.dart';
import '../config/features.dart';
import 'errors.dart';
import 'files_consent.dart';
import 'paywall_sheet.dart';
import 'trial.dart';
import 'nearby/send_sheet.dart';
import 'services_scope.dart';
import 'locale_controller.dart';
import 'theme.dart';
import 'widgets/file_thumb.dart';
import 'widgets/share_card.dart';
import 'widgets/ui_kit.dart';

/// Create a drop: drag files in (or pick them, or share them in from another
/// app), add text, choose expiry, then get a code/link or send it to a
/// nearby device.
class SendPage extends StatefulWidget {
  const SendPage({
    super.key,
    this.dropEnabled = true,
    this.ownBeaconIds,
    this.dropmail,
  });

  /// Disable the drop target while another page is in front (desktop_drop
  /// keeps receiving events for hidden targets otherwise).
  final bool dropEnabled;

  /// This device's Nearby beacon, so the nearby scan can skip it.
  final Set<String> Function()? ownBeaconIds;

  /// This device's Dropmail inbox; null hides "To my Dropmail".
  final DropmailInbox? dropmail;

  @override
  State<SendPage> createState() => _SendPageState();
}

class _PendingFile {
  _PendingFile(this.file, this.size);
  final XFile file;
  final int size;
}

class _SendPageState extends State<SendPage> {
  final _text = TextEditingController();
  final _files = <_PendingFile>[];
  Duration _ttl = DropLimits.defaultTtl;
  bool _burnAfterRead = false;
  bool _public = false;
  bool _dragging = false;
  bool _sending = false;
  double? _progress;
  Drop? _created;
  ShareIntake? _intake;
  SendDraft? _draft;
  AppLifecycleListener? _lifecycle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intake == null) {
      final s = ServicesScope.of(context);
      _draft = SendDraft(s.auth.user?.uid);
      _intake = s.shareIntake;
      _lifecycle = AppLifecycleListener(onHide: () => _draft?.flush());
      // Restore the unsent draft first, so shared content is added to it.
      _restoreDraft().whenComplete(() {
        if (!mounted) return;
        _intake!.addListener(_takeShared);
        _takeShared();
        _text.addListener(_saveDraft);
      });
    }
  }

  @override
  void dispose() {
    _intake?.removeListener(_takeShared);
    _lifecycle?.dispose();
    _draft?.flush();
    _text.dispose();
    super.dispose();
  }

  Future<void> _restoreDraft() async {
    final draft = await _draft?.load();
    if (draft == null || !mounted) return;
    _text.text = draft.text;
    setState(() {
      _ttl = DropLimits.ttlOptions.contains(draft.ttl) ? draft.ttl! : _ttl;
      _burnAfterRead = draft.burnAfterRead;
      _public = draft.isPublic;
    });
    if (!kIsWeb && draft.filePaths.isNotEmpty) {
      // Files that were moved or deleted since are skipped quietly.
      await _addFiles(draft.filePaths.map(XFile.new), quiet: true);
    }
  }

  void _saveDraft() => _draft?.save(
    DraftData(
      text: _text.text,
      ttl: _ttl,
      burnAfterRead: _burnAfterRead,
      isPublic: _public,
      filePaths: kIsWeb
          ? const []
          : [
              for (final f in _files)
                if (f.file.path.isNotEmpty) f.file.path,
            ],
    ),
  );

  /// setState that also saves the draft.
  void _update(VoidCallback change) {
    setState(change);
    _saveDraft();
  }

  bool get _hasContent => _files.isNotEmpty || _text.text.trim().isNotEmpty;
  bool get _canSend => !_sending && _hasContent;

  /// Pulls in content shared from another app (or passed on the command line).
  void _takeShared() {
    final intake = _intake;
    if (intake == null) return;
    if (intake.error != null) {
      final error = intake.error!;
      intake.take();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showMessage(context, error, error: true);
      });
      return;
    }
    final payload = intake.take();
    if (payload == null || payload.isEmpty) return;
    if (payload.text.trim().isNotEmpty) {
      final current = _text.text;
      _text.text = current.isEmpty ? payload.text : '$current\n${payload.text}';
    }
    _addFiles(payload.files, announce: true);
  }

  DropRequest _request() => DropRequest(
    text: _text.text,
    files: _files.map((f) => f.file).toList(),
    ttl: _ttl,
    burnAfterRead: _burnAfterRead,
    isPublic: _public,
  );

  Future<void> _addFiles(
    Iterable<XFile> files, {
    bool announce = false,
    bool quiet = false,
  }) async {
    final added = <_PendingFile>[];
    for (final f in files) {
      // Directories show up as zero-length entries without a usable stream.
      final size = await f.length().catchError((_) => -1);
      if (size < 0) continue;
      added.add(_PendingFile(f, size));
    }
    if (!mounted) return;
    _update(() {
      _created = null;
      _files.addAll(added);
    });
    if (quiet) return;
    final skipped = files.length - added.length;
    if (skipped > 0) {
      showMessage(context, context.l10n.skippedFolders(skipped));
    } else if (announce && added.isNotEmpty) {
      showMessage(context, context.l10n.addedShared(added.length));
    }
  }

  Future<void> _pickFiles() async {
    try {
      final picked = await FilePicker.pickFiles(
        dialogTitle: context.l10n.dropZoneMobile,
      );
      await _addFiles(picked.map((p) => p.xFile));
    } catch (e) {
      if (mounted) {
        showMessage(
          context,
          context.l10n.filePickerError(describeError(e, context.l10n)),
          error: true,
        );
      }
    }
  }

  void _onDragDone(DropDoneDetails details) {
    setState(() => _dragging = false);
    if (details.files.isNotEmpty) {
      _addFiles(details.files);
    } else if ((details.rawText ?? '').trim().isNotEmpty) {
      final current = _text.text;
      _text.text = current.isEmpty
          ? details.rawText!
          : '$current\n${details.rawText}';
      setState(() => _created = null);
    }
  }

  void _clear() {
    setState(() {
      _files.clear();
      _text.clear();
    });
    _draft?.clear();
  }

  Future<void> _send() async {
    if (!await ensureFilesConsent(context) || !mounted) return;
    setState(() {
      _sending = true;
      _progress = _files.isEmpty ? null : 0;
    });
    try {
      final drop = await ServicesScope.of(context).drops.create(
        _request(),
        onProgress: (sent, total) {
          if (mounted && total > 0) setState(() => _progress = sent / total);
        },
      );
      if (!mounted) return;
      setState(() {
        _created = drop;
        _files.clear();
        _text.clear();
      });
      _draft?.clear();
    } catch (e) {
      if (mounted &&
          e is DropValidationException &&
          e.problem == DropProblem.trialUsedUp) {
        showTrialEnded(context);
      } else if (mounted) {
        showMessage(context, describeError(e, context.l10n), error: true);
        if (Features.paywallEnabled &&
            e is DropValidationException &&
            e.problem.isTierLimit) {
          showPaywall(context, reason: e.problem.name);
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _progress = null;
        });
      }
    }
  }

  /// Sends to the user's own Dropmail (Premium) instead of making a code.
  Future<void> _sendToDropmail(DropmailInbox inbox) async {
    if (!inbox.enabled) {
      if (Features.paywallEnabled) showPaywall(context, reason: 'dropmail');
      return;
    }
    if (!await ensureFilesConsent(context) || !mounted) return;
    final s = ServicesScope.of(context);
    setState(() {
      _sending = true;
      _progress = _files.isEmpty ? null : 0;
    });
    try {
      final drop = await s.drops.create(
        DropRequest(
          text: _text.text,
          files: _files.map((f) => f.file).toList(),
          mailbox: true,
          fromDevice: s.identity.name,
        ),
        onProgress: (sent, total) {
          if (mounted && total > 0) setState(() => _progress = sent / total);
        },
      );
      inbox.noteSent(drop);
      if (!mounted) return;
      _clear();
      showMessage(context, context.l10n.sentToDropmail);
    } catch (e) {
      if (!mounted) return;
      showMessage(context, describeError(e, context.l10n), error: true);
      if (Features.paywallEnabled &&
          e is DropValidationException &&
          e.problem.isTierLimit) {
        showPaywall(context, reason: e.problem.name);
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _progress = null;
        });
      }
    }
  }

  Future<void> _sendNearby() async {
    if (!await ensureFilesConsent(context) || !mounted) return;
    final delivered = await showNearbySendSheet(
      context,
      _request(),
      ownBeaconIds: widget.ownBeaconIds,
    );
    if (delivered && mounted) {
      _clear();
      showMessage(context, context.l10n.deliveredBurns);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final isMobile = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final totalBytes = _files.fold(0, (s, f) => s + f.size);
    final l = context.l10n;
    // No public links, Nearby or Dropmail without an account.
    final trial = ServicesScope.of(context).auth.isTrial;

    return DropTarget(
      enable: widget.dropEnabled && !_sending,
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      onDragDone: _onDragDone,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.xl,
          Space.lg,
          Space.xxxl,
        ),
        children: [
          ContentWidth(
            child: StaggeredColumn(
              children: [
                PageHeader(
                  title: l.sendTitle,
                  subtitle: isMobile
                      ? l.sendSubtitleMobile
                      : l.sendSubtitleDesktop,
                ),
                AnimatedSwitcher(
                  duration: Motion.of(context, Motion.medium),
                  child: _created == null
                      ? const SizedBox.shrink()
                      : Padding(
                          key: ValueKey(_created!.code),
                          padding: const EdgeInsets.only(bottom: Space.xl),
                          child: ShareCard(
                            drop: _created!,
                            trailing: TextButton.icon(
                              onPressed: () => setState(() => _created = null),
                              icon: const Icon(Icons.add_rounded),
                              label: Text(l.newDrop),
                            ),
                          ),
                        ),
                ),
                _DropZone(
                  dragging: _dragging,
                  isMobile: isMobile,
                  onPick: _sending ? null : _pickFiles,
                ),
                if (_files.isNotEmpty) ...[
                  const SizedBox(height: Space.md),
                  BurnerCard(
                    padding: const EdgeInsets.symmetric(vertical: Space.sm),
                    child: Column(
                      children: [
                        for (final (i, f) in _files.indexed)
                          FadeSlideIn(
                            index: i,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: Space.lg,
                              ),
                              leading: FileThumb(
                                key: ObjectKey(f),
                                file: f.file,
                                size: f.size,
                              ),
                              title: Text(
                                f.file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.titleSmall,
                              ),
                              subtitle: Text(
                                [
                                  fileTypeLabel(f.file.name),
                                  formatBytes(f.size),
                                ].where((p) => p.isNotEmpty).join(' · '),
                                style: t.bodySmall?.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: l.removeFile(f.file.name),
                                icon: const Icon(Icons.close_rounded),
                                onPressed: _sending
                                    ? null
                                    : () => _update(() => _files.remove(f)),
                              ),
                            ),
                          ),
                        const Divider(height: Space.lg),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.lg,
                          ),
                          child: Row(
                            children: [
                              Text(
                                l.filesSummary(
                                  _files.length,
                                  formatBytes(totalBytes),
                                ),
                                style: t.bodySmall?.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: _sending
                                    ? null
                                    : () => _update(_files.clear),
                                child: Text(l.clearAll),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: Space.lg),
                TextField(
                  controller: _text,
                  enabled: !_sending,
                  minLines: 3,
                  maxLines: 8,
                  maxLength: DropLimits.maxTextChars,
                  buildCounter:
                      (
                        context, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => currentLength > 1000
                      ? Text('$currentLength / $maxLength')
                      : null,
                  onChanged: (_) => setState(() => _created = null),
                  decoration: InputDecoration(
                    labelText: l.textLabel,
                    hintText: l.textHint,
                    alignLabelWithHint: true,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 44),
                      child: Icon(Icons.notes_rounded),
                    ),
                  ),
                ),
                const SizedBox(height: Space.lg),
                SectionLabel(l.options),
                BurnerCard(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 20,
                            color: c.textMuted,
                          ),
                          const SizedBox(width: Space.sm),
                          Text(l.expiresAfter, style: t.titleSmall),
                        ],
                      ),
                      const SizedBox(height: Space.md),
                      SegmentedButton<Duration>(
                        showSelectedIcon: false,
                        segments: [
                          for (final d in DropLimits.ttlOptions)
                            ButtonSegment(value: d, label: Text(_shortTtl(d))),
                        ],
                        selected: {_ttl},
                        onSelectionChanged: _sending
                            ? null
                            : (s) => _update(() => _ttl = s.first),
                      ),
                      const SizedBox(height: Space.sm),
                      if (!trial)
                        _OptionSwitch(
                          icon: Icons.public_rounded,
                          title: l.publicLink,
                          subtitle: l.publicLinkHint,
                          value: _public,
                          onChanged: _sending
                              ? null
                              : (v) => _update(() => _public = v),
                        ),
                      _OptionSwitch(
                        icon: Icons.local_fire_department_outlined,
                        title: l.burnAfterOpen,
                        subtitle: _public ? l.burnHintPublic : l.burnHint,
                        value: _public || _burnAfterRead,
                        onChanged: _sending || _public
                            ? null
                            : (v) => _update(() => _burnAfterRead = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.xl),
                if (_sending) ...[
                  LinearProgressIndicator(value: _progress, minHeight: 6),
                  const SizedBox(height: Space.sm),
                  Text(
                    _progress == null
                        ? l.creatingDrop
                        : l.uploadingPercent((_progress! * 100).round()),
                    style: t.bodySmall?.copyWith(color: c.textMuted),
                  ),
                  const SizedBox(height: Space.md),
                ],
                GradientButton(
                  height: 44,
                  label: _public
                      ? l.createPublicLink
                      : l.createDrop(durationLabel(l, _ttl)),
                  icon: Icons.local_fire_department_rounded,
                  busy: _sending,
                  onPressed: _canSend ? _send : null,
                ),
                const SizedBox(height: Space.md),
                if (!trial)
                  OutlinedButton.icon(
                    onPressed: _canSend && !_public ? _sendNearby : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: Icon(
                      Icons.bluetooth_searching_rounded,
                      color: BurnerColors.of(context).secondary,
                    ),
                    label: Text(l.sendNearby),
                  ),
                if (widget.dropmail case final inbox?
                    when !trial &&
                        (Features.paywallEnabled || inbox.enabled)) ...[
                  const SizedBox(height: Space.sm),
                  OutlinedButton.icon(
                    onPressed: _canSend && !_public
                        ? () => _sendToDropmail(inbox)
                        : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: Icon(
                      inbox.enabled
                          ? Icons.markunread_mailbox_rounded
                          : Icons.workspace_premium_rounded,
                      color: c.success,
                    ),
                    label: Text(l.sendToDropmail),
                  ),
                ],
                if (_public)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: Text(
                      l.nearbyPublicNote,
                      style: t.bodySmall?.copyWith(color: c.textFaint),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _shortTtl(Duration d) {
    if (d.inDays >= 1) return '${d.inDays}d';
    if (d.inHours >= 1) return '${d.inHours}h';
    return '${d.inMinutes}m';
  }
}

class _OptionSwitch extends StatelessWidget {
  const _OptionSwitch({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: onChanged,
      secondary: Icon(icon, color: c.textMuted),
      title: Text(title, style: t.titleSmall),
      subtitle: Text(
        subtitle,
        style: t.bodySmall?.copyWith(color: c.textMuted),
      ),
    );
  }
}

class _DropZone extends StatelessWidget {
  const _DropZone({
    required this.dragging,
    required this.isMobile,
    required this.onPick,
  });

  final bool dragging;
  final bool isMobile;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final l = context.l10n;
    // The user's own per-drop limit (free 25 MB, Premium 80-250 MB); the
    // free limit until the profile has loaded.
    final account = ServicesScope.of(context).account;
    final policy =
        account?.cached?.policyAt(account.now) ?? TierPolicy.clientFree;
    final maxMb = policy.maxDropMb;
    final icon = AnimatedScale(
      duration: Motion.of(context, Motion.medium),
      curve: Curves.easeOutBack,
      scale: dragging ? 1.15 : 1,
      child: Floating(
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            gradient: BurnerColors.of(context).accentGradient,
            borderRadius: BorderRadius.circular(20),
          ),
          child: AnimatedSwitcher(
            duration: Motion.of(context, Motion.fast),
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: child),
            child: Icon(
              dragging ? Icons.download_rounded : Icons.upload_rounded,
              key: ValueKey(dragging),
              size: 32,
              color: BurnerColors.of(context).onAccent,
            ),
          ),
        ),
      ),
    );
    Widget title(TextAlign align) => Text(
      dragging
          ? l.dropZoneRelease
          : isMobile
          ? l.dropZoneMobile
          : l.dropZoneDesktop,
      style: t.titleMedium,
      textAlign: align,
    );
    Widget hint(TextAlign align) => Text(
      isMobile ? l.dropZoneHintMobile(maxMb) : l.dropZoneHintDesktop(maxMb),
      style: t.bodySmall?.copyWith(color: c.textMuted),
      textAlign: align,
    );
    final browse = OutlinedButton.icon(
      onPressed: onPick,
      icon: const Icon(Icons.folder_open_rounded),
      label: Text(l.browseFiles),
    );
    return DashedBorder(
      color: dragging ? c.accentStrong : c.accentStrong.withAlpha(135),
      strokeWidth: dragging ? 3 : 0.9,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.fast),
        padding: EdgeInsets.symmetric(
          horizontal: Space.xl,
          vertical: isMobile ? Space.xl : 40,
        ),
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: BorderRadius.circular(Radii.xl),
        ),
        // Stacked on narrow screens (phones, a narrow browser window);
        // icon, title + hint and button in one row when there's room.
        child: LayoutBuilder(
          builder: (context, box) => box.maxWidth < 560
              ? Column(
                  children: [
                    icon,
                    const SizedBox(height: Space.lg),
                    title(TextAlign.center),
                    if (!dragging) ...[
                      const SizedBox(height: Space.xs),
                      hint(TextAlign.center),
                      const SizedBox(height: Space.lg),
                      browse,
                    ],
                  ],
                )
              : Row(
                  children: [
                    icon,
                    const SizedBox(width: Space.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          title(TextAlign.start),
                          if (!dragging) ...[
                            const SizedBox(height: Space.xs),
                            hint(TextAlign.start),
                          ],
                        ],
                      ),
                    ),
                    if (!dragging) ...[const SizedBox(width: Space.lg), browse],
                  ],
                ),
        ),
      ),
    );
  }
}
