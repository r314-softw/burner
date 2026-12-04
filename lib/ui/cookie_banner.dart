import 'package:flutter/material.dart';

import '../telemetry/telemetry.dart';
import 'locale_controller.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

/// The website's cookie choice, over [child] until it's made: essential
/// storage (session, settings) always; analytics and error reports only
/// with consent. The apps don't show it (their switch is in the account
/// menu, like the web's after choosing).
class CookieBanner extends StatelessWidget {
  const CookieBanner({super.key, required this.child, required this.telemetry});

  final Widget child;
  final Telemetry telemetry;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: telemetry,
      builder: (context, _) => Stack(
        children: [
          Positioned.fill(child: child),
          if (telemetry.undecided)
            Positioned(
              left: Space.md,
              right: Space.md,
              bottom: Space.md,
              child: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: FadeSlideIn(child: _Card(telemetry: telemetry)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.telemetry});

  final Telemetry telemetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Semantics(
      container: true,
      label: l.cookieTitle,
      child: Material(
        color: c.surfaceRaised,
        elevation: 8,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: c.borderStrong),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.cookie_outlined, size: 20, color: c.text),
                  const SizedBox(width: Space.sm),
                  Text(l.cookieTitle, style: t.titleSmall),
                ],
              ),
              const SizedBox(height: Space.sm),
              Text(l.cookieBody, style: t.bodyMedium?.copyWith(color: c.textMuted)),
              const SizedBox(height: Space.md),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  // Both choices equally easy (LGPD/GDPR).
                  OutlinedButton(
                    onPressed: () => telemetry.setEnabled(false),
                    child: Text(l.cookieEssential),
                  ),
                  FilledButton(
                    onPressed: () => telemetry.setEnabled(true),
                    child: Text(l.cookieAccept),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
