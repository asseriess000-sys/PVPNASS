import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/routing_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/files/android_documents.dart';
import 'package:pvpnass/data/settings/android_app_list.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_vpn_protection.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

part 'android_app_import.dart';
part 'android_app_protection.dart';

Map<String, String> _labels(AppLocalizations l) => {
  'all': l.androidAll,
  'allow': l.androidOnly,
  'deny': l.androidExcept,
};

class AndroidApps extends ConsumerWidget {
  const AndroidApps({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final mode = ref.watch(optionProvider('android.mode'));
    final ids = ref.watch(optionProvider('android.apps'));
    final current = mode.value ?? 'all';
    final chosen = (ids.value ?? '')
        .split('\n')
        .where((id) => id.isNotEmpty)
        .toSet();
    final ready = mode.hasValue && ids.hasValue;
    return OptionHelp(
      title: l.androidApps,
      message: l.tipAndroidApps,
      child: ListTile(
        leading: const Icon(Icons.apps),
        title: Text(l.androidApps),
        subtitle: mode.hasError || ids.hasError
            ? Text(l.storageFailed)
            : !ready
            ? const LinearProgressIndicator()
            : Text(
                [
                  _labels(l)[current] ?? l.invalidSetting,
                  if (current != 'all') chosen.length.toString(),
                ].join(' · '),
              ),
        trailing: const Icon(Icons.chevron_right),
        onTap: !ready
            ? null
            : () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => _Picker(mode: current, chosen: chosen),
                ),
              ),
      ),
    );
  }
}

class _Picker extends ConsumerStatefulWidget {
  const _Picker({required this.mode, required this.chosen});
  final String mode;
  final Set<String> chosen;
  @override
  ConsumerState<_Picker> createState() => _PickerState();
}

typedef _App = ({
  String id,
  String name,
  bool system,
  Uint8List? icon,
  String search,
});

Future<List<_App>> _installedApps() async {
  final list = await AndroidVpnEngine.channel
      .invokeListMethod<Map<Object?, Object?>>('apps');
  if (list == null) throw const FormatException();
  return list.map((item) {
    final id = item['id']! as String;
    final name = item['name']! as String;
    return (
      id: id,
      name: name,
      system: item['system'] == true,
      icon: item['icon'] as Uint8List?,
      search: '$name $id'.toLowerCase(),
    );
  }).toList();
}

class _PickerState extends ConsumerState<_Picker> {
  late String mode = widget.mode;
  late final Set<String> selected = Set.of(widget.chosen);
  bool system = false;
  bool saving = false;
  bool imported = false;
  final search = TextEditingController();
  // Для режима «Все» Android не нужно читать и сжимать сотни значков.
  late Future<List<_App>> apps = _installedApps();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> importList(List<_App> available) async {
    if (saving || (mode != 'allow' && mode != 'deny')) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final chosen = await showDialog<Set<String>>(
      context: context,
      builder: (_) => _AppImport(
        mode: mode,
        all: available,
        chosen: Set.unmodifiable(selected),
      ),
    );
    if (!mounted || chosen == null) return;
    setState(() {
      imported = true;
      selected
        ..clear()
        ..addAll(chosen);
      search.clear();
    });
  }

  Future<void> save() async {
    if (saving) return;
    if (mode == 'allow' && selected.isEmpty) {
      notice(context, AppLocalizations.of(context).androidEmpty);
      return;
    }
    final db = ref.read(appDatabaseProvider);
    setState(() => saving = true);
    try {
      if (imported && mode != 'all') {
        final actual = await _installedApps();
        if (!mounted) return;
        if (!actual.map((item) => item.id).toSet().containsAll(selected)) {
          setState(() {
            apps = Future.value(actual);
            saving = false;
          });
          return;
        }
      }
      await db.transaction(() async {
        final previous = (await db.settingsDao.get('android.apps') ?? '')
            .split('\n')
            .where((id) => id.isNotEmpty)
            .toSet();
        if ((await db.settingsDao.get('android.mode') ?? 'all') !=
                widget.mode ||
            !setEquals(previous, widget.chosen)) {
          throw const FormatException();
        }
        // Плитка не должна незаметно запустить старый список исключений.
        await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
        await db.settingsDao.put('android.mode', mode);
        await db.settingsDao.put('android.apps', selected.join('\n'));
      });
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } on Object {
      if (!mounted) return;
      setState(() => saving = false);
      notice(
        context,
        AppLocalizations.of(context).storageFailed,
        kind: NoticeKind.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.androidApps)),
      body: GlowBackground(
        child: Material(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: .72),
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: FutureBuilder(
                  future: mode == 'all' ? null : apps,
                  builder: (context, snapshot) => content(l, snapshot),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget content(AppLocalizations l, AsyncSnapshot<List<_App>> snapshot) {
    final labels = _labels(l);
    final filter = mode != 'all';
    final loading = filter && snapshot.connectionState != ConnectionState.done;
    final failed = filter && !loading && !snapshot.hasData;
    final all = snapshot.data ?? const <_App>[];
    final needle = search.text.trim().toLowerCase();
    final visible = all
        .where(
          (item) =>
              (system || !item.system || selected.contains(item.id)) &&
              item.search.contains(needle),
        )
        .toList();
    // Отсутствие приложения в выдаче Android может быть временным.
    // Молча удалять исключения при сохранении небезопасно.
    final missing = filter && !loading && !failed
        ? selected.difference(all.map((e) => e.id).toSet())
        : const <String>{};
    final canSave =
        !saving &&
        !loading &&
        !failed &&
        labels.containsKey(mode) &&
        missing.isEmpty;
    final commit = Padding(
      padding: const EdgeInsets.all(12),
      child: FilledButton(
        key: const Key('save-android-apps'),
        style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
        onPressed: canSave ? save : null,
        child: Text(
          [l.saveAction, if (filter) selected.length.toString()].join(' · '),
        ),
      ),
    );
    final retry = TextButton.icon(
      onPressed: saving
          ? null
          : () => setState(() {
              apps = _installedApps();
            }),
      icon: const Icon(Icons.refresh),
      label: Text(l.refreshAction),
    );
    final controls = Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OptionHelpLabel(
                title: l.androidApps,
                message: l.tipAndroidAppsMode,
              ),
            ),
            if (filter && !loading && !failed)
              IconButton(
                key: const Key('app-list-open'),
                tooltip: l.androidListImport,
                onPressed: canSave ? () => importList(all) : null,
                icon: const Icon(Icons.playlist_add),
              ),
          ],
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: PvSpace.sm,
          children: [
            for (final entry in labels.entries)
              ChoiceChip(
                showCheckmark: false,
                label: Text(entry.value),
                selected: mode == entry.key,
                onSelected: saving
                    ? null
                    : (_) => setState(() {
                        mode = entry.key;
                        if (mode == 'all') search.clear();
                      }),
              ),
          ],
        ),
        const SizedBox(height: PvSpace.sm),
        if (filter)
          Text(
            mode ==
                    'allow' // i18n-ignore mode identifier
                ? l.androidAppsOutsideOthers
                : l.androidAppsOutsideSelected,
            textAlign: TextAlign.center,
          ),
        TextButton.icon(
          key: const Key('android-app-protection'),
          onPressed: saving
              ? null
              : () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  final draft = _AppProtection(
                    mode: mode,
                    packages: filter
                        ? selected.toList(growable: false)
                        : const [],
                  );
                  showDialog<void>(context: context, builder: (_) => draft);
                },
          icon: const Icon(Icons.shield_outlined),
          label: Text(l.androidAppsProtection),
        ),
        if (imported && filter)
          Text(
            mode ==
                    'allow' // i18n-ignore mode identifier
                ? l.androidListAllow
                : l.androidListDeny,
          ),
        if (saving || loading) const LinearProgressIndicator(),
        if (!filter)
          Text(l.networkPrefsHint, textAlign: TextAlign.center)
        else if (failed) ...[
          Text(l.androidAppsUnavailable, textAlign: TextAlign.center),
          retry,
        ] else if (!loading) ...[
          if (missing.isNotEmpty) ...[
            Text(
              l.androidAppsMissing,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            retry,
            for (final id in missing)
              CheckboxListTile(
                value: true,
                title: Text(id),
                onChanged: (_) => setState(() => selected.remove(id)),
              ),
          ],
          TextField(
            controller: search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l.androidSearch,
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      tooltip: MaterialLocalizations.of(context)
                          .clearButtonTooltip,
                      onPressed: () => setState(search.clear),
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          OptionHelp(
            title: l.androidSystem,
            message: l.tipAndroidSystem,
            child: GlassSwitch(
              title: Text(l.androidSystem),
              value: system,
              onChanged: saving ? null : (v) => setState(() => system = v),
            ),
          ),
          if (visible.isEmpty)
            Text(l.androidAppsNoMatches, textAlign: TextAlign.center),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        // Над клавиатурой может остаться место лишь для одной строки.
        final inline =
            box.maxHeight < MediaQuery.textScalerOf(context).scale(136);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(PvSpace.md),
                      child: controls,
                    ),
                  ),
                  if (filter && !loading && !failed)
                    SliverList.builder(
                      itemCount: visible.length,
                      itemBuilder: (_, i) => row(visible[i]),
                    ),
                  if (inline) SliverToBoxAdapter(child: commit),
                ],
              ),
            ),
            if (!inline) commit,
          ],
        );
      },
    );
  }

  Widget row(_App app) {
    const fallback = Icon(Icons.apps);
    final bytes = app.icon;
    return CheckboxListTile(
      key: ValueKey(app.id),
      secondary: bytes == null
          ? fallback
          : Image.memory(
              bytes,
              width: 36,
              height: 36,
              errorBuilder: (_, _, _) => fallback,
            ),
      title: Text(app.name),
      subtitle: Text(app.id),
      value: selected.contains(app.id),
      onChanged: saving
          ? null
          : (v) => setState(() {
              if (v ?? false) {
                selected.add(app.id);
              } else {
                selected.remove(app.id);
              }
            }),
    );
  }
}
