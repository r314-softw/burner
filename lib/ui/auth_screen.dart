import 'package:flutter/material.dart';

import '../auth/trial_identity.dart';
import '../config/features.dart';
import 'errors.dart';
import 'services_scope.dart';
import 'splash_screen.dart';
import 'locale_controller.dart';
import 'theme.dart';
import 'widgets/language_menu.dart';
import 'widgets/ui_kit.dart';
import '../telemetry/telemetry.dart';

/// Email + password sign in / sign up.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.upgrade = false});

  /// Opened from a trial to create the account (pops with true when done).
  final bool upgrade;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _signUp = widget.upgrade;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Telemetry.instance.screen('sign_in');
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ServicesScope.of(context).auth;
    try {
      if (_signUp) {
        final fromTrial = auth.isTrial;
        await auth.signUp(_email.text, _password.text);
        Telemetry.instance.event('sign_up', {'method': 'password', 'from_trial': fromTrial});
        if (widget.upgrade && mounted) {
          Navigator.of(context).pop(true);
          return;
        }
      } else {
        await auth.signIn(_email.text, _password.text);
        Telemetry.instance.event('login', {'method': 'password'});
      }
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Google's account picker (or popup / browser), then Firebase.
  Future<void> _google() async {
    final s = ServicesScope.of(context);
    final l = context.l10n;
    setState(() => _error = null);
    final String? token;
    try {
      token = await s.google!.signIn();
    } catch (_) {
      if (mounted) setState(() => _error = l.errGoogleFailed);
      return;
    }
    if (token == null || !mounted) return; // closed the picker
    setState(() => _busy = true);
    try {
      final fromTrial = s.auth.isTrial;
      await s.auth.signInWithGoogle(token, allowNew: Features.signUpEnabled);
      Telemetry.instance.event('login', {'method': 'google', 'from_trial': fromTrial});
      if (widget.upgrade && mounted) {
        Navigator.of(context).pop(true);
        return;
      }
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startTrial() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ServicesScope.of(context).auth.startTrial();
      Telemetry.instance.event('trial_start');
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = context.l10n.resetEnterEmail);
      return;
    }
    try {
      await ServicesScope.of(context).auth.sendPasswordReset(email);
      Telemetry.instance.event('password_reset');
      if (mounted) showMessage(context, context.l10n.resetSent(email));
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.l10n));
    }
  }

  @override
  Widget build(BuildContext context) => AlwaysDark(
    // The ink backdrop is dark in both modes.
    child: Builder(builder: _build),
  );

  Widget _build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;
    final form = _buildForm(context);
    if (!wide) {
      return Container(
        decoration: const BoxDecoration(gradient: BurnerColors.nightGradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Space.xl),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Column(
                        children: [
                          const PopIn(child: _Logo(size: 100)),
                          const SizedBox(height: Space.xl),
                          form,
                        ],
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  top: Space.sm,
                  right: Space.sm,
                  child: LanguageMenuButton(),
                ),
                if (widget.upgrade)
                  const Positioned(top: Space.sm, left: Space.sm, child: CloseButton()),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: BurnerTheme.splashBackground.withAlpha(220),
      body: Row(
        children: [
          const Expanded(flex: 6, child: _BrandPanel()),
          Expanded(
            flex: 4,
            child: SafeArea(
              child: Stack(
                children: [
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(Space.xxl),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: form,
                      ),
                    ),
                  ),
                  const Positioned(
                    top: Space.md,
                    right: Space.md,
                    child: LanguageMenuButton(),
                  ),
                  if (widget.upgrade)
                    const Positioned(top: Space.md, left: Space.md, child: CloseButton()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final l = context.l10n;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: StaggeredColumn(
          children: [
            Row(
              children: [
                Icon(Icons.waving_hand_outlined, size: 24),
                SizedBox(width: Space.sm),
                Text(
                  _signUp ? l.authCreateTitle : l.authWelcomeBack,
                  style: t.headlineMedium,
                  textAlign: TextAlign.left,
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Text(
              _signUp ? l.authSignUpSubtitle : l.authSignInSubtitle,
              style: t.bodyMedium?.copyWith(color: c.textMuted),
              textAlign: TextAlign.left,
            ),
            const SizedBox(height: Space.xxl),
            TextFormField(
              controller: _email,
              style: TextStyle(fontSize: 14),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l.email,
                hintStyle: TextStyle(fontSize: 14),
                constraints: BoxConstraints(maxHeight: 52),
                prefixIcon: const Icon(Icons.alternate_email_rounded, size: 16),
              ),
              validator: (v) =>
                  (v == null || !v.contains('@')) ? l.invalidEmail : null,
            ),
            const SizedBox(height: Space.md),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              style: TextStyle(fontSize: 14),
              autofillHints: [
                _signUp ? AutofillHints.newPassword : AutofillHints.password,
              ],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _busy ? null : _submit(),
              decoration: InputDecoration(
                labelText: l.password,
                constraints: BoxConstraints(maxHeight: 52),
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 16),
                suffixIcon: IconButton(
                  tooltip: _obscure ? l.showPassword : l.hidePassword,
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 16,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) =>
                  (v == null || v.length < 6) ? l.passwordTooShort : null,
            ),
            if (!_signUp)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _resetPassword,
                  child: Text(l.forgotPassword, style: TextStyle(fontSize: 12)),
                ),
              )
            else
              const SizedBox(height: Space.md),
            AnimatedSwitcher(
              duration: Motion.of(context, Motion.fast),
              child: _error == null
                  ? const SizedBox.shrink()
                  : Container(
                      key: ValueKey(_error),
                      margin: const EdgeInsets.only(bottom: Space.md),
                      padding: const EdgeInsets.all(Space.md),
                      decoration: BoxDecoration(
                        color: c.dangerSoft,
                        borderRadius: BorderRadius.circular(Radii.md),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: c.danger,
                            size: 16,
                          ),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Text(
                              _error!,
                              style: t.bodySmall?.copyWith(color: c.text),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            GradientButton(
              label: _signUp ? l.createAccount : l.signIn,
              busy: _busy,
              icon: Icons.login,
              onPressed: _submit,
            ),
            if (ServicesScope.of(context).google != null) ...[
              const SizedBox(height: Space.md),
              OutlinedButton.icon(
                // Never disabled while Google's page is open: on the web a
                // closed popup can't be detected, so tapping again restarts.
                onPressed: _busy ? null : _google,
                icon: const Icon(Icons.account_circle_outlined),
                label: Text(l.continueWithGoogle),
              ),
            ],
            if (Features.trialEnabled && !widget.upgrade) ...[
              const SizedBox(height: Space.md),
              OutlinedButton.icon(
                onPressed: _busy ? null : _startTrial,
                icon: const Icon(Icons.rocket_launch_outlined),
                label: Text(l.tryWithoutAccount),
              ),
              Padding(
                padding: const EdgeInsets.only(top: Space.xs),
                child: Text(
                  l.tryWithoutAccountHint(TrialLimits.maxSends),
                  style: t.bodySmall?.copyWith(color: c.textMuted),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (Features.signUpEnabled && !widget.upgrade)
              Padding(
                padding: const EdgeInsets.only(top: Space.md),
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _signUp = !_signUp;
                          _error = null;
                        }),
                  child: Text(_signUp ? l.haveAccount : l.newHere),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PetecaMark(size: size, color: BurnerTheme.brandMist),
    );
  }
}

/// Left half of the wide sign-in layout: brand, promise, three features.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final l = context.l10n;
    const ink = BurnerTheme.brandMist;
    final muted = BurnerColors.dark.textMuted;
    return Container(
      decoration: const BoxDecoration(gradient: BurnerColors.nightGradient),
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Space.xxxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _Logo(size: 60),
                      const SizedBox(width: Space.md),
                      Text(
                        l.appTitle,
                        style: t.titleLarge?.copyWith(
                          color: BurnerColors.dark.accentStrong,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  FadeSlideIn(
                    rise: 32,
                    child: Text(
                      l.heroTitle,
                      style: t.displaySmall?.copyWith(color: ink, height: 1.15),
                    ),
                  ),
                  const SizedBox(height: Space.lg),
                  FadeSlideIn(
                    index: 1,
                    child: Text(
                      l.heroSubtitle,
                      style: t.titleMedium?.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.xxl),
                  for (final (i, (icon, title, body)) in [
                    (Icons.bolt_rounded, l.featureCodeTitle, l.featureCodeBody),
                    (
                      Icons.bluetooth_searching_rounded,
                      l.featureNearbyTitle,
                      l.featureNearbyBody,
                    ),
                    (
                      Icons.local_fire_department_rounded,
                      l.featureBurnTitle,
                      l.featureBurnBody,
                    ),
                  ].indexed)
                    FadeSlideIn(
                      index: 2 + i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: Space.lg),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: BurnerTheme.brandMist.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(icon, color: ink, size: 20),
                            ),
                            const SizedBox(width: Space.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: t.titleSmall?.copyWith(
                                      color: BurnerTheme.brandMist,
                                    ),
                                  ),
                                  Text(
                                    body,
                                    style: t.bodyMedium?.copyWith(color: muted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
