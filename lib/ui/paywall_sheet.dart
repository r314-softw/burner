import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../billing/billing_api.dart';
import '../billing/plans_config.dart';
import '../billing/premium_catalog.dart';
import '../billing/premium_store.dart';
import '../config/features.dart';
import '../services/account_service.dart';
import 'locale_controller.dart';
import 'services_scope.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';
import '../telemetry/telemetry.dart';

/// Opens the Peteca Premium sheet: pick a drop size and a length, pay, and
/// wait for the payment to be confirmed. With [watchOrder] it opens straight
/// into waiting for that order (back from the AbacatePay page on the web).
///
/// Only shown when [Features.paywallEnabled] is on and a [Premium] service
/// is available.
Future<void> showPaywall(
  BuildContext context, {
  String reason = 'menu',
  String? watchOrder,
}) {
  final premium = ServicesScope.of(context).premium;
  if (premium == null) return Future.value();
  Telemetry.instance.event('paywall_view', {'reason': reason});
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => PremiumSheet(premium: premium, watchOrder: watchOrder),
  );
}

/// What the sheet needs: where to buy and how to follow an order.
class Premium {
  Premium({required this.store, required this.orders, required this.plans});

  final PremiumStore store;
  final OrderStatusReader orders;
  final PlansConfig plans;
}

/// "R$ 14,90" in the user's language.
String formatPrice(BuildContext context, double amount, {String currency = 'BRL'}) =>
    NumberFormat.simpleCurrency(
      locale: Localizations.localeOf(context).toLanguageTag(),
      name: currency,
    ).format(amount);

enum _Stage { choose, paying, waiting, done }

class PremiumSheet extends StatefulWidget {
  const PremiumSheet({
    super.key,
    required this.premium,
    this.watchOrder,
    this.pollEvery = const Duration(seconds: 4),
    this.giveUpAfter = const Duration(minutes: 20),
  });

  final Premium premium;
  final String? watchOrder;
  final Duration pollEvery;
  final Duration giveUpAfter;

  @override
  State<PremiumSheet> createState() => _PremiumSheetState();
}

class _PremiumSheetState extends State<PremiumSheet> {
  int _mb = 150;
  int _months = 6;
  _Stage _stage = _Stage.choose;
  String? _order;
  Map<String, String> _storePrices = const {};
  Timer? _poll;
  Timer? _giveUp;
  bool _checking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.premium.store.localizedPrices().then((p) {
      if (mounted && p.isNotEmpty) setState(() => _storePrices = p);
    });
    if (widget.watchOrder != null) _watch(widget.watchOrder!);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Never offer a size below the one already paid for.
    final active = _activeMb;
    if (active != null && _mb < active) _mb = active;
  }

  @override
  void dispose() {
    _poll?.cancel();
    _giveUp?.cancel();
    super.dispose();
  }

  AccountService? get _account => ServicesScope.of(context).account;

  AccountProfile? get _profile => _account?.cached;

  int? get _activeMb {
    final account = _account;
    final profile = account?.cached;
    if (account == null || profile == null || !profile.premiumAt(account.now)) return null;
    return profile.policyAt(account.now).maxDropMb;
  }

  PremiumPlan get _plan => PremiumCatalog.plan(_mb, _months);

  String _price(PremiumPlan plan) =>
      _storePrices[plan.id] ?? formatPrice(context, plan.amount, currency: PremiumCatalog.currency);

  Future<void> _buy() async {
    final plan = _plan;
    setState(() {
      _stage = _Stage.paying;
      _error = null;
    });
    // GA4's recommended event, so it can be a key event (conversion).
    Telemetry.instance.event('begin_checkout', {
      'currency': PremiumCatalog.currency,
      'value': plan.amount,
      'item_id': plan.id,
      'store': widget.premium.store.usesPlay ? 'play' : 'abacatepay',
    });
    try {
      final order = await widget.premium.store.buy(plan);
      if (mounted) _watch(order);
    } on BillingException catch (e) {
      if (!mounted) return;
      final l = context.l10n;
      setState(() {
        _stage = _Stage.choose;
        _error = switch (e.code) {
          'cancelled' => null,
          'testers_only' => l.premiumTestersOnly,
          'store_unavailable' || 'payments_not_configured' => l.premiumUnavailable,
          _ => l.checkoutFailed,
        };
      });
    }
  }

  void _watch(String order) {
    setState(() {
      _order = order;
      _stage = _Stage.waiting;
    });
    _poll?.cancel();
    _poll = Timer.periodic(widget.pollEvery, (_) => _check());
    _giveUp?.cancel();
    _giveUp = Timer(widget.giveUpAfter, () => _poll?.cancel());
    _check();
  }

  Future<void> _check() async {
    final order = _order;
    if (order == null || _checking) return;
    _checking = true;
    try {
      final status = await widget.premium.orders.status(order);
      if (status != 'paid' || !mounted) return;
      _poll?.cancel();
      _giveUp?.cancel();
      await _account?.load(refresh: true);
      Telemetry.instance.event('purchase', {
        'currency': PremiumCatalog.currency,
        'store': widget.premium.store.usesPlay ? 'play' : 'abacatepay',
      });
      if (mounted) setState(() => _stage = _Stage.done);
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AnimatedSwitcher(
            duration: Motion.of(context, Motion.medium),
            child: switch (_stage) {
              _Stage.choose || _Stage.paying => _choose(context),
              _Stage.waiting => _waiting(context),
              _Stage.done => Column(
                  key: const ValueKey('done'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: Space.lg),
                    SuccessCheck(size: 56, color: c.success),
                    const SizedBox(height: Space.lg),
                    Text(l.premiumActivated, style: t.titleLarge, textAlign: TextAlign.center),
                    if (_activeLine(context) case final line?) ...[
                      const SizedBox(height: Space.sm),
                      Text(line, style: t.bodyMedium?.copyWith(color: c.textMuted)),
                    ],
                    const SizedBox(height: Space.xl),
                    GradientButton(label: l.done, onPressed: () => Navigator.of(context).pop()),
                  ],
                ),
            },
          ),
        ),
      ),
    );
  }

  String? _activeLine(BuildContext context) {
    final account = _account;
    final profile = _profile;
    if (account == null || profile == null || !profile.premiumAt(account.now)) return null;
    final until = profile.planUntil;
    final mb = profile.policyAt(account.now).maxDropMb;
    final date = until == null
        ? '∞'
        : DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).format(until);
    return context.l10n.premiumActive(mb, date);
  }

  Widget _choose(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final active = _activeMb;
    final plan = _plan;
    final busy = _stage == _Stage.paying;
    final play = widget.premium.store.usesPlay;
    return Column(
      key: const ValueKey('choose'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: IconBadge(Icons.workspace_premium_rounded, size: 56)),
        const SizedBox(height: Space.lg),
        Text(l.premiumTitle, style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: Space.xs),
        Text(
          l.premiumSubtitle,
          style: t.bodyMedium?.copyWith(color: c.textMuted),
          textAlign: TextAlign.center,
        ),
        if (_activeLine(context) case final line?) ...[
          const SizedBox(height: Space.md),
          Center(child: StatusPill(label: line, tone: PillTone.success, icon: Icons.verified_rounded)),
        ],
        if (widget.premium.plans.env == PaymentEnv.sandbox) ...[
          const SizedBox(height: Space.sm),
          Center(child: StatusPill(label: l.premiumSandbox, tone: PillTone.accent, icon: Icons.science_rounded)),
        ],
        const SizedBox(height: Space.lg),
        for (final f in [
          l.premiumFeatureDrops,
          l.premiumFeatureDropmail,
          l.premiumFeatureDaily,
          play ? l.premiumFeatureOncePlay : l.premiumFeatureOnce,
        ])
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: 18, color: c.success),
                const SizedBox(width: Space.sm),
                Expanded(child: Text(f, style: t.bodyMedium)),
              ],
            ),
          ),
        const SizedBox(height: Space.xl),
        SectionLabel(l.premiumSizeLabel),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            for (final mb in PremiumCatalog.levels)
              ButtonSegment(
                value: mb,
                label: Text('$mb MB'),
                enabled: active == null || mb >= active,
              ),
          ],
          selected: {_mb},
          onSelectionChanged: busy ? null : (s) => setState(() => _mb = s.first),
        ),
        const SizedBox(height: Space.lg),
        SectionLabel(l.premiumDurationLabel),
        for (final months in PremiumCatalog.durations)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: _DurationTile(
              title: months == 12 ? l.premiumYear : l.premiumMonths(months),
              price: _price(PremiumCatalog.plan(_mb, months)),
              perMonth: l.premiumPerMonth(formatPrice(
                context,
                PremiumCatalog.plan(_mb, months).monthlyAmount,
                currency: PremiumCatalog.currency,
              )),
              saving: PremiumCatalog.savingPercent(PremiumCatalog.plan(_mb, months)),
              selected: _months == months,
              onTap: busy ? null : () => setState(() => _months = months),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: Space.sm),
          Text(_error!, style: t.bodySmall?.copyWith(color: c.danger), textAlign: TextAlign.center),
        ],
        const SizedBox(height: Space.md),
        GradientButton(
          icon: Icons.lock_rounded,
          label: l.premiumPay(_price(plan)),
          busy: busy,
          onPressed: _buy,
        ),
        if (active != null) ...[
          const SizedBox(height: Space.sm),
          Text(
            l.premiumExtend,
            style: t.bodySmall?.copyWith(color: c.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: Space.sm),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
      ],
    );
  }

  Widget _waiting(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Column(
      key: const ValueKey('waiting'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.lg),
        const Center(
          child: SizedBox.square(dimension: 40, child: CircularProgressIndicator(strokeWidth: 3)),
        ),
        const SizedBox(height: Space.lg),
        Text(l.premiumWaiting, style: t.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: Space.xs),
        Text(
          l.premiumWaitingHint,
          style: t.bodyMedium?.copyWith(color: c.textMuted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.xl),
        OutlinedButton(onPressed: _check, child: Text(l.premiumCheckAgain)),
        const SizedBox(height: Space.sm),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
      ],
    );
  }
}

class _DurationTile extends StatelessWidget {
  const _DurationTile({
    required this.title,
    required this.price,
    required this.perMonth,
    required this.saving,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String price;
  final String perMonth;
  final int saving;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final l = context.l10n;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.accentSoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: BorderSide(color: selected ? c.accent : c.border, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: selected ? c.accent : c.textFaint,
                  size: 20,
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(title, style: t.titleSmall),
                          if (saving > 0) ...[
                            const SizedBox(width: Space.sm),
                            StatusPill(label: l.premiumSave(saving), tone: PillTone.success),
                          ],
                        ],
                      ),
                      Text(perMonth, style: t.bodySmall?.copyWith(color: c.textMuted)),
                    ],
                  ),
                ),
                Text(price, style: t.titleMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
