import 'package:flutter/material.dart';

import '../updates/update_controller.dart';
import 'locale_controller.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

/// "Burner 1.5.0 is ready: Update and restart" bar at the top of the app.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.controller});

  final UpdateController? controller;

  @override
  Widget build(BuildContext context) {
    final updates = controller;
    if (updates == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: updates,
      builder: (context, _) {
        final release = updates.release;
        if (!updates.showBanner || release == null) return const SizedBox.shrink();
        final l = context.l10n;
        final t = Theme.of(context).textTheme;
        final c = BurnerColors.of(context);
        final busy = updates.stage == UpdateStage.downloading ||
            updates.stage == UpdateStage.installing;
        final String text = switch (updates.stage) {
          UpdateStage.downloading =>
            l.updateDownloading(release.version, (updates.progress * 100).round()),
          UpdateStage.installing => l.updateInstalling,
          UpdateStage.failed => l.updateFailed(release.version),
          UpdateStage.ready => l.updateReady(release.version),
          _ => l.updateAvailable(release.version),
        };
        final label = updates.stage == UpdateStage.failed
            ? l.retry
            : updates.stage == UpdateStage.ready
                ? l.updateRestart
                : l.updateNow;
        return Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, 0),
          child: ContentWidth(
            child: BurnerCard(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
              child: Row(
                children: [
                  const IconBadge(Icons.system_update_alt_rounded, size: 32),
                  const SizedBox(width: Space.md),
                  Expanded(child: Text(text, style: t.titleSmall)),
                  if (busy)
                    SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        value: updates.stage == UpdateStage.downloading ? updates.progress : null,
                      ),
                    )
                  else ...[
                    TextButton(
                      onPressed: updates.dismiss,
                      style: TextButton.styleFrom(foregroundColor: c.textMuted),
                      child: Text(l.updateLater),
                    ),
                    FilledButton(
                      onPressed: updates.installNow,
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 36)),
                      child: Text(label),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
