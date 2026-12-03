import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/account_service.dart';
import '../support/support_contact.dart';
import '../support/support_service.dart';
import 'errors.dart';
import 'locale_controller.dart';
import 'services_scope.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

/// Help & support: FAQ, "Open a ticket", and the user's tickets.
class HelpPage extends StatefulWidget {
  const HelpPage({super.key, this.contact = SupportContact.fromEnvironment});

  final SupportContact contact;

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const HelpPage()));

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  List<Ticket>? _tickets;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tickets == null) _load();
  }

  Future<void> _load() async {
    final support = ServicesScope.of(context).support;
    if (support == null) return;
    try {
      final tickets = await support.mine();
      if (mounted) setState(() => _tickets = tickets);
    } catch (_) {
      if (mounted) setState(() => _tickets = const []);
    }
  }

  Future<void> _openTicket() async {
    final created = await showTicketSheet(context, contact: widget.contact);
    if (created != null) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final free = TierPolicy.clientFree;
    const mb = 1024 * 1024;
    final faq = [
      (l.faqSendQ, l.faqSendA),
      (l.faqExpiryQ, l.faqExpiryA),
      (l.faqNearbyQ, l.faqNearbyA),
      (l.faqLimitsQ, l.faqLimitsA(free.maxFileBytes ~/ mb, (free.windowBytes ?? 0) ~/ mb)),
      (l.faqDownloadsQ, l.faqDownloadsA),
      (l.faqPrivacyQ, l.faqPrivacyA),
      (l.faqDataQ, l.faqDataA),
    ];
    final tickets = _tickets ?? const <Ticket>[];
    return Scaffold(
      appBar: AppBar(title: Text(l.help)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.xxxl),
        children: [
          ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(l.faqTitle),
                BurnerCard(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Column(
                    children: [
                      for (final (q, a) in faq)
                        ExpansionTile(
                          title: Text(q, style: t.titleSmall),
                          shape: const Border(),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
                          expandedAlignment: Alignment.centerLeft,
                          children: [
                            Text(a, style: t.bodyMedium?.copyWith(color: c.textMuted)),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.xl),
                BurnerCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.supportStillNeed, style: t.titleMedium),
                      const SizedBox(height: Space.xs),
                      Text(l.supportStillNeedBody,
                          style: t.bodyMedium?.copyWith(color: c.textMuted)),
                      const SizedBox(height: Space.lg),
                      FilledButton.icon(
                        onPressed: _openTicket,
                        icon: const Icon(Icons.support_agent_rounded),
                        label: Text(l.ticketOpen),
                      ),
                    ],
                  ),
                ),
                if (tickets.isNotEmpty) ...[
                  const SizedBox(height: Space.xl),
                  SectionLabel(l.ticketsMine),
                  for (final ticket in tickets)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: BurnerCard(
                        padding: const EdgeInsets.all(Space.md),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('#${ticket.reference} · ${ticket.subject}',
                                      style: t.titleSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 2),
                                  Text(categoryLabel(l, ticket.category),
                                      style: t.bodySmall?.copyWith(color: c.textMuted)),
                                ],
                              ),
                            ),
                            StatusPill(
                              label: statusLabel(l, ticket.status),
                              tone: ticket.status == TicketStatus.open
                                  ? PillTone.accent
                                  : PillTone.success,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String categoryLabel(AppLocalizations l, TicketCategory c) => switch (c) {
      TicketCategory.bug => l.ticketCategoryBug,
      TicketCategory.question => l.ticketCategoryQuestion,
      TicketCategory.billing => l.ticketCategoryBilling,
      TicketCategory.other => l.ticketCategoryOther,
    };

String statusLabel(AppLocalizations l, TicketStatus s) => switch (s) {
      TicketStatus.open => l.ticketStatusOpen,
      TicketStatus.answered => l.ticketStatusAnswered,
      TicketStatus.closed => l.ticketStatusClosed,
    };

/// The ticket form; after sending it offers to forward the ticket by email
/// and Telegram. Returns the created ticket, or null if dismissed.
Future<Ticket?> showTicketSheet(BuildContext context, {required SupportContact contact}) {
  return showModalBottomSheet<Ticket>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _TicketSheet(contact: contact),
  );
}

class _TicketSheet extends StatefulWidget {
  const _TicketSheet({required this.contact});

  final SupportContact contact;

  @override
  State<_TicketSheet> createState() => _TicketSheetState();
}

class _TicketSheetState extends State<_TicketSheet> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  TicketCategory _category = TicketCategory.bug;
  bool _sending = false;
  Ticket? _created;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final support = ServicesScope.of(context).support;
    if (support == null) return;
    setState(() => _sending = true);
    try {
      final ticket = await support.create(
        category: _category,
        subject: _subject.text,
        message: _message.text,
      );
      if (mounted) setState(() => _created = ticket);
    } catch (e) {
      if (mounted) showMessage(context, describeError(e, context.l10n), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String get _from => ServicesScope.of(context).auth.user?.email ?? '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final created = _created;
    final contact = widget.contact;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.xl),
          child: created != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: SuccessCheck()),
                    const SizedBox(height: Space.md),
                    Text(l.ticketCreated(created.reference),
                        style: t.titleLarge, textAlign: TextAlign.center),
                    const SizedBox(height: Space.sm),
                    Text(
                      contact.hasEmail || contact.hasTelegram
                          ? l.ticketCreatedBody
                          : l.ticketCreatedNoContact,
                      style: t.bodyMedium?.copyWith(color: c.textMuted),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: Space.lg),
                    if (contact.hasEmail) ...[
                      FilledButton.icon(
                        onPressed: () =>
                            SupportContact.open(contact.emailUri(created, from: _from)),
                        icon: const Icon(Icons.mail_outline_rounded),
                        label: Text(l.ticketByEmail),
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                    if (contact.hasTelegram) ...[
                      OutlinedButton.icon(
                        onPressed: () =>
                            SupportContact.open(contact.telegramUri(created, from: _from)),
                        icon: const Icon(Icons.send_rounded),
                        label: Text(l.ticketByTelegram),
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                    TextButton(
                      onPressed: () => Navigator.pop(context, created),
                      child: Text(l.done),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.ticketOpen, style: t.titleLarge),
                    const SizedBox(height: Space.lg),
                    DropdownButtonFormField<TicketCategory>(
                      initialValue: _category,
                      decoration: InputDecoration(labelText: l.ticketCategory),
                      items: [
                        for (final cat in TicketCategory.values)
                          DropdownMenuItem(value: cat, child: Text(categoryLabel(l, cat))),
                      ],
                      onChanged: _sending ? null : (v) => setState(() => _category = v ?? _category),
                    ),
                    const SizedBox(height: Space.md),
                    TextField(
                      controller: _subject,
                      enabled: !_sending,
                      maxLength: TicketLimits.maxSubject,
                      decoration: InputDecoration(labelText: l.ticketSubject),
                    ),
                    const SizedBox(height: Space.sm),
                    TextField(
                      controller: _message,
                      enabled: !_sending,
                      minLines: 4,
                      maxLines: 10,
                      maxLength: TicketLimits.maxMessage,
                      decoration: InputDecoration(labelText: l.ticketMessage),
                    ),
                    const SizedBox(height: Space.lg),
                    GradientButton(
                      label: l.ticketSend,
                      icon: Icons.send_rounded,
                      busy: _sending,
                      onPressed: _sending ? null : _send,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
