import 'package:flutter/material.dart';

import '../locale_controller.dart';
import '../services_scope.dart';

/// Language picker: System default, English, Español, Português.
/// Language names are shown in their own language.
class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final controller = ServicesScope.of(context).localeController;
    if (controller == null) return const SizedBox.shrink();
    final l = context.l10n;
    final current = controller.locale?.languageCode;
    return PopupMenuButton<String>(
      tooltip: l.language,
      icon: Icon(Icons.translate_rounded, color: color),
      onSelected: (code) => controller.set(code == 'system' ? null : Locale(code)),
      itemBuilder: (context) => [
        CheckedPopupMenuItem(value: 'system', checked: current == null, child: Text(l.languageSystem)),
        const PopupMenuDivider(),
        for (final e in LocaleController.choices.entries)
          CheckedPopupMenuItem(value: e.key, checked: current == e.key, child: Text(e.value)),
      ],
    );
  }
}
