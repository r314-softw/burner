import 'dart:async';

import 'package:flutter/material.dart';

import '../nearby/handshake.dart';
import '../nearby/nearby_controllers.dart';
import '../services/share_intake.dart';
import 'errors.dart';
import 'history_page.dart';
import 'nearby/visibility_card.dart';
import 'receive_page.dart';
import 'send_page.dart';
import 'services_scope.dart';
import 'splash_screen.dart';
import 'theme.dart';

/// Main shell: Send / Receive / My drops.
///
/// Wide windows get a navigation rail with the brand on top; narrow ones get
/// an app bar and a bottom navigation bar. The shell also owns the Nearby
/// receiver, so incoming requests show up whichever tab is open.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialCode});

  final String? initialCode;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _destinations = [
    (icon: Icons.north_east_rounded, selected: Icons.north_east_rounded, label: 'Send'),
    (icon: Icons.south_west_rounded, selected: Icons.south_west_rounded, label: 'Receive'),
    (icon: Icons.history_rounded, selected: Icons.history_rounded, label: 'My drops'),
  ];

  final _historyKey = GlobalKey<HistoryPageState>();

  /// Drop code for the Receive page to open (Nearby delivery).
  final _openCode = ValueNotifier<String?>(null);
  late int _index = widget.initialCode != null ? 1 : 0;
  bool _started = false;
  NearbyReceiver? _receiver;
  ShareIntake? _intake;
  final _subs = <StreamSubscription<Object>>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final s = ServicesScope.of(context);
    // Best-effort: remove this user's expired/burned drops and their files.
    s.drops.cleanup().catchError((_) => 0);

    final receiver = NearbyReceiver(
      radio: s.radio,
      service: s.nearby,
      identity: s.identity,
      describe: describeError,
    );
    _receiver = receiver;
    _subs
      ..add(receiver.newRequests.stream.listen(_onRequest))
      ..add(receiver.deliveries.stream.listen(_onDelivered));

    _intake = s.shareIntake..addListener(_onShared);
    if (s.shareIntake.pending != null) _index = 0;
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _receiver?.dispose();
    _intake?.removeListener(_onShared);
    _openCode.dispose();
    super.dispose();
  }

  void _onShared() {
    if (_intake?.pending != null) _select(0);
  }

  Future<void> _onRequest(Handshake h) async {
    final accept = await showIncomingRequest(context, h);
    if (!mounted || accept == null) return;
    if (accept) {
      await _receiver!.accept(h);
      _select(1);
    } else {
      await _receiver!.decline(h);
    }
  }

  void _onDelivered(String code) {
    _select(1);
    _openCode.value = code;
  }

  void _select(int index) {
    setState(() => _index = index);
    if (index == 2) _historyKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;
    final receiver = _receiver!;
    final pages = IndexedStack(
      index: _index,
      children: [
        SendPage(dropEnabled: _index == 0, ownBeaconId: () => receiver.beaconId),
        ReceivePage(
          initialCode: widget.initialCode,
          receiver: receiver,
          openCode: _openCode,
        ),
        HistoryPage(key: _historyKey),
      ],
    );

    if (wide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _select,
                labelType: NavigationRailLabelType.all,
                minWidth: 88,
                groupAlignment: -0.85,
                leading: const Padding(
                  padding: EdgeInsets.only(top: Space.lg, bottom: Space.xl),
                  child: _BrandMark(compact: true),
                ),
                trailing: const Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: Space.lg),
                      child: _AccountMenu(),
                    ),
                  ),
                ),
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selected),
                      label: Text(d.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: pages),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: Space.lg,
        title: const _BrandMark(),
        actions: const [_AccountMenu(), SizedBox(width: Space.sm)],
      ),
      body: SafeArea(top: false, child: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          for (final d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selected),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

/// Flame + wordmark.
class _BrandMark extends StatelessWidget {
  const _BrandMark({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final mark = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: BurnerTheme.splashBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(child: BurnerFlame(size: 26)),
    );
    if (compact) return Semantics(label: 'Burner', child: mark);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: Space.md),
        Text('Burner', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context) {
    final auth = ServicesScope.of(context).auth;
    final email = auth.user?.email ?? '';
    final c = BurnerColors.of(context);
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      builder: (context, controller, _) => IconButton(
        tooltip: 'Account',
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        icon: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: BurnerColors.emberGradient,
          ),
          child: Text(
            email.isEmpty ? '?' : email[0].toUpperCase(),
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: Color(0xFF1C0F06), fontSize: 15),
          ),
        ),
      ),
      menuChildren: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Signed in as',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: c.textFaint)),
              Text(email, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
        const Divider(),
        MenuItemButton(
          leadingIcon: const Icon(Icons.logout_rounded),
          onPressed: auth.signOut,
          child: const Text('Sign out'),
        ),
      ],
    );
  }
}
