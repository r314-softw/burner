import 'package:flutter/material.dart';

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
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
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
        await auth.signUp(_email.text, _password.text);
        Telemetry.instance.event('sign_up', {'method': 'password'});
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
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;
    final form = _buildForm(context);
    if (!wide) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF2A1A11),
              BurnerTheme.splashBackground,
              Color(0xFF14100E),
            ],
          ),
        ),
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
            if (Features.signUpEnabled)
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
    return Center(child: BurnerFlame(size: size, gradient: true));
  }
}

/// Left half of the wide sign-in layout: brand, promise, three features.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final l = context.l10n;
    const ink = Color(0xFFF7F1EC);
    const muted = Color(0xFFC9B9AE);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF2A1A11),
            BurnerTheme.splashBackground,
            Color(0xFF14100E),
          ],
        ),
      ),
      child: Stack(
        children: [
          // const Positioned(
          //   right: -120,
          //   bottom: -120,
          //   child: ExcludeSemantics(child: _BreathingFlame()),
          // ),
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
                                color: BurnerTheme.seed.withValues(alpha: 0.18),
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
                                      color: BurnerTheme.flameBottom,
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

/// The large background flame on the sign-in panel: slowly glows and drifts.
class _BreathingFlame extends StatefulWidget {
  const _BreathingFlame();

  @override
  State<_BreathingFlame> createState() => _BreathingFlameState();
}

class _BreathingFlameState extends State<_BreathingFlame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: const BurnerFlame(size: 520),
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_c.value);
        return Opacity(
          opacity: 0.06 + 0.05 * v,
          child: Transform.scale(scale: 0.97 + 0.05 * v, child: child),
        );
      },
    );
  }
}
