import 'package:flutter/material.dart';

import '../models/drop.dart';
import '../util/codes.dart';
import '../util/format.dart';
import 'errors.dart';
import 'services_scope.dart';
import 'theme.dart';
import 'widgets/share_card.dart';
import 'widgets/ui_kit.dart';

/// The user's own drops and usage counters.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => HistoryPageState();
}

class HistoryPageState extends State<HistoryPage> {
  List<Drop>? _drops;
  UsageStats? _usage;
  String? _error;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_drops == null && !_loading) refresh();
  }

  Future<void> refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final drops = ServicesScope.of(context).drops;
    try {
      final results = await Future.wait([drops.myDrops(), drops.usage()]);
      if (!mounted) return;
      setState(() {
        _drops = results[0] as List<Drop>;
        _usage = results[1] as UsageStats;
      });
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(Drop drop) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(drop.isPublic
            ? 'Delete this public link?'
            : 'Delete ${DropCodes.format(drop.code)}?'),
        content: const Text(
            'The code stops working and its files are deleted. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BurnerColors.of(context).danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ServicesScope.of(context).drops.delete(drop);
      if (!mounted) return;
      setState(() => _drops?.remove(drop));
      showMessage(context, 'Drop deleted');
    } catch (e) {
      if (mounted) showMessage(context, describeError(e), error: true);
    }
  }

  Future<void> _cleanup() async {
    try {
      final removed = await ServicesScope.of(context).drops.cleanup();
      if (!mounted) return;
      showMessage(context,
          removed == 0 ? 'Nothing to clean up' : 'Removed $removed old drop(s)');
      await refresh();
    } catch (e) {
      if (mounted) showMessage(context, describeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final drops = _drops;
    final inactive = drops?.where((d) => !d.isActive()).length ?? 0;
    final active = drops?.where((d) => d.isActive()).toList() ?? const <Drop>[];
    final past = drops?.where((d) => !d.isActive()).toList() ?? const <Drop>[];

    Widget list(List<Drop> items, int offset) => Column(
          children: [
            for (final (i, d) in items.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: FadeSlideIn(
                  index: offset + i,
                  child: _DropTile(
                    drop: d,
                    onShare: () => showShareDialog(context, d),
                    onDelete: () => _delete(d),
                  ),
                ),
              ),
          ],
        );

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.xxxl),
        children: [
          ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeader(
                  title: 'My drops',
                  subtitle: 'Everything you sent, and how it was used.',
                  trailing: IconButton(
                    tooltip: 'Refresh',
                    onPressed: _loading ? null : refresh,
                    icon: _loading
                        ? const SizedBox.square(
                            dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.refresh_rounded),
                  ),
                ),
                if (_usage != null) ...[
                  _UsageGrid(usage: _usage!),
                  const SizedBox(height: Space.xl),
                ],
                if (_loading && drops == null)
                  const Padding(
                    padding: EdgeInsets.all(Space.xxxl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  BurnerCard(
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, color: c.danger),
                        const SizedBox(width: Space.md),
                        Expanded(child: Text(_error!, style: t.bodyMedium)),
                        TextButton(onPressed: refresh, child: const Text('Retry')),
                      ],
                    ),
                  )
                else if (drops == null || drops.isEmpty)
                  const BurnerCard(
                    child: EmptyState(
                      icon: Icons.local_fire_department_outlined,
                      title: 'No drops yet',
                      message: 'Files and notes you send show up here until they expire.',
                    ),
                  )
                else ...[
                  if (active.isNotEmpty) ...[
                    SectionLabel('Active · ${active.length}'),
                    list(active, 0),
                    const SizedBox(height: Space.lg),
                  ],
                  if (past.isNotEmpty) ...[
                    SectionLabel(
                      'Expired or burned · ${past.length}',
                      trailing: inactive > 0
                          ? TextButton.icon(
                              onPressed: _cleanup,
                              icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                              label: const Text('Clean up'),
                            )
                          : null,
                    ),
                    list(past, active.length),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UsageGrid extends StatelessWidget {
  const _UsageGrid({required this.usage});

  final UsageStats usage;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Sent', '${usage.dropsCreated}', Icons.north_east_rounded),
      ('Uploaded', formatBytes(usage.bytesUploaded), Icons.cloud_upload_outlined),
      ('Received', '${usage.dropsReceived}', Icons.south_west_rounded),
      ('Downloaded', formatBytes(usage.bytesDownloaded), Icons.cloud_download_outlined),
    ];
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth < 520 ? 2 : 4;
      final width = (constraints.maxWidth - (columns - 1) * Space.md) / columns;
      return Wrap(
        spacing: Space.md,
        runSpacing: Space.md,
        children: [
          for (final (label, value, icon) in items)
            SizedBox(
              width: width,
              child: BurnerCard(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(icon, size: 36),
                    const SizedBox(height: Space.md),
                    Text(value, style: t.headlineSmall),
                    Text(label, style: t.bodySmall?.copyWith(color: c.textMuted)),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _DropTile extends StatelessWidget {
  const _DropTile({required this.drop, required this.onShare, required this.onDelete});

  final Drop drop;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final live = drop.isActive();
    final contents = [
      if (drop.hasFiles)
        '${drop.files.length} file${drop.files.length == 1 ? '' : 's'} · ${formatBytes(drop.totalBytes)}',
      if (drop.hasText) 'text',
    ].join(' + ');
    final (statusLabel, tone) = drop.burned
        ? ('Burned', PillTone.danger)
        : drop.isExpired()
            ? ('Expired', PillTone.neutral)
            : ('${formatRemaining(drop.expiresAt)} left', PillTone.success);

    return Opacity(
      opacity: live ? 1 : 0.7,
      child: BurnerCard(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.sm, Space.md),
        onTap: live ? onShare : null,
        child: Row(
          children: [
            IconBadge(
              drop.isPublic
                  ? Icons.public_rounded
                  : drop.hasFiles
                      ? fileIcon(drop.files.first.name, drop.files.first.contentType)
                      : Icons.notes_rounded,
              tone: live ? PillTone.accent : PillTone.neutral,
            ),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (drop.isPublic)
                    Text('Public link', style: t.titleMedium)
                  else
                    Text(DropCodes.format(drop.code),
                        style: BurnerTheme.codeStyle(context, size: 17).copyWith(
                            color: live ? null : c.textMuted)),
                  const SizedBox(height: 2),
                  Text(contents,
                      style: t.bodySmall?.copyWith(color: c.textMuted),
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.xs,
                    runSpacing: Space.xs,
                    children: [
                      StatusPill(label: statusLabel, tone: tone),
                      StatusPill(
                          label: 'Opened ${drop.downloads}×', icon: Icons.visibility_outlined),
                      if (drop.burnAfterRead && !drop.burned)
                        const StatusPill(
                            label: 'Burn on open', icon: Icons.local_fire_department_outlined),
                    ],
                  ),
                ],
              ),
            ),
            if (live)
              IconButton(
                tooltip: drop.isPublic ? 'Show link' : 'Show code',
                icon: const Icon(Icons.qr_code_2_rounded),
                onPressed: onShare,
              ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
