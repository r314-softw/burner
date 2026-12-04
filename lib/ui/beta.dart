import 'package:flutter/material.dart';

import 'locale_controller.dart';
import 'splash_screen.dart';
import 'theme.dart';
import 'widgets/language_menu.dart';

/// The "BETA · in development" strip across the top of the web app.
class BetaRibbon extends StatelessWidget {
  const BetaRibbon({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final narrow = MediaQuery.sizeOf(context).width < Breakpoints.wide;
    final c = BurnerColors.of(context);
    return Column(
      children: [
        Semantics(
          container: true,
          liveRegion: false,
          child: Material(
            color: c.accent,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.science_rounded, size: 16, color: c.onAccent),
                    const SizedBox(width: Space.sm),
                    Flexible(
                      child: Text(
                        narrow ? l.betaShort : l.betaRibbon,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: c.onAccent,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// What the public sees on the deployed website during the closed beta
/// (see [WebAccess]).
class ClosedBetaPage extends StatelessWidget {
  const ClosedBetaPage({super.key, this.languageMenu = true});

  /// The language picker (needs [ServicesScope]; off in widget tests).
  final bool languageMenu;

  @override
  Widget build(BuildContext context) =>
      AlwaysDark(child: Builder(builder: _build));

  Widget _build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: BurnerColors.nightGradient),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Space.xl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const PetecaMark(size: 96, color: BurnerTheme.brandMist),
                        const SizedBox(height: Space.xl),
                        Text(
                          l.closedBetaTitle,
                          style: t.headlineMedium?.copyWith(color: c.text),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: Space.md),
                        Text(
                          l.closedBetaBody,
                          style: t.bodyLarge?.copyWith(color: c.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (languageMenu)
                const Positioned(top: Space.sm, right: Space.sm, child: LanguageMenuButton()),
            ],
          ),
        ),
      ),
    );
  }
}
