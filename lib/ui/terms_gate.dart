import 'package:flutter/material.dart';

import 'locale_controller.dart';
import '../services/account_service.dart';
import 'errors.dart';
import 'services_scope.dart';
import 'splash_screen.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

/// Shows [child] once the signed-in user has accepted the current terms of
/// use; until then it shows the terms. Without an [AccountService] (tests)
/// the child is always shown.
class TermsGate extends StatefulWidget {
  const TermsGate({super.key, required this.account, required this.child});

  final AccountService? account;
  final Widget child;

  @override
  State<TermsGate> createState() => _TermsGateState();
}

class _TermsGateState extends State<TermsGate> {
  bool _loading = true;
  bool _accepted = false;
  bool _saving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final account = widget.account;
    if (account == null) {
      _loading = false;
      _accepted = true;
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await account.load(refresh: true);
      if (mounted) {
        setState(() {
          _accepted = profile.acceptedTerms;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _accept() async {
    setState(() => _saving = true);
    try {
      final profile = await widget.account!.acceptTerms();
      if (mounted) setState(() => _accepted = profile.acceptedTerms);
    } catch (e) {
      if (mounted)
        showMessage(context, describeError(e, context.l10n), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_accepted) return widget.child;
    if (_loading) return const SplashScreen();
    if (_error != null) {
      return _TermsError(error: _error!, onRetry: _load);
    }
    return TermsScreen(
      saving: _saving,
      onAccept: _accept,
      onDecline: () => ServicesScope.of(context).auth.signOut(),
    );
  }
}

class _TermsError extends StatelessWidget {
  const _TermsError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.termsLoadError, textAlign: TextAlign.center),
              const SizedBox(height: Space.sm),
              Text(describeError(error, l), textAlign: TextAlign.center),
              const SizedBox(height: Space.lg),
              OutlinedButton(onPressed: onRetry, child: Text(l.retry)),
              TextButton(
                onPressed: () => ServicesScope.of(context).auth.signOut(),
                child: Text(l.signOut),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The terms of use with Accept / Decline.
class TermsScreen extends StatelessWidget {
  const TermsScreen({
    super.key,
    required this.saving,
    required this.onAccept,
    required this.onDecline,
  });

  final bool saving;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ContentWidth(
            child: Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(title: l.termsTitle, subtitle: l.termsIntro),
                  const SizedBox(height: Space.md),
                  Expanded(
                    child: BurnerCard(
                      child: Scrollbar(
                        child: SingleChildScrollView(
                          child: Text(l.termsContent, style: t.bodyMedium),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.lg),
                  GradientButton(
                    label: l.termsAccept,
                    icon: Icons.check_rounded,
                    busy: saving,
                    onPressed: saving ? null : onAccept,
                  ),
                  TextButton(
                    onPressed: saving ? null : onDecline,
                    style: TextButton.styleFrom(foregroundColor: c.textMuted),
                    child: Text(l.termsDecline),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
