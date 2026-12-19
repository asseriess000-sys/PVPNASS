import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class AndroidApps extends ConsumerWidget {
  const AndroidApps({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final mode = ref.watch(optionProvider('android.mode')).value ?? 'all';
    final ids = ref.watch(optionProvider('android.apps')).value ?? '';
    final chosen = ids.split('\n').where((id) => id.isNotEmpty).toSet();
    final labels = {
      'all': l.androidAll,
      'allow': l.androidOnly,
      'deny': l.androidExcept,
    };
    return ListTile(
      leading: const Icon(Icons.apps),
      title: Text(l.androidApps),
      subtitle: Text(
        [
          labels[mode]!,
          if (mode != 'all') chosen.length.toString(),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final next = await Navigator.of(context).push<(String, Set<String>)>(
          MaterialPageRoute(
            builder: (_) => _Picker(mode: mode, chosen: chosen, labels: labels),
          ),
        );
        if (next == null || !context.mounted) return;
        final db = ref.read(appDatabaseProvider);
        // Плитка не должна незаметно запустить старый список исключений.
        await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
        await db.transaction(() async {
          await db.settingsDao.put('android.mode', next.$1);
          await db.settingsDao.put('android.apps', next.$2.join('\n'));
        });
      },
    );
  }
}

class _Picker extends StatefulWidget {
  const _Picker({
    required this.mode,
    required this.chosen,
    required this.labels,
  });
  final String mode;
  final Set<String> chosen;
  final Map<String, String> labels;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late String mode = widget.mode;
  late final Set<String> selected = widget.chosen;
  bool system = false;
  String search = '';
  final Future<List<Map<Object?, Object?>>?> apps = AndroidVpnEngine.channel
      .invokeListMethod<Map<Object?, Object?>>('apps');
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.androidApps)),
      body: SafeArea(
        child: FutureBuilder(
          future: apps,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = snapshot.data;
            if (all == null) return Center(child: Text(l.storageFailed));
            final visible = all
                .where(
                  (item) =>
                      (system ||
                          item['system'] != true ||
                          selected.contains(item['id'])) &&
                      [
                        item['name'],
                        item['id'],
                      ].join(' ').toLowerCase().contains(search),
                )
                .toList();
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 6,
                    children: [
                      for (final entry in widget.labels.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: mode == entry.key,
                          onSelected: (_) => setState(() => mode = entry.key),
                        ),
                    ],
                  ),
                ),
                if (mode != 'all') ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: l.androidSearch,
                      ),
                      onChanged: (s) =>
                          setState(() => search = s.trim().toLowerCase()),
                    ),
                  ),
                  SwitchListTile(
                    title: Text(l.androidSystem),
                    value: system,
                    onChanged: (v) => setState(() => system = v),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (_, i) {
                        final item = visible[i];
                        final id = item['id']! as String;
                        final name = item['name']! as String;
                        return CheckboxListTile(
                          secondary: Image.memory(
                            item['icon']! as Uint8List,
                            width: 36,
                            height: 36,
                          ),
                          title: Text(name),
                          subtitle: Text(id, overflow: TextOverflow.ellipsis),
                          value: selected.contains(id),
                          onChanged: (v) => setState(() {
                            if (v ?? false) {
                              selected.add(id);
                            } else {
                              selected.remove(id);
                            }
                          }),
                        );
                      },
                    ),
                  ),
                ] else
                  Expanded(
                    child: Center(
                      child: Text(
                        l.networkPrefsHint,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    child: Text(
                      [
                        l.saveAction,
                        if (mode != 'all') selected.length.toString(),
                      ].join(' · '),
                    ),
                    onPressed: () {
                      final installed = all.map((a) => a['id']).toSet();
                      selected.removeWhere((id) => !installed.contains(id));
                      if (mode == 'allow' && selected.isEmpty) {
                        notice(context, l.androidEmpty);
                        return;
                      }
                      Navigator.pop(context, (mode, selected));
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
