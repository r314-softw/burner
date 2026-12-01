import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/drop.dart';
import '../../util/codes.dart';
import '../../util/format.dart';
import '../theme.dart';
import 'ui_kit.dart';

/// Shows a drop's text and files with download buttons. Used by the signed-in
/// Receive page and by the public-link screen.
class DropContentsView extends StatelessWidget {
  const DropContentsView({
    super.key,
    required this.drop,
    required this.justBurned,
    required this.progress,
    required this.saved,
    required this.onDownload,
    required this.onDownloadAll,
    this.burnedMessage =
        'Nobody else can open it. Save what you need before leaving this page.',
    this.showCode = true,
  });

  final Drop drop;
  final bool justBurned;
  final Map<String, double> progress;
  final Set<String> saved;
  final ValueChanged<DropFile> onDownload;
  final VoidCallback onDownloadAll;
  final String burnedMessage;

  /// Public drops have a secret token instead of a code; don't show it.
  final bool showCode;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: showCode
                  ? Text(DropCodes.format(drop.code),
                      style: BurnerTheme.codeStyle(context, size: 22))
                  : Text('Shared with you', style: t.titleLarge),
            ),
            StatusPill(
              label: formatRemaining(drop.expiresAt) == 'expired'
                  ? 'Expired'
                  : 'Expires in ${formatRemaining(drop.expiresAt)}',
              icon: Icons.timer_outlined,
            ),
          ],
        ),
        if (justBurned) ...[
          const SizedBox(height: Space.md),
          FadeSlideIn(
            child: BurnerCard(
              color: c.dangerSoft,
              borderColor: c.danger.withValues(alpha: 0.4),
              padding: const EdgeInsets.all(Space.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.local_fire_department_rounded, color: c.danger),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('This drop is now burned',
                            style: t.titleSmall?.copyWith(color: c.danger)),
                        const SizedBox(height: 2),
                        Text(burnedMessage, style: t.bodySmall?.copyWith(color: c.text)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (drop.hasText) ...[
          const SizedBox(height: Space.md),
          FadeSlideIn(
            index: 1,
            child: BurnerCard(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.sm, Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.notes_rounded, size: 18, color: c.textMuted),
                      const SizedBox(width: Space.sm),
                      Text('Text', style: t.titleSmall),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: drop.text));
                          if (context.mounted) showMessage(context, 'Text copied');
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy'),
                      ),
                    ],
                  ),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 360),
                    padding: const EdgeInsets.all(Space.md),
                    margin: const EdgeInsets.only(right: Space.sm),
                    decoration: BoxDecoration(
                      color: c.surfaceSunken,
                      borderRadius: BorderRadius.circular(Radii.md),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(drop.text, style: t.bodyLarge),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (drop.hasFiles) ...[
          const SizedBox(height: Space.md),
          FadeSlideIn(
            index: 2,
            child: BurnerCard(
              padding: const EdgeInsets.symmetric(vertical: Space.sm),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  '${drop.files.length} file${drop.files.length == 1 ? '' : 's'}',
                                  style: t.titleSmall),
                              Text(formatBytes(drop.totalBytes),
                                  style: t.bodySmall?.copyWith(color: c.textMuted)),
                            ],
                          ),
                        ),
                        if (drop.files.length > 1)
                          FilledButton.icon(
                            onPressed: progress.isEmpty ? onDownloadAll : null,
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text('Download all'),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: Space.lg),
                  for (final f in drop.files)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
                      leading: IconBadge(fileIcon(f.name, f.contentType),
                          size: 40, tone: PillTone.neutral),
                      title: Text(f.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                      subtitle: progress.containsKey(f.path)
                          ? Padding(
                              padding: const EdgeInsets.only(top: Space.sm),
                              child: LinearProgressIndicator(
                                  value: progress[f.path]! > 0 ? progress[f.path] : null),
                            )
                          : Text(formatBytes(f.size),
                              style: t.bodySmall?.copyWith(color: c.textMuted)),
                      trailing: saved.contains(f.path)
                          ? Tooltip(
                              message: 'Saved',
                              child: Icon(Icons.check_circle_rounded, color: c.success),
                            )
                          : IconButton.filledTonal(
                              tooltip: 'Download ${f.name}',
                              icon: const Icon(Icons.download_rounded),
                              onPressed:
                                  progress.containsKey(f.path) ? null : () => onDownload(f),
                            ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
