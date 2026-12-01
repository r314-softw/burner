import 'package:flutter/material.dart';

import '../models/drop.dart';
import '../util/codes.dart';
import '../util/format.dart';
import 'errors.dart';
import 'services_scope.dart';
import 'locale_controller.dart';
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
      if (mounted) setState(() => _error = describeError(e, context.l10n));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(Drop drop) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(drop.isPublic
            ? context.l10n.deletePublicTitle
            : context.l10n.deleteDropTitle(DropCodes.format(drop.code))),
        content: Text(context.l10n.deleteBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancel)),
          FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BurnerColors.of(context).danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.delete)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ServicesScope.of(context).drops.delete(drop);
      if (!mounted) return;
      setState(() => _drops?.remove(drop));
      showMessage(context, context.l10n.dropDeleted);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e, context.l10n), error: true);
    }
  }

  Future<void> _cleanup() async {
    try {
      final removed = await ServicesScope.of(context).drops.cleanup();
      if (!mounted) return;
      showMessage(context,
          removed == 0 ? context.l10n.nothingToClean : context.l10n.removedOld(removed));
      await refresh();
    } catch (e) {
      if (mounted) showMessage(context, describeError(e, context.l10n), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final drops = _drops;
    final l = context.l10n;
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
            child: StaggeredColumn(
              children: [
                PageHeader(
                  title: l.historyTitle,
                  subtitle: l.historySubtitle,
                  trailing: IconButton(
                    tooltip: l.refresh,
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
                        TextButton(onPressed: refresh, child: Text(l.retry)),
                      ],
                    ),
                  )
                else if (drops == null || drops.isEmpty)
                  BurnerCard(
                    child: EmptyState(
                      icon: Icons.local_fire_department_outlined,
                      title: l.noDropsTitle,
                      message: l.noDropsBody,
                    ),
                  )
                else ...[
                  if (active.isNotEmpty) ...[
                    SectionLabel(l.activeSection(active.length)),
                    list(active, 0),
                    const SizedBox(height: Space.lg),
                  ],
                  if (past.isNotEmpty) ...[
                    SectionLabel(
                      l.pastSection(past.length),
                      trailing: inactive > 0
                          ? TextButton.icon(
                              onPressed: _cleanup,
                              icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                              label: Text(l.cleanUp),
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
    final l = context.l10n;
    String count(int n) => '$n';
    final items = [
      (l.statSent, usage.dropsCreated, count, Icons.north_east_rounded),
      (l.statUploaded, usage.bytesUploaded, formatBytes, Icons.cloud_upload_outlined),
      (l.statReceived, usage.dropsReceived, count, Icons.south_west_rounded),
      (l.statDownloaded, usage.bytesDownloaded, formatBytes, Icons.cloud_download_outlined),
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
          for (final (i, (label, value, format, icon)) in items.indexed)
            SizedBox(
              width: width,
              child: PopIn(
                delay: Duration(milliseconds: 80 * i),
                child: BurnerCard(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(icon, size: 36),
                    const SizedBox(height: Space.md),
                    CountUp(value: value, format: format, style: t.headlineSmall),
                    Text(label, style: t.bodySmall?.copyWith(color: c.textMuted)),
                  ],
                ),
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
    final l = context.l10n;
    final contents = [
      if (drop.hasFiles) l.filesSummary(drop.files.length, formatBytes(drop.totalBytes)),
      if (drop.hasText) l.contentText,
    ].join(' + ');
    final (statusLabel, tone) = drop.burned
        ? (l.statusBurned, PillTone.danger)
        : drop.isExpired()
            ? (l.expired, PillTone.neutral)
            : (l.timeLeft(formatRemaining(drop.expiresAt)), PillTone.success);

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
                    Text(l.publicLink, style: t.titleMedium)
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
                          label: l.openedTimes(drop.downloads), icon: Icons.visibility_outlined),
                      if (drop.burnAfterRead && !drop.burned)
                        StatusPill(
                            label: l.burnOnOpen, icon: Icons.local_fire_department_outlined),
                    ],
                  ),
                ],
              ),
            ),
            if (live)
              IconButton(
                tooltip: drop.isPublic ? l.showLink : l.showCode,
                icon: const Icon(Icons.qr_code_2_rounded),
                onPressed: onShare,
              ),
            IconButton(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
