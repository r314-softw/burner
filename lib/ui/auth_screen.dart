import 'package:flutter/material.dart';

import '../config/features.dart';
import 'errors.dart';
import 'services_scope.dart';
import 'splash_screen.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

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
      } else {
        await auth.signIn(_email.text, _password.text);
      }
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter your email first, then tap "Forgot password".');
      return;
    }
    try {
      await ServicesScope.of(context).auth.sendPasswordReset(email);
      if (mounted) showMessage(context, 'Password reset email sent to $email');
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;
    final form = _buildForm(context);
    if (!wide) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    const _Logo(size: 72),
                    const SizedBox(height: Space.xl),
                    form,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          const Expanded(flex: 5, child: _BrandPanel()),
          Expanded(
            flex: 4,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Space.xxl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: form,
                  ),
                ),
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
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_signUp ? 'Create your account' : 'Welcome back',
                style: t.headlineMedium, textAlign: TextAlign.center),
            const SizedBox(height: Space.sm),
            Text(
              _signUp
                  ? 'One account for all your devices.'
                  : 'Sign in to send and receive between your devices.',
              style: t.bodyMedium?.copyWith(color: c.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Space.xxl),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
              validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
            ),
            const SizedBox(height: Space.md),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              autofillHints: [_signUp ? AutofillHints.newPassword : AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _busy ? null : _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
            ),
            if (!_signUp)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _resetPassword,
                  child: const Text('Forgot password?'),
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
                          Icon(Icons.error_outline_rounded, color: c.danger, size: 20),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Text(_error!, style: t.bodySmall?.copyWith(color: c.text)),
                          ),
                        ],
                      ),
                    ),
            ),
            GradientButton(
              label: _signUp ? 'Create account' : 'Sign in',
              busy: _busy,
              onPressed: _submit,
            ),
            if (Features.signUpEnabled) ...[
              const SizedBox(height: Space.md),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _signUp = !_signUp;
                          _error = null;
                        }),
                child: Text(_signUp
                    ? 'Already have an account? Sign in'
                    : 'New here? Create an account'),
              ),
            ],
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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: BurnerTheme.splashBackground,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: BurnerTheme.seed.withValues(alpha: 0.35)),
      ),
      child: Center(child: BurnerFlame(size: size * 0.62)),
    );
  }
}

/// Left half of the wide sign-in layout: brand, promise, three features.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const ink = Color(0xFFF7F1EC);
    const muted = Color(0xFFC9B9AE);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1A11), BurnerTheme.splashBackground, Color(0xFF14100E)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -120,
            bottom: -120,
            child: ExcludeSemantics(
              child: Opacity(
                opacity: 0.08,
                child: const BurnerFlame(size: 520),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Space.xxxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _Logo(size: 44),
                      const SizedBox(width: Space.md),
                      Text('Burner',
                          style: t.titleLarge?.copyWith(color: ink, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'Move files between\nyour devices in seconds.',
                    style: t.displaySmall?.copyWith(color: ink, height: 1.15),
                  ),
                  const SizedBox(height: Space.lg),
                  Text(
                    'Drop a file, get a code. Open it anywhere. '
                    'Then it burns.',
                    style: t.titleMedium?.copyWith(color: muted, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: Space.xxl),
                  for (final (icon, title, body) in const [
                    (Icons.bolt_rounded, 'Code, link or QR', 'Pick it up on any device, no cables.'),
                    (Icons.bluetooth_searching_rounded, 'Nearby',
                        'Find devices around you over Bluetooth, confirm with a code.'),
                    (Icons.local_fire_department_rounded, 'Burns on its own',
                        'Drops expire, and can vanish after the first open.'),
                  ])
                    Padding(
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
                            child: Icon(icon, color: BurnerTheme.flameBottom, size: 20),
                          ),
                          const SizedBox(width: Space.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: t.titleSmall?.copyWith(color: ink)),
                                Text(body, style: t.bodyMedium?.copyWith(color: muted)),
                              ],
                            ),
                          ),
                        ],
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
