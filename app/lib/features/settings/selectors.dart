import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/app/routing_refresh.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/android_dns.dart';
import 'package:pvpnass/data/settings/provider_options.dart';
import 'package:pvpnass/data/settings/routing_bindings.dart';
import 'package:pvpnass/data/settings/routing_import.dart';
import 'package:pvpnass/data/settings/routing_source.dart';
import 'package:pvpnass/data/settings/site_selector_profiles.dart';
import 'package:pvpnass/data/settings/site_selectors.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/config/site_selector.dart';
import 'package:pvpnass/domain/config/xray_config_options.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/common/option_help.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/home/server_name.dart';
import 'package:pvpnass/features/settings/geo_data_screen.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

part 'routing_import_screen.dart';
part 'routing_source_controls.dart';
part 'site_selector_profiles.dart';

/// Ссылка открывает только предварительную проверку, в том числе для onadd.
Future<void> openRoutingImport(
  BuildContext context, {
  String? initial,
  Future<bool> Function()? stillCurrent,
}) async {
  final applied = await _launchRoutingImport(
    context,
    initial: initial,
    stillCurrent: stillCurrent,
  );
  if (applied != null && context.mounted) {
    final l = AppLocalizations.of(context);
    notice(
      context,
      applied ? l.selApplied : l.selSetSaved,
      kind: NoticeKind.success,
    );
  }
}

Future<bool?> _launchRoutingImport(
  BuildContext context, {
  String? initial,
  Future<bool> Function()? stillCurrent,
}) => Navigator.push<bool>(
  context,
  MaterialPageRoute(
    builder: (_) =>
        RoutingImportScreen(initial: initial, stillCurrent: stillCurrent),
  ),
);

class _RuleSurface extends StatelessWidget {
  const _RuleSurface({required this.child, this.highlight = false});
  final Widget child;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Frost(radius: 20, highlight: highlight, child: child),
  );
}

String _actionLabel(AppLocalizations l, SelectorAction action) =>
    switch (action) {
      SelectorAction.primary => l.selPrimary,
      SelectorAction.direct => l.selDirect,
      SelectorAction.block => l.selBlock,
      SelectorAction.server => l.selServer,
    };

void openSelectors(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SelectorScreen()));

class SelectorScreen extends ConsumerStatefulWidget {
  const SelectorScreen({super.key});
  @override
  ConsumerState<SelectorScreen> createState() => _SelectorState();
}

class _SelectorState extends ConsumerState<SelectorScreen> {
  final address = TextEditingController();
  String? result;
  bool saving = false;
  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  Future<void> save(List<SiteSelector> groups) async {
    if (saving) return;
    setState(() {
      saving = true;
      result = null;
    });
    final db = ref.read(appDatabaseProvider);
    try {
      if (Platform.isAndroid) {
        await AndroidVpnEngine.channel.invokeMethod<void>('clearProfile');
      }
      await db.settingsDao.put(SiteSelector.key, SiteSelector.encode(groups));
    } on Object {
      if (mounted) {
        notice(
          context,
          AppLocalizations.of(context).storageFailed,
          kind: NoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final raw = ref.watch(optionProvider(SiteSelector.key));
    final paused =
        ref.watch(optionProvider(SelectorPolicies.enabledKey)).value == 'off';
    final direct =
        ref.watch(optionProvider(SelectorPolicies.directKey)).value == 'on';
    final rows = ref.watch(serverListProvider).value ?? const <ServerNodeRow>[];
    final id = ref.watch(selectedServerProvider).value;
    final primary = rows.where((r) => r.id == id).firstOrNull;
    final subscription = primary?.subscriptionId;
    final own = subscription == null
        ? const <String, String>{}
        : ref.watch(subscriptionChoicesProvider(subscription));
    final selectedProfile = own[ProviderOptions.profile];
    final routing = own[SelectorPolicies.enabledKey];
    final sourcePaused = routing == null ? paused : routing == 'off';
    final provider =
        ref.watch(optionProvider('vpn.useProfileRules')).value != 'off' &&
        primary != null &&
        (primary.providerJson != null ||
            primary.rawSource.trimLeft().startsWith('{'));
    final servers = {
      for (final row in rows)
        if (selectorEndpoint(row) != null) row.id: row,
    };
    String destination(SiteSelector group) =>
        group.action == SelectorAction.server
        ? servers[group.target]?.name ?? l.selMissing
        : _actionLabel(l, group.action);
    List<SiteSelector> groups;
    try {
      groups = SiteSelector.decode(raw.value);
    } on FormatException {
      return Scaffold(
        appBar: AppBar(title: Text(l.selTitle)),
        body: Center(
          child: FilledButton(
            onPressed: () async {
              if (await confirmRemoval(context, l.selTitle)) await save([]);
            },
            child: Text(l.resetValue),
          ),
        ),
      );
    }
    Future<void> edit([int? i]) async {
      final next = await Navigator.push<SiteSelector>(
        context,
        MaterialPageRoute(
          builder: (_) => _Editor(servers, i == null ? null : groups[i]),
        ),
      );
      if (next == null || !mounted) return;
      if (i == null) {
        groups.add(next);
      } else {
        groups[i] = next;
      }
      await save(groups);
    }

    void check() {
      var text = direct && !paused && !provider
          ? l.routingDefaultDirect
          : l.selNone;
      try {
        final value = address.text;
        SiteSelector.parse('test', 1, value).matches(value);
        for (final g in groups.where((g) => g.enabled)) {
          final match = g.matches(value);
          if (match == null) {
            text = l.selCore;
            break;
          }
          if (match) {
            text = '${g.name} → ${destination(g)}';
            break;
          }
        }
      } on FormatException {
        text = l.invalidSetting;
      }
      setState(() => result = text);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.selTitle),
        actions: [
          IconButton(
            key: const Key('selector-route-import'),
            icon: const Icon(Icons.file_download_outlined),
            tooltip: l.routingImportTitle,
            onPressed: saving || !raw.hasValue
                ? null
                : () async {
                    await openRoutingImport(context);
                    if (mounted) setState(() => result = null);
                  },
          ),
          IconButton(
            key: const Key('selector-profiles'),
            icon: const Icon(Icons.folder_copy_outlined),
            tooltip: l.selProfiles,
            onPressed: saving || !raw.hasValue
                ? null
                : () async {
                    final applied = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SelectorProfilesPage(
                          current: raw.value,
                          servers: servers,
                          providerRules: provider,
                        ),
                      ),
                    );
                    if (applied == true && context.mounted) {
                      setState(() => result = null);
                      notice(context, l.selApplied, kind: NoticeKind.success);
                    }
                  },
          ),
        ],
      ),
      body: GlowBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
                children: [
                  Text(l.selHint),
                  if (selectedProfile != null || routing != null)
                    _RuleSurface(
                      child: ListTile(
                        leading: const Icon(Icons.alt_route_rounded),
                        title: Text(l.providerOptionsProfileEditor),
                        subtitle: Text(
                          selectedProfile == null
                              ? sourcePaused
                                    ? l.providerOptionsProfileInactive
                                    : l.providerOptionsProfileActive
                              : sourcePaused
                              ? l.providerOptionsProfilePaused(selectedProfile)
                              : l.providerOptionsProfileBound(selectedProfile),
                        ),
                      ),
                    ),
                  if (paused)
                    _RuleSurface(
                      child: ListTile(
                        leading: const Icon(Icons.pause_circle_outline),
                        title: Text(l.routingPaused),
                      ),
                    ),
                  if (provider && result == null)
                    _RuleSurface(
                      child: ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(l.selDormant),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('new-selector'),
                    icon: const Icon(Icons.add),
                    label: Text(l.selNew),
                    onPressed:
                        saving ||
                            !raw.hasValue ||
                            groups.length >= SiteSelector.maxGroups
                        ? null
                        : edit,
                  ),
                  if (saving) const LinearProgressIndicator(),
                  if (groups.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(l.selOrder),
                    for (final (i, g) in groups.indexed)
                      _RuleSurface(
                        child: Column(
                          children: [
                            OptionHelp(
                              title: g.name,
                              message: l.tipSelectorEnabled,
                              child: SwitchListTile(
                                title: Text(g.name),
                                subtitle: Text(
                                  [
                                    destination(g),
                                    if (g.missingCategory) l.geoDataUnknownRule,
                                  ].join('\n'),
                                ),
                                value: g.enabled,
                                onChanged:
                                    saving ||
                                        (!g.enabled && g.missingCategory) ||
                                        (!g.enabled &&
                                            g.action == SelectorAction.server &&
                                            !servers.containsKey(g.target))
                                    ? null
                                    : (_) async {
                                        groups[i] = g.toggle();
                                        await save(groups);
                                      },
                              ),
                            ),
                            ListTile(
                              title: Text(
                                g.entries,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(Icons.edit_outlined),
                              onTap: saving ? null : () => edit(i),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  tooltip: l.selUp,
                                  icon: const Icon(Icons.arrow_upward),
                                  onPressed: saving || i == 0
                                      ? null
                                      : () async {
                                          groups.insert(
                                            i - 1,
                                            groups.removeAt(i),
                                          );
                                          await save(groups);
                                        },
                                ),
                                IconButton(
                                  tooltip: l.selDown,
                                  icon: const Icon(Icons.arrow_downward),
                                  onPressed: saving || i == groups.length - 1
                                      ? null
                                      : () async {
                                          groups.insert(
                                            i + 1,
                                            groups.removeAt(i),
                                          );
                                          await save(groups);
                                        },
                                ),
                                IconButton(
                                  tooltip: l.deleteAction,
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: saving
                                      ? null
                                      : () async {
                                          if (await confirmRemoval(
                                                context,
                                                g.name,
                                              ) &&
                                              mounted) {
                                            await save(groups..removeAt(i));
                                          }
                                        },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),
                    Text(
                      l.selRuleTest,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(l.selRuleHint),
                    const SizedBox(height: 10),
                    TextField(
                      controller: address,
                      onChanged: (_) {
                        // Предыдущая проверка относится только к старому адресу.
                        if (result != null) setState(() => result = null);
                      },
                      onSubmitted: (_) => check(),
                      decoration: InputDecoration(labelText: l.selSites),
                    ),
                    OutlinedButton(onPressed: check, child: Text(l.selCheck)),
                    if (result != null)
                      Text([result!, if (provider) l.selDormant].join('\n')),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Editor extends StatefulWidget {
  const _Editor(this.servers, this.group);
  final Map<int, ServerNodeRow> servers;
  final SiteSelector? group;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final name = TextEditingController(text: widget.group?.name);
  late final entries = TextEditingController(text: widget.group?.entries);
  late SelectorAction action =
      widget.group?.action ??
      (widget.servers.isEmpty ? SelectorAction.primary : SelectorAction.server);
  late int? id = widget.servers.containsKey(widget.group?.target)
      ? widget.group!.target
      : null;
  @override
  void dispose() {
    name.dispose();
    entries.dispose();
    super.dispose();
  }

  Future<void> addCategory() async {
    final l = AppLocalizations.of(context);
    final tag = await pickRoutingTag(context);
    if (tag == null || !mounted) return;
    final existing = entries.text.trim();
    final parts = existing
        .toLowerCase()
        .split(RegExp(r'[\s,;]+'))
        .where((s) => s.isNotEmpty)
        .toSet();
    if (parts.contains(tag)) return;
    final text = existing.isEmpty ? tag : '$existing\n$tag';
    if (parts.length >= 256 || text.length > 32768) {
      notice(context, l.geoDataTagLimit, kind: NoticeKind.error);
      return;
    }
    if (name.text.trim().isEmpty && tag.length <= 64) name.text = tag;
    entries.text = text;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final templates = {
      l.selVideo: 'youtube.com\nyoutu.be\ngooglevideo.com\nytimg.com',
      l.selAi: 'chatgpt.com\nopenai.com\ngemini.google.com',
      l.selGames: 'steampowered.com\nsteamcommunity.com',
      l.selMusic: 'soundcloud.com\nsndcdn.com\nspotify.com',
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.group == null ? l.selNew : l.editAction),
      ),
      body: GlowBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final e in templates.entries)
                        ActionChip(
                          label: Text(e.key),
                          onPressed: () {
                            if (name.text.isEmpty) name.text = e.key;
                            entries.text = [
                              ...entries.text.split('\n'),
                              ...e.value.split('\n'),
                            ].where((s) => s.isNotEmpty).toSet().join('\n');
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  OptionHelp(
                    title: l.selName,
                    message: l.tipSelectorName,
                    child: TextField(
                      controller: name,
                      maxLength: 64,
                      decoration: InputDecoration(labelText: l.selName),
                    ),
                  ),
                  OptionHelp(
                    title: l.selAction,
                    message: l.tipSelectorAction,
                    child: SurfaceDropdown<SelectorAction>(
                      value: action,
                      label: l.selAction,
                      items: {
                        for (final option in SelectorAction.values)
                          if (option != SelectorAction.server ||
                              widget.servers.isNotEmpty ||
                              action == SelectorAction.server)
                            option: Text(_actionLabel(l, option)),
                      },
                      onChanged: (v) => setState(() => action = v),
                    ),
                  ),
                  if (action == SelectorAction.server &&
                      widget.servers.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: OptionHelp(
                        title: l.selDest,
                        message: l.tipSelectorTarget,
                        child: SurfaceDropdown<int>(
                          value: id,
                          label: l.selDest,
                          items: {
                            for (final e in widget.servers.entries)
                              e.key: ServerName(e.value.name, maxLines: 1),
                          },
                          onChanged: (v) => setState(() => id = v),
                        ),
                      ),
                    ),
                  if (action == SelectorAction.direct) Text(l.selDirectHint),
                  if (widget.servers.isEmpty) Text(l.selUnavailable),
                  const SizedBox(height: 22),
                  OptionHelp(
                    title: l.selSites,
                    message: l.tipSelectorSites,
                    child: TextField(
                      controller: entries,
                      minLines: 4,
                      maxLines: 10,
                      decoration: InputDecoration(
                        labelText: l.selSites,
                        hintText: l.selExamples,
                      ),
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        key: const Key('selector-geo-tag'),
                        icon: const Icon(Icons.public_outlined),
                        label: Text(l.geoDataChoose),
                        onPressed: addCategory,
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.paste),
                        label: Text(l.selPaste),
                        onPressed: () async {
                          final data = await Clipboard.getData(
                            Clipboard.kTextPlain,
                          );
                          if (!mounted || data?.text == null) return;
                          if (data!.text!.length +
                                  entries.text.length +
                                  (entries.text.isEmpty ? 0 : 1) >
                              32768) {
                            if (context.mounted) {
                              notice(context, l.invalidSetting);
                            }
                            return;
                          }
                          entries.text = [
                            entries.text,
                            data.text!,
                          ].join('\n').trim();
                        },
                      ),
                    ],
                  ),
                  FilledButton(
                    onPressed: action == SelectorAction.server && id == null
                        ? null
                        : () {
                            if (entries.text.length > 32768) {
                              notice(
                                context,
                                l.geoDataTagLimit,
                                kind: NoticeKind.error,
                              );
                              return;
                            }
                            if (SiteSelector.unknownCategory(entries.text)) {
                              notice(
                                context,
                                l.geoDataUnknownRule,
                                kind: NoticeKind.error,
                              );
                              return;
                            }
                            try {
                              Navigator.pop(
                                context,
                                SiteSelector.parse(
                                  name.text,
                                  action == SelectorAction.server ? id : null,
                                  entries.text,
                                  action: action,
                                  enabled: widget.group?.enabled ?? true,
                                ),
                              );
                            } on FormatException {
                              notice(
                                context,
                                l.invalidSetting,
                                kind: NoticeKind.error,
                              );
                            }
                          },
                    child: Text(l.saveAction),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
