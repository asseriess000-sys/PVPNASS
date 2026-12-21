import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

class LauncherIconPicker extends StatefulWidget {
  const LauncherIconPicker({super.key});
  @override
  State<LauncherIconPicker> createState() => _LauncherIconPickerState();
}

class _LauncherIconPickerState extends State<LauncherIconPicker> {
  static const _channel = MethodChannel('pvpnass/preferences');
  int? selected;
  bool pending = false;
  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read([int? icon]) async {
    if (pending) return;
    if (icon != null) setState(() => pending = true);
    try {
      final result = await _channel.invokeMethod<int>(
        icon == null ? 'icon' : 'setIcon',
        icon,
      );
      if (mounted && result != null) setState(() => selected = result);
    } on Object {
      if (mounted && icon != null) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted && pending) setState(() => pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = [l.styleIconBase, l.styleIconAurora, l.styleIconMint];
    const colors = [Color(0xffef3158), Color(0xffae90ff), Color(0xff5ae8c1)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.styleIcon, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (index, label) in labels.indexed)
                ChoiceChip(
                  selected: selected == index,
                  showCheckmark: false,
                  avatar: index == 0
                      ? Image.asset('assets/images/logo.png', cacheWidth: 72)
                      : CircleAvatar(
                          backgroundColor: colors[index],
                          child: const Icon(
                            Icons.shield_rounded,
                            color: Colors.black,
                            size: 15,
                          ),
                        ),
                  label: Text(label),
                  onSelected: pending ? null : (_) => _read(index),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(l.styleIconNote, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
