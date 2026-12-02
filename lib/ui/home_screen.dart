import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../desktop/desktop_integration.dart';
import '../nearby/handshake.dart';
import '../nearby/nearby_controllers.dart';
import '../services/share_intake.dart';
import 'errors.dart';
import 'history_page.dart';
import 'locale_controller.dart';
import 'nearby/visibility_card.dart';
import 'receive_page.dart';
import 'send_page.dart';
import 'services_scope.dart';
import 'splash_screen.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

/// Main shell: Send / Receive / My drops.
///
/// Wide windows get a navigation rail with the brand on top; narrow ones get
/// an app bar and a bottom navigation bar. Tabs slide in from the side they
/// were picked on. The shell also owns the Nearby receiver (incoming requests
/// show up whichever tab is open) and, on Ubuntu, the top-bar icon.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialCode});

  final String? initialCode;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _historyKey = GlobalKey<HistoryPageState>();

  /// Drop code for the Receive page to open (Nearby delivery).
  final _openCode = ValueNotifier<String?>(null);
  late int _index = widget.initialCode != null ? 1 : 0;
  bool _started = false;
  NearbyReceiver? _receiver;
  ShareIntake? _intake;
  DesktopIntegration? _desktop;
  final _subs = <StreamSubscription<Object>>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      final s = ServicesScope.of(context);
      // Best-effort: remove this user's expired/burned drops and their files.
      s.drops.cleanup().catchError((_) => 0);

      final receiver = NearbyReceiver(
        radio: s.radio,
        service: s.nearby,
        identity: s.identity,
        describe: (e) =>
            mounted ? describeError(e, context.l10n) : describeError(e),
      );
      _receiver = receiver;
      _subs
        ..add(receiver.newRequests.stream.listen(_onRequest))
        ..add(receiver.deliveries.stream.listen(_onDelivered));
      receiver.addListener(_updateTray);

      _intake = s.shareIntake..addListener(_onShared);
      if (s.shareIntake.pending != null) _index = 0;

      _desktop = s.desktop;
      s.desktop
          .start(
            actions: TrayActions(
              openTab: (tab) => mounted ? _select(tab) : null,
              sendFiles: _pickFilesFromTray,
              toggleVisible: () => receiver.state == VisibilityState.visible
                  ? receiver.stop()
                  : receiver.start(),
            ),
            onCloseRequested: _askCloseBehavior,
          )
          .then((_) => _updateTray());
    }
    // Locale may have changed: relabel the top-bar menu and default name.
    final l = context.l10n;
    final identity = ServicesScope.of(context).identity;
    identity.localizedDefault = switch (identity.platform) {
      'android' => l.deviceDefaultPhone,
      'linux' => l.deviceDefaultComputer,
      'web' => l.deviceDefaultBrowser,
      _ => null,
    };
    _updateTray();
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _receiver?.removeListener(_updateTray);
    _receiver?.dispose();
    _intake?.removeListener(_onShared);
    _openCode.dispose();
    super.dispose();
  }

  void _updateTray() {
    final desktop = _desktop;
    if (desktop == null || !desktop.trayAvailable || !mounted) return;
    final l = context.l10n;
    desktop.updateMenu(
      TrayLabels(
        tooltip: l.appTitle,
        open: l.trayOpen,
        sendFiles: l.traySendFiles,
        receive: l.trayReceive,
        beVisible: l.trayBeVisible,
        startAtLogin: l.trayStartAtLogin,
        quit: l.trayQuit,
      ),
      visibleNearby: _receiver?.state == VisibilityState.visible,
    );
  }

  Future<void> _pickFilesFromTray() async {
    _select(0);
    try {
      final picked = await FilePicker.pickFiles();
      _intake?.offer(SharedPayload(files: [for (final p in picked) p.xFile]));
    } catch (_) {}
  }

  Future<CloseBehavior?> _askCloseBehavior() {
    final l = context.l10n;
    return showDialog<CloseBehavior>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Center(
          child: IconBadge(Icons.space_dashboard_outlined, size: 56),
        ),
        title: Text(l.closeTitle),
        content: Text(l.closeBody),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, CloseBehavior.quit),
            child: Text(l.closeQuit),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, CloseBehavior.hideToTray),
            child: Text(l.closeKeep),
          ),
        ],
      ),
    );
  }

  void _onShared() {
    if (_intake?.pending != null) {
      _select(0);
      _desktop?.showWindow();
    }
  }

  Future<void> _onRequest(Handshake h) async {
    await _desktop?.showWindow();
    if (!mounted) return;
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
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;
    final receiver = _receiver!;
    final destinations = [
      (icon: Icons.send, label: l.navSend),
      (icon: Icons.download_sharp, label: l.navReceive),
      (icon: Icons.history_rounded, label: l.navMyDrops),
    ];
    final pages = AnimatedTabStack(
      index: _index,
      children: [
        SendPage(
          dropEnabled: _index == 0,
          ownBeaconId: () => receiver.beaconId,
        ),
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
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  backgroundColor: Colors.black26,
                  labelType: NavigationRailLabelType.all,
                  minWidth: 65,
                  groupAlignment: -0.85,
                  leading: const Padding(
                    padding: EdgeInsets.only(top: Space.lg, bottom: Space.xl),
                    child: PopIn(child: _BrandMark(compact: true)),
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
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        label: Text(d.label),
                      ),
                  ],
                ),
              ),
              // const VerticalDivider(width: 1),/
              Expanded(child: pages),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: BurnerTheme.splashBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: BurnerTheme.splashBackground.withAlpha(200),
        titleSpacing: Space.lg,
        title: const _BrandMark(),
        actions: const [
          _AccountMenu(),
          SizedBox(width: Space.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(padding: const EdgeInsets.only(top: 40), child: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          for (final d in destinations)
            NavigationDestination(icon: Icon(d.icon), label: d.label),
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
    if (compact) return Semantics(label: context.l10n.appTitle, child: mark);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: Space.md),
        Text(
          context.l10n.appTitle,
          style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final auth = s.auth;
    final email = auth.user?.email ?? '';
    final c = BurnerColors.of(context);
    final l = context.l10n;
    final locale = s.localeController;
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      builder: (context, controller, _) => IconButton(
        tooltip: l.account,
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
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
              fontWeight: FontWeight.w700,
              color: Color(0xFF1C0F06),
              fontSize: 13,
            ),
          ),
        ),
      ),
      menuChildren: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.md,
            Space.lg,
            Space.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.signedInAs,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: c.textFaint),
              ),
              Text(email, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
        const Divider(),
        if (locale != null)
          SubmenuButton(
            leadingIcon: const Icon(Icons.translate_rounded),
            menuChildren: [
              MenuItemButton(
                trailingIcon: locale.locale == null
                    ? const Icon(Icons.check_rounded)
                    : null,
                onPressed: () => locale.set(null),
                child: Text(l.languageSystem),
              ),
              for (final e in LocaleController.choices.entries)
                MenuItemButton(
                  trailingIcon: locale.locale?.languageCode == e.key
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onPressed: () => locale.set(Locale(e.key)),
                  child: Text(e.value),
                ),
            ],
            child: Text(l.language),
          ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.logout_rounded),
          onPressed: auth.signOut,
          child: Text(l.signOut),
        ),
      ],
    );
  }
}
