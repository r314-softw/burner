import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/drop.dart';
import '../../util/format.dart';
import '../../services/file_revealer.dart';
import '../../services/file_saver.dart';
import '../errors.dart';
import '../services_scope.dart';
import '../locale_controller.dart';
import '../theme.dart';
import 'ui_kit.dart';

/// Shows a drop's code (or public link), copy actions and a QR code so
/// another device can pick it up.
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.drop,
    this.trailing,
    this.extraActions = const [],
  });

  final Drop drop;
  final Widget? trailing;

  /// More buttons next to Copy code / Copy link (e.g. Download in My drops).
  final List<Widget> extraActions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final l = context.l10n;
    final c = BurnerColors.of(context);
    final link = ServicesScope.of(context).linkFor(drop);

    final pills = Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        StatusPill(
          label: l.expiresIn(formatRemaining(drop.expiresAt)),
          tone: PillTone.accent,
          icon: Icons.timer_outlined,
        ),
        if (drop.isPublic)
          StatusPill(label: l.publicLink, icon: Icons.public_rounded)
        else if (drop.burnAfterRead)
          StatusPill(label: l.burnsAfterFirstOpen, icon: Icons.local_fire_department_outlined),
      ],
    );

    final actions = Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        if (!drop.isPublic)
          FilledButton.icon(
            onPressed: () => _copy(context, drop.code, l.codeCopied),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(l.copyCode),
          ),
        if (link != null)
          (drop.isPublic ? FilledButton.icon : OutlinedButton.icon)(
            onPressed: () => _copy(context, link, l.linkCopied),
            icon: const Icon(Icons.link_rounded, size: 18),
            label: Text(l.copyLink),
          ),
        ...extraActions,
        ?trailing,
      ],
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const SuccessCheck(),
            const SizedBox(width: Space.sm),
            Text(drop.isPublic ? l.publicLinkReady : l.dropReady,
                style: t.titleMedium),
          ],
        ),
        const SizedBox(height: Space.lg),
        if (drop.isPublic)
          link == null
              ? Text(l.setWebUrl,
                  style: t.bodyMedium?.copyWith(color: c.danger))
              : Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(Space.md),
                  decoration: BoxDecoration(
                    color: c.surfaceSunken,
                    borderRadius: BorderRadius.circular(Radii.md),
                    border: Border.all(color: c.border),
                  ),
                  child: SelectableText(
                    link,
                    maxLines: 3,
                    style: t.bodySmall?.copyWith(fontFamily: BurnerTheme.monoFamily),
                  ),
                )
        else
          CodeTiles(code: drop.code, semanticsLabel: l.codeSemantics(drop.code.split('').join(' '))),
        const SizedBox(height: Space.lg),
        pills,
        if (drop.isPublic) ...[
          const SizedBox(height: Space.sm),
          Text(l.publicLinkOnce,
              style: t.bodySmall?.copyWith(color: c.textMuted)),
        ],
        const SizedBox(height: Space.lg),
        actions,
      ],
    );

    final qrData = link ?? (drop.isPublic ? null : drop.code);
    final qr = qrData == null ? null : PopIn(delay: const Duration(milliseconds: 250), child: _qr(qrData, l.qrLabel));

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.lg),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.accentSoft, c.surface],
        ),
        border: Border.all(color: c.accent.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.all(Space.xl),
      child: LayoutBuilder(builder: (context, constraints) {
        if (qr == null) return details;
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [details, const SizedBox(height: Space.xl), Center(child: qr)],
          );
        }
        return Row(
          children: [
            Expanded(child: details),
            const SizedBox(width: Space.xl),
            qr,
          ],
        );
      }),
    );
  }

  static Widget _qr(String data, String label) => Semantics(
        label: label,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          child: QrImageView(
            data: data,
            size: 156,
            padding: EdgeInsets.zero,
            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF1F1915)),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.circle,
              color: Color(0xFF1F1915),
            ),
          ),
        ),
      );

  static Future<void> _copy(BuildContext context, String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) showMessage(context, message);
  }
}

/// Opens a dialog with the [ShareCard] for [drop]. It is as tall as its
/// content, and lets the owner download the drop directly (no need to copy
/// their own code into another device).
Future<void> showShareDialog(BuildContext context, Drop drop) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(Space.lg),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Material(
          color: BurnerColors.of(context).surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          child: SingleChildScrollView(
            child: ShareCard(
              drop: drop,
              extraActions: [
                if (drop.hasFiles) _DownloadOwnButton(drop: drop),
                if (drop.hasText)
                  OutlinedButton.icon(
                    onPressed: () => ShareCard._copy(context, drop.text, context.l10n.textCopied),
                    icon: const Icon(Icons.notes_rounded, size: 18),
                    label: Text(context.l10n.copyText),
                  ),
              ],
              trailing: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.l10n.close),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Saves every file of your own drop on this device, then opens the folder.
class _DownloadOwnButton extends StatefulWidget {
  const _DownloadOwnButton({required this.drop});

  final Drop drop;

  @override
  State<_DownloadOwnButton> createState() => _DownloadOwnButtonState();
}

class _DownloadOwnButtonState extends State<_DownloadOwnButton> {
  double? _progress;

  Future<void> _download() async {
    final drops = ServicesScope.of(context).drops;
    final files = widget.drop.files;
    final total = widget.drop.totalBytes;
    var done = 0;
    SavedFile? last;
    setState(() => _progress = 0);
    try {
      for (final file in files) {
        final bytes = await drops.download(file, onProgress: (got, _) {
          if (mounted && total > 0) setState(() => _progress = (done + got) / total);
        });
        done += file.size;
        last = await saveDownloadedFile(file.name, bytes, mimeType: file.contentType) ?? last;
        if (!mounted) return;
      }
      if (last != null && mounted) {
        showSaved(context, last);
        if (last.canReveal) revealSavedFile(last);
      }
    } catch (e) {
      if (mounted) showMessage(context, describeError(e, context.l10n), error: true);
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final busy = _progress != null;
    return OutlinedButton.icon(
      onPressed: busy ? null : _download,
      icon: busy
          ? SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2, value: _progress),
            )
          : const Icon(Icons.download_rounded, size: 18),
      label: Text(widget.drop.files.length == 1 ? l.download : l.downloadAll),
    );
  }
}
