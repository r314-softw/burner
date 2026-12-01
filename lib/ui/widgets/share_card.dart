import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/drop.dart';
import '../../util/format.dart';
import '../services_scope.dart';
import '../theme.dart';
import 'ui_kit.dart';

/// Shows a drop's code (or public link), copy actions and a QR code so
/// another device can pick it up.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.drop, this.trailing});

  final Drop drop;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final link = ServicesScope.of(context).linkFor(drop);

    final pills = Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        StatusPill(
          label: 'Expires in ${formatRemaining(drop.expiresAt)}',
          tone: PillTone.accent,
          icon: Icons.timer_outlined,
        ),
        if (drop.isPublic)
          const StatusPill(label: 'Public link', icon: Icons.public_rounded)
        else if (drop.burnAfterRead)
          const StatusPill(label: 'Burns after first open', icon: Icons.local_fire_department_outlined),
      ],
    );

    final actions = Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        if (!drop.isPublic)
          FilledButton.icon(
            onPressed: () => _copy(context, drop.code, 'Code copied'),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy code'),
          ),
        if (link != null)
          (drop.isPublic ? FilledButton.icon : OutlinedButton.icon)(
            onPressed: () => _copy(context, link, 'Link copied'),
            icon: const Icon(Icons.link_rounded, size: 18),
            label: const Text('Copy link'),
          ),
        ?trailing,
      ],
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.check_circle_rounded, size: 20, color: c.success),
            const SizedBox(width: Space.sm),
            Text(drop.isPublic ? 'Public link ready' : 'Drop ready',
                style: t.titleMedium),
          ],
        ),
        const SizedBox(height: Space.lg),
        if (drop.isPublic)
          link == null
              ? Text('Set BURNER_WEB_URL to create public links.',
                  style: t.bodyMedium?.copyWith(color: c.danger))
              : Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(Space.md),
                  decoration: BoxDecoration(
                    color: c.surfaceSunken,
                    borderRadius: BorderRadius.circular(Radii.md),
                    border: Border.all(color: c.border),
                  ),
                  child: SelectableText(
                    link,
                    maxLines: 3,
                    style: t.bodySmall?.copyWith(fontFamily: BurnerTheme.monoFamily),
                  ),
                )
        else
          CodeTiles(code: drop.code),
        const SizedBox(height: Space.lg),
        pills,
        if (drop.isPublic) ...[
          const SizedBox(height: Space.sm),
          Text('Anyone with the link can open it once, no sign-in needed.',
              style: t.bodySmall?.copyWith(color: c.textMuted)),
        ],
        const SizedBox(height: Space.lg),
        actions,
      ],
    );

    final qrData = link ?? (drop.isPublic ? null : drop.code);
    final qr = qrData == null ? null : _qr(qrData);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.lg),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.accentSoft, c.surface],
        ),
        border: Border.all(color: c.accent.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.all(Space.xl),
      child: LayoutBuilder(builder: (context, constraints) {
        if (qr == null) return details;
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [details, const SizedBox(height: Space.xl), Center(child: qr)],
          );
        }
        return Row(
          children: [
            Expanded(child: details),
            const SizedBox(width: Space.xl),
            qr,
          ],
        );
      }),
    );
  }

  static Widget _qr(String data) => Semantics(
        label: 'QR code for this drop',
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          child: QrImageView(
            data: data,
            size: 156,
            padding: EdgeInsets.zero,
            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF1F1915)),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.circle,
              color: Color(0xFF1F1915),
            ),
          ),
        ),
      );

  static Future<void> _copy(BuildContext context, String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) showMessage(context, message);
  }
}

/// Opens a dialog with the [ShareCard] for [drop].
Future<void> showShareDialog(BuildContext context, Drop drop) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(Space.lg),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Material(
          color: BurnerColors.of(context).surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          child: ShareCard(
            drop: drop,
            trailing: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ),
        ),
      ),
    ),
  );
}
