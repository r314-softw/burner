import 'package:flutter/material.dart';

import 'locale_controller.dart';
import '../services/app_config_service.dart';
import 'splash_screen.dart';
import 'theme.dart';

/// Shows the pause screen instead of [child] while `config/app` says Burner
/// is in maintenance. Re-checks when the app comes back to the foreground.
/// Without a [service] (tests) the child is always shown.
class MaintenanceGate extends StatefulWidget {
  const MaintenanceGate({
    super.key,
    required this.service,
    required this.child,
  });

  final AppConfigService? service;
  final Widget child;

  @override
  State<MaintenanceGate> createState() => _MaintenanceGateState();
}

class _MaintenanceGateState extends State<MaintenanceGate>
    with WidgetsBindingObserver {
  AppStatus _status = AppStatus.running;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final service = widget.service;
    if (service == null) return;
    setState(() => _checking = true);
    final status = await service.fetch();
    if (mounted) {
      setState(() {
        _status = status;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_status.maintenance) return widget.child;
    return MaintenanceScreen(
      message: _status.message,
      checking: _checking,
      onCheckAgain: _check,
    );
  }
}

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({
    super.key,
    required this.message,
    required this.checking,
    required this.onCheckAgain,
  });

  final String message;
  final bool checking;
  final VoidCallback onCheckAgain;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Scaffold(
      body: Center(
        child: ContentWidth(
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BurnerFlame(size: 72),
                const SizedBox(height: Space.lg),
                Text(
                  l.maintenanceTitle,
                  style: t.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Space.sm),
                Text(
                  message.isEmpty ? l.maintenanceBody : message,
                  style: t.bodyMedium?.copyWith(color: c.textMuted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Space.xl),
                OutlinedButton.icon(
                  onPressed: checking ? null : onCheckAgain,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l.maintenanceCheckAgain),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
