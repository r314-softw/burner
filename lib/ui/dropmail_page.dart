import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../config/features.dart';
import '../models/drop.dart';
import '../services/dropmail_inbox.dart';
import '../services/file_revealer.dart';
import '../services/file_saver.dart';
import '../util/format.dart';
import 'errors.dart';
import 'locale_controller.dart';
import 'paywall_sheet.dart';
import 'services_scope.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

/// Dropmail (Premium): what the user sent to their own devices. Without
/// Premium it explains the feature and offers the plans.
class DropmailPage extends StatelessWidget {
  const DropmailPage({super.key, required this.inbox});

  final DropmailInbox inbox;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: inbox,
      builder: (context, _) => RefreshIndicator(
        onRefresh: inbox.refresh,
        child: ListView(
          padding: const EdgeInsets.all(Space.xl),
          children: [
            ContentWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: l.navDropmail,
                    subtitle: l.dropmailSubtitle,
                  ),
                  const SizedBox(height: Space.xl),
                  if (!inbox.enabled)
                    const _Locked()
                  else if (inbox.items.isEmpty)
                    EmptyState(
                      icon: Icons.markunread_mailbox_outlined,
                      title: l.dropmailEmpty,
                      message: l.dropmailEmptyHint,
                    )
                  else
                    StaggeredColumn(
                      children: [
                        for (final drop in inbox.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Space.md),
                            child: _Item(
                              key: ValueKey(drop.code),
                              drop: drop,
                              inbox: inbox,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Locked extends StatelessWidget {
  const _Locked();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final canBuy =
        Features.paywallEnabled && ServicesScope.of(context).premium != null;
    return BurnerCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        children: [
          const IconBadge(Icons.markunread_mailbox_rounded, size: 56),
          const SizedBox(height: Space.lg),
          Text(
            l.dropmailLockedTitle,
            style: t.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.xs),
          Text(
            l.dropmailLockedBody,
            style: t.bodyMedium?.copyWith(color: c.textMuted),
            textAlign: TextAlign.center,
          ),
          if (canBuy) ...[
            const SizedBox(height: Space.lg),
            GradientButton(
              icon: Icons.workspace_premium_rounded,
              label: l.seePlans,
              onPressed: () => showPaywall(context, reason: 'dropmail'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Item extends StatefulWidget {
  const _Item({super.key, required this.drop, required this.inbox});

  final Drop drop;
  final DropmailInbox inbox;

  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  final _progress = <String, double>{};
  final _saved = <String>{};

  Drop get _drop => widget.drop;

  Future<SavedFile?> _download(DropFile file) async {
    final drops = ServicesScope.of(context).drops;
    widget.inbox.markSeen(_drop);
    setState(() => _progress[file.path] = 0);
    try {
      final bytes = await drops.download(
        file,
        onProgress: (got, total) {
          if (mounted && total > 0) {
            setState(() => _progress[file.path] = got / total);
          }
        },
      );
      final where = await saveDownloadedFile(
        file.name,
        bytes,
        mimeType: file.contentType,
      );
      if (!mounted) return null;
      if (where != null) {
        setState(() => _saved.add(file.path));
        showSaved(context, where);
      }
      return where;
    } catch (e) {
      if (mounted) {
        showMessage(context, describeError(e, context.l10n), error: true);
      }
      return null;
    } finally {
      if (mounted) setState(() => _progress.remove(file.path));
    }
  }

  Future<void> _downloadAll() async {
    SavedFile? last;
    for (final f in _drop.files) {
      if (!_saved.contains(f.path)) last = await _download(f) ?? last;
      if (!mounted) return;
    }
    if (last != null && last.canReveal) revealSavedFile(last);
  }

  Future<void> _remove() async {
    final l = context.l10n;
    try {
      await widget.inbox.remove(_drop);
      if (mounted) showMessage(context, l.dropmailRemoved);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e, l), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final when = DateFormat.MMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_Hm().format(_drop.createdAt.toLocal());
    final device = (_drop.fromDevice ?? '').isEmpty
        ? l.appTitle
        : _drop.fromDevice!;
    final isNew = widget.inbox.isNew(_drop);
    return BurnerCard(
      padding: const EdgeInsets.all(Space.lg),
      borderColor: isNew ? c.accent.withValues(alpha: 0.6) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.devices_rounded, size: 18, color: c.textMuted),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  l.dropmailFrom(device, when),
                  style: t.bodySmall?.copyWith(color: c.textMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isNew)
                StatusPill(label: l.dropmailNew, tone: PillTone.accent),
              IconButton(
                tooltip: l.dropmailRemove,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: _remove,
              ),
            ],
          ),
          if (_drop.text.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            SelectableText(
              _drop.text,
              style: t.bodyMedium,
              maxLines: 8,
              minLines: 1,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(l.copy),
                onPressed: () async {
                  widget.inbox.markSeen(_drop);
                  await Clipboard.setData(ClipboardData(text: _drop.text));
                  if (context.mounted) showMessage(context, l.textCopied);
                },
              ),
            ),
          ],
          for (final f in _drop.files)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(Icons.insert_drive_file_outlined),
              title: Text(f.name, overflow: TextOverflow.ellipsis),
              subtitle: _progress.containsKey(f.path)
                  ? LinearProgressIndicator(
                      value: _progress[f.path]! > 0 ? _progress[f.path] : null,
                    )
                  : Text(formatBytes(f.size)),
              trailing: _saved.contains(f.path)
                  ? Tooltip(
                      message: l.saved,
                      child: SuccessCheck(color: c.success),
                    )
                  : IconButton(
                      tooltip: l.download,
                      icon: const Icon(Icons.download_rounded),
                      onPressed: _progress.containsKey(f.path)
                          ? null
                          : () => _download(f),
                    ),
            ),
          if (_drop.files.length > 1)
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.download_for_offline_rounded),
                label: Text(l.downloadAll),
                onPressed: _progress.isEmpty ? _downloadAll : null,
              ),
            ),
        ],
      ),
    );
  }
}
