import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/features.dart';
import '../desktop/desktop_integration.dart';
import '../nearby/incoming_transfer.dart';
import '../nearby/nearby_controllers.dart';
import '../nearby/nearby_inbox.dart';
import '../nearby/nearby_settings.dart';
import '../notifications/app_notifier.dart';
import '../notifications/background_host.dart';
import '../models/drop.dart';
import '../services/account_service.dart';
import '../services/dropmail_inbox.dart';
import '../services/file_revealer.dart';
import '../services/file_saver.dart';
import '../services/share_intake.dart';
import 'errors.dart';
import 'history_page.dart';
import 'locale_controller.dart';
import 'nearby/visibility_card.dart';
import 'receive_page.dart';
import 'send_page.dart';
import 'services_scope.dart';
import 'delete_account_dialog.dart';
import 'dropmail_page.dart';
import 'help_page.dart';
import 'paywall_sheet.dart';
import 'splash_screen.dart';
import 'trial.dart';
import 'update_banner.dart';
import 'theme.dart';
import 'widgets/tier_badge.dart';
import 'widgets/ui_kit.dart';
import '../telemetry/telemetry.dart';

/// Main shell: Send / Receive / My drops.
///
/// Wide windows get a navigation rail with the brand on top; narrow ones get
/// an app bar and a bottom navigation bar. Tabs slide in from the side they
/// were picked on. The shell also owns the Nearby receiver (incoming requests
/// show up whichever tab is open) and, on Ubuntu, the top-bar icon.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialCode, this.initialCheckout});

  final String? initialCode;

  /// An order to wait for (back from the AbacatePay page on the web).
  final String? initialCheckout;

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
  NearbyInbox? _inbox;
  DropmailInbox? _dropmail;
  AccountService? _account;
  AppLifecycleListener? _lifecycle;

  /// Web: visibility paused while the tab is hidden, to resume when shown.
  bool _pausedInBackground = false;
  ShareIntake? _intake;
  DesktopIntegration? _desktop;
  final _subs = <StreamSubscription<Object>>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      Telemetry.instance.screen(_screenNames[_index]);
      final s = ServicesScope.of(context);
      // Best-effort: remove this user's expired/burned drops and their files.
      s.drops.cleanup().catchError((_) => 0);

      final receiver = NearbyReceiver(
        radio: s.radio,
        service: s.nearby,
        identity: s.identity,
        settings: s.nearbySettings,
        pushDeviceId: () => s.push?.deviceId,
        describe: (e) =>
            mounted ? describeError(e, context.l10n) : describeError(e),
      );
      _receiver = receiver;
      receiver.addListener(_updateTray);
      _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
      final now = WidgetsBinding.instance.lifecycleState;
      if (now != null) {
        receiver.setForeground(
          now == AppLifecycleState.resumed || now == AppLifecycleState.inactive,
        );
      }
      _inbox = NearbyInbox(
        receiver: receiver,
        settings: s.nearbySettings ?? NearbySettings(),
        notifier: s.notifier ?? NoNotifier(),
        background: s.background ?? NoBackgroundHost(),
        drops: s.drops,
        save: (name, bytes, mime) =>
            saveDownloadedFile(name, bytes, mimeType: mime),
        l10n: () => context.l10n,
        inForeground: _inForeground,
        showWindow: () async => _desktop?.showWindow(),
        ask: (h) async => mounted ? showIncomingRequest(context, h) : null,
        onReceived: _onReceived,
        pushes: s.push?.requests ?? const Stream.empty(),
        initialPush: s.push?.takeInitial,
      )..start();
      // Plug and play: be ready to receive without opening Receive first.
      // Register for pushed requests first so the beacon names this device.
      // A trial (no account) can't use Nearby: its beacons and requests
      // need an email (firestore.rules).
      final trial = s.auth.isTrial;
      final push = trial ? null : s.push;
      final ready = push == null
          ? Future<void>.value()
          : push.register().catchError((_) {});
      if (!trial && (s.nearbySettings?.stayVisible ?? false)) {
        ready.whenComplete(receiver.start);
      }
      if (trial) s.drops.trialRemaining().catchError((_) => 0);

      s.updates?.start();
      _intake = s.shareIntake..addListener(_onShared);
      if (s.shareIntake.pending != null) _index = 0;

      // Dropmail: on for Premium/dev accounts, following the profile.
      final dropmail = _dropmail =
          DropmailInbox(drops: s.drops, uid: s.auth.user!.uid)
            ..onArrived = _onDropmailArrived
            ..addListener(_onDropmailChanged);
      _account = s.account?..addListener(_syncDropmail);
      _syncDropmail();
      s.account?.load().catchError((_) => const AccountProfile());
      _subs.add(
        (s.notifier ?? NoNotifier()).events.listen((e) {
          if (e.id != 'dropmail' || !mounted) return;
          _desktop?.showWindow();
          _select(3);
        }),
      );
      dropmail.setForeground(true);

      final checkout = widget.initialCheckout;
      if (checkout != null && s.premium != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            showPaywall(context, reason: 'checkout_return', watchOrder: checkout);
          }
        });
      }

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
    _account?.removeListener(_syncDropmail);
    _dropmail?.removeListener(_onDropmailChanged);
    _dropmail?.dispose();
    _inbox?.dispose();
    _receiver?.dispose();
    _intake?.removeListener(_onShared);
    _lifecycle?.dispose();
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

  /// Polls for Nearby requests quickly only while Peteca is on screen (cost:
  /// every check is a billed read; see docs/COSTS.md). A browser tab can't
  /// receive in the background at all, so it stops being visible while hidden.
  /// Turns Dropmail on or off when the plan changes (bought, expired).
  void _syncDropmail() {
    final account = _account;
    final profile = account?.cached;
    if (account == null || profile == null) return;
    _dropmail?.setEnabled(profile.policyAt(account.now).dropmail);
  }

  void _onDropmailChanged() {
    if (!mounted) return;
    // The tab appears with Premium; don't leave the index past the end.
    if (_index == 3 && !_showDropmail) _index = 0;
    setState(() {});
  }

  bool get _showDropmail =>
      Features.paywallEnabled || (_dropmail?.enabled ?? false);

  /// New Dropmail from another device: a notification when Peteca isn't in
  /// front (in front, the tab's badge says it).
  Future<void> _onDropmailArrived(List<Drop> arrived) async {
    if (!mounted || _inForeground()) return;
    final l = context.l10n;
    final from = arrived.first.fromDevice;
    await ServicesScope.of(context).notifier?.show(
      AppNotification(
        id: 'dropmail',
        title: l.notifDropmailTitle(arrived.length),
        body: l.notifDropmailBody((from ?? '').isEmpty ? l.appTitle : from!),
      ),
    );
  }

  void _onLifecycle(AppLifecycleState state) {
    final receiver = _receiver;
    if (receiver == null) return;
    final onScreen =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    receiver.setForeground(onScreen);
    _dropmail?.setForeground(onScreen);
    if (!kIsWeb) return;
    if (!onScreen && receiver.state == VisibilityState.visible) {
      _pausedInBackground = true;
      receiver.stop();
    } else if (onScreen && _pausedInBackground) {
      _pausedInBackground = false;
      receiver.start();
    }
  }

  /// The app is open in front of the user (not minimized, hidden or closed).
  bool _inForeground() =>
      mounted &&
      (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) ==
          AppLifecycleState.resumed;

  /// A nearby transfer arrived and was saved: show where, and open the folder.
  Future<void> _onReceived(ReceivedTransfer transfer) async {
    if (!mounted) return;
    _select(1);
    final l = context.l10n;
    final folder = transfer.revealable;
    if (transfer.files.isNotEmpty) {
      showMessage(
        context,
        '${l.notifReceivedTitle(transfer.from)} · ${l.notifReceivedFiles(transfer.files.length)}',
        actionLabel: folder == null ? null : l.showInFolder,
        onAction: folder == null ? null : () => revealSavedFile(folder),
      );
      if (folder != null) revealSavedFile(folder);
    }
    if (transfer.failed > 0) {
      showMessage(context, l.notifReceivedFailed(transfer.failed), error: true);
    }
    if (transfer.hasText) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.textFrom(transfer.from)),
          content: SingleChildScrollView(child: SelectableText(transfer.text)),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: transfer.text));
                if (context.mounted) showMessage(context, l.textCopied);
              },
              child: Text(l.copy),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.done),
            ),
          ],
        ),
      );
    }
  }

  static const _screenNames = ['send', 'receive', 'my_drops', 'dropmail'];

  void _select(int index) {
    if (index != _index) Telemetry.instance.screen(_screenNames[index]);
    setState(() => _index = index);
    if (index == 2) _historyKey.currentState?.refresh();
    if (index == 3) _dropmail?.refresh();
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
      if (_showDropmail)
        (icon: Icons.markunread_mailbox_outlined, label: l.navDropmail),
    ];
    final unseen = _dropmail?.unseen ?? 0;
    // Dropmail's icon carries the number of items new on this device.
    Widget navIcon(int i, IconData icon) => i == 3 && unseen > 0
        ? Badge(label: Text('$unseen'), child: Icon(icon))
        : Icon(icon);
    final pages = AnimatedTabStack(
      index: _index,
      children: [
        SendPage(
          dropEnabled: _index == 0,
          ownBeaconIds: () => receiver.ownBeaconIds,
          dropmail: _dropmail,
        ),
        ReceivePage(
          initialCode: widget.initialCode,
          receiver: receiver,
          openCode: _openCode,
        ),
        HistoryPage(key: _historyKey),
        if (_showDropmail) DropmailPage(inbox: _dropmail!),
      ],
    );

    final body = Column(
      children: [
        ListenableBuilder(
          listenable: ServicesScope.of(context).auth,
          builder: (context, _) => ServicesScope.of(context).auth.isTrial
              ? const TrialBanner()
              : const SizedBox.shrink(),
        ),
        UpdateBanner(controller: ServicesScope.of(context).updates),
        Expanded(child: pages),
      ],
    );

    if (wide) {
      return Scaffold(
        backgroundColor: BurnerColors.of(context).background,
        body: SafeArea(
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  backgroundColor: BurnerColors.of(context).surface,
                  labelType: NavigationRailLabelType.all,
                  minWidth: 60,
                  selectedIconTheme: IconThemeData(
                    color: BurnerColors.of(context).accentStrong,
                  ),
                  selectedLabelTextStyle: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: BurnerColors.of(context).accentStrong),
                  leading: const Padding(
                    padding: EdgeInsets.only(top: Space.lg, bottom: Space.xl),
                    child: PopIn(child: _BrandMark()),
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
                        icon: navIcon(destinations.indexOf(d), d.icon),
                        label: Text(d.label),
                      ),
                  ],
                ),
              ),
              // const VerticalDivider(width: 1),/
              Expanded(child: body),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: BurnerColors.of(context).background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        titleSpacing: Space.lg,
        actions: const [
          _AccountMenu(),
          SizedBox(width: Space.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        // The app bar floats over the pages: start them below it.
        child: Padding(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + kToolbarHeight,
          ),
          child: body,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        backgroundColor: Colors.transparent,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: navIcon(destinations.indexOf(d), d.icon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

/// The flame at the top of the navigation rail.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.appTitle,
      child: const Center(child: PetecaMark(size: 22)),
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context) {
    final account = ServicesScope.of(context).account;
    if (account == null) return _menu(context, null);
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) => _menu(context, _tierOf(context, account)),
    );
  }

  /// The tier to show, once the profile has loaded (none during a trial).
  Tier? _tierOf(BuildContext context, AccountService account) {
    if (ServicesScope.of(context).auth.isTrial) return null;
    return account.cached?.tierAt(account.now);
  }

  Widget _menu(BuildContext context, Tier? tier) {
    final s = ServicesScope.of(context);
    final auth = s.auth;
    final email = auth.user?.email ?? '';
    final c = BurnerColors.of(context);
    final l = context.l10n;
    final locale = s.localeController;
    final theme = s.themeController;
    final updates = s.updates;
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      builder: (context, controller, _) => IconButton(
        tooltip: tier == null
            ? l.account
            : l.accountWithTier(tierLabel(context, tier)),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: BurnerColors.of(context).accentGradient,
                ),
                child: Text(
                  email.isEmpty ? '?' : email[0].toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: BurnerColors.of(context).onAccent,
                    fontSize: 13,
                  ),
                ),
              ),
              if (tier != null)
                Positioned(
                  bottom: -2,
                  child: ExcludeSemantics(
                    child: TierBadge(tier: tier, compact: true),
                  ),
                ),
            ],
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l.signedInAs,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: c.textFaint),
                  ),
                  if (tier != null) ...[
                    const SizedBox(width: Space.sm),
                    TierBadge(tier: tier),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                auth.isTrial ? l.trialAccount : email,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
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
        if (theme != null)
          SubmenuButton(
            leadingIcon: const Icon(Icons.contrast_rounded),
            menuChildren: [
              for (final (mode, label) in [
                (ThemeMode.system, l.themeSystem),
                (ThemeMode.light, l.themeLight),
                (ThemeMode.dark, l.themeDark),
              ])
                MenuItemButton(
                  trailingIcon: theme.mode == mode
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onPressed: () => theme.set(mode),
                  child: Text(label),
                ),
            ],
            child: Text(l.theme),
          ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.help_outline_rounded),
          onPressed: () => HelpPage.open(context),
          child: Text(l.help),
        ),
        if (Features.paywallEnabled &&
            ServicesScope.of(context).premium != null)
          MenuItemButton(
            leadingIcon: const Icon(Icons.workspace_premium_rounded),
            onPressed: () => showPaywall(context),
            child: Text(l.plans),
          ),
        if (updates != null && updates.supported) ...[
          ListenableBuilder(
            listenable: updates,
            builder: (context, _) => MenuItemButton(
              leadingIcon: const Icon(Icons.system_update_alt_rounded),
              trailingIcon: updates.automatic
                  ? const Icon(Icons.check_rounded)
                  : null,
              closeOnActivate: false,
              onPressed: () => updates.setAutomatic(!updates.automatic),
              child: Text(l.automaticUpdates),
            ),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.refresh_rounded),
            onPressed: updates.checkNow,
            child: Text(l.checkForUpdates),
          ),
        ],
        if (Telemetry.instance.available)
          ListenableBuilder(
            listenable: Telemetry.instance,
            builder: (context, _) => MenuItemButton(
              leadingIcon: const Icon(Icons.insights_rounded),
              trailingIcon: Telemetry.instance.enabled
                  ? const Icon(Icons.check_rounded)
                  : null,
              closeOnActivate: false,
              onPressed: () =>
                  Telemetry.instance.setEnabled(!Telemetry.instance.enabled),
              child: Text(l.shareDiagnostics),
            ),
          ),
        if (auth.isTrial)
          MenuItemButton(
            leadingIcon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: () => openCreateAccount(context, reason: 'menu'),
            child: Text(l.createAccount),
          )
        else
          MenuItemButton(
            leadingIcon: const Icon(Icons.person_remove_outlined),
            onPressed: () => showDeleteAccountDialog(context),
            child: Text(l.deleteAccount),
          ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.logout_rounded),
          onPressed: () async {
            await ServicesScope.of(context).push?.unregister();
            await auth.signOut();
          },
          child: Text(auth.isTrial ? l.trialLeave : l.signOut),
        ),
      ],
    );
  }
}
