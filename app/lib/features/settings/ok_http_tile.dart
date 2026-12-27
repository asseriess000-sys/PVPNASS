import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class OkHttpTile extends ConsumerWidget {
  const OkHttpTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const option = 'subs.okHttp';
    final l = AppLocalizations.of(context);
    final current = ref.watch(optionProvider(option));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHelp(
          title: l.okHttpLabel,
          message: l.tipOkHttp,
          child: GlassSwitch(
            key: const Key(option),
            title: Text(l.okHttpLabel),
            value: current.value == 'on',
            onChanged: !current.hasValue
                ? null
                : (enabled) async {
                    try {
                      await ref
                          .read(appDatabaseProvider)
                          .settingsDao
                          .put(option, enabled ? 'on' : 'off');
                    } on Object {
                      if (context.mounted) {
                        notice(
                          context,
                          l.storageFailed,
                          kind: NoticeKind.error,
                        );
                      }
                    }
                  },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            current.hasError ? l.storageFailed : l.okHttpHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
