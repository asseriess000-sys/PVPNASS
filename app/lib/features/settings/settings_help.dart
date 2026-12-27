import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/features/home/home_providers.dart';
import 'package:pvpnass/features/settings/android_help_answers.dart';
import 'package:pvpnass/features/settings/diagnostics_page.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';

class SettingsHelpTile extends ConsumerWidget {
  const SettingsHelpTile({required this.openSection, super.key});
  final void Function(BuildContext, String title) openSection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    // Как и настройки, справка учитывает службу, с которой работает окно.
    final engine = ref.watch(vpnEngineProvider);
    return ListTile(
      key: const Key('settings-help'),
      leading: const Icon(Icons.help_outline_rounded),
      title: Text(l.helpTitle),
      subtitle: Text(
        engine is AndroidVpnEngine ? l.androidHelpIntro : l.helpSubtitle,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () async {
        FocusManager.instance.primaryFocus?.unfocus();
        final title = await Navigator.push<String>(
          context,
          MaterialPageRoute(
            builder: (_) => _HelpPage(
              android: engine is AndroidVpnEngine,
              linux: false,
            ),
          ),
        );
        // Открываем раздел в том же окне, из которого пришли. Возврат
        // без выбора сохраняет страницу и прокрутку «О приложении».
        if (title != null && context.mounted) openSection(context, title);
      },
    );
  }
}

class _Guide {
  const _Guide(this.id, this.question, this.answer, this.section);
  final String id;
  final String question;
  final String answer;
  final String? section;
}

typedef _Topic = ({String title, IconData icon, List<_Guide> items});

List<_Topic> _topics(
  AppLocalizations l, {
  required bool android,
  required bool linux,
}) => [
  (
    title: l.helpConnect,
    icon: Icons.power_settings_new_rounded,
    items: [
      _Guide(
        'start',
        l.helpStartQuestion,
        l.helpStartAnswer,
        l.connectionSettings,
      ),
      if (android)
        _Guide(
          'phoneModes',
          l.helpPhoneModesQuestion,
          l.helpPhoneModesAnswer,
          l.connectionSettings,
        ),
      if (linux) ...[
        _Guide(
          'linuxTun',
          l.linuxHelpTunnel,
          l.linuxTunnelInfo,
          l.connectionSettings,
        ),
        _Guide(
          'linuxTray',
          l.linuxHelpWindow,
          l.linuxTrayHint,
          l.connectionSettings,
        ),
        _Guide(
          'linuxProtection',
          l.linuxProtectOnCrash,
          l.linuxProtectHint,
          l.connectionSettings,
        ),
      ],
      if (!android && !linux)
        _Guide(
          'desktopModes',
          l.helpDesktopModesQuestion,
          l.helpDesktopModesAnswer,
          l.connectionSettings,
        ),
      _Guide(
        'noReply',
        l.helpNoReplyQuestion,
        l.helpNoReplyAnswer,
        l.updateSettings,
      ),
      _Guide(
        'switch',
        l.helpSwitchQuestion,
        android ? l.androidSwitchFaq : l.helpSwitchAnswer,
        l.connectionSettings,
      ),
      _Guide('ping', l.helpPingQuestion, l.helpPingAnswer, l.pingSettings),
      _Guide('tests', l.helpTestsQuestion, l.helpTestsAnswer, l.pingSettings),
    ],
  ),
  (
    title: l.helpSources,
    icon: Icons.subscriptions_outlined,
    items: [
      _Guide(
        'refresh',
        l.helpRefreshQuestion,
        linux ? l.refreshHint : l.helpRefreshAnswer,
        l.updateSettings,
      ),
      _Guide(
        'fallback',
        l.helpFallbackQuestion,
        l.helpFallbackAnswer,
        l.updateSettings,
      ),
      _Guide(
        'address',
        l.helpAddressQuestion,
        l.helpAddressAnswer,
        l.updateSettings,
      ),
      _Guide('manual', l.wizardManualQuestion, l.wizardManualAnswer, null),
      _Guide('wireguard', l.helpWireguardQuestion, l.helpWireguardAnswer, null),
      _Guide(
        'transport',
        l.helpTransportQuestion,
        l.helpTransportAnswer,
        l.advancedSettings,
      ),
      _Guide(
        'provider',
        l.helpProviderQuestion,
        l.helpProviderAnswer,
        l.routingSettings,
      ),
      _Guide(
        'filter',
        l.helpFilterQuestion,
        android
            ? '${l.helpFilterAnswer}\n\n${l.helpFilterPhone}'
            : l.helpFilterAnswer,
        l.appearance,
      ),
      _Guide(
        'identity',
        l.helpIdentityQuestion,
        l.helpIdentityAnswer,
        l.updateSettings,
      ),
      _Guide('json', l.helpJsonQuestion, l.helpJsonAnswer, l.routingSettings),
      _Guide(
        'folders',
        l.helpFoldersQuestion,
        l.helpFoldersAnswer,
        l.appearance,
      ),
    ],
  ),
  (
    title: l.helpRules,
    icon: Icons.route_outlined,
    items: [
      _Guide(
        'priority',
        l.helpPriorityQuestion,
        l.helpPriorityAnswer,
        l.routingSettings,
      ),
      _Guide(
        'import',
        l.helpImportQuestion,
        l.helpImportAnswer,
        l.routingSettings,
      ),
      _Guide('dns', l.helpDnsQuestion, l.helpDnsAnswer, l.dnsSettings),
      if (android)
        _Guide('apps', l.helpAppsQuestion, l.helpAppsAnswer, l.routingSettings),
      if (android)
        _Guide('lan', l.helpLanQuestion, l.helpLanAnswer, l.routingSettings),
      if (linux)
        _Guide(
          'linuxRules',
          l.linuxHelpRouting,
          l.linuxPerAppInfo,
          l.routingSettings,
        ),
      if (!android && !linux)
        _Guide(
          'processes',
          l.helpProcessesQuestion,
          l.helpProcessesAnswer,
          l.routingSettings,
        ),
    ],
  ),
  if (android)
    (
      title: l.helpPhone,
      icon: Icons.phone_android_rounded,
      items: [
        _Guide(
          'tile',
          l.helpTileQuestion,
          l.helpTileAnswer,
          l.settingsSystemTitle,
        ),
        _Guide(
          'autoTest',
          l.helpAutoTestQuestion,
          l.helpAutoTestAnswer,
          l.updateSettings,
        ),
        _Guide(
          'screen',
          l.helpScreenQuestion,
          l.helpScreenAnswer,
          l.connectionSettings,
        ),
        _Guide(
          'share',
          l.helpShareQuestion,
          l.helpShareAnswer,
          l.connectionSettings,
        ),
        _Guide(
          'tasker',
          l.helpTaskerQuestion,
          l.helpTaskerAnswer,
          l.settingsSystemTitle,
        ),
        _Guide(
          'memory',
          l.helpMemoryQuestion,
          l.helpMemoryAnswer,
          l.advancedSettings,
        ),
        _Guide('pin', l.helpPinQuestion, l.helpPinAnswer, l.appearance),
      ],
    ),
  if (!android && !linux)
    (
      title: l.helpDesktop,
      icon: Icons.desktop_windows_outlined,
      items: [
        _Guide('tun', l.helpTunQuestion, l.helpTunAnswer, l.connectionSettings),
        _Guide(
          'ports',
          l.helpPortsQuestion,
          l.helpPortsAnswer,
          l.connectionSettings,
        ),
        _Guide(
          'launch',
          l.helpLaunchQuestion,
          l.helpLaunchAnswer,
          l.connectionSettings,
        ),
      ],
    ),
  (
    title: l.helpApp,
    icon: Icons.tune_rounded,
    items: [
      _Guide('theme', l.helpThemeQuestion, l.helpThemeAnswer, l.appearance),
      _Guide(
        'seasons',
        l.helpSeasonsQuestion,
        l.helpSeasonsAnswer,
        l.appearance,
      ),
      _Guide(
        'backup',
        l.helpBackupQuestion,
        l.helpBackupAnswer,
        l.advancedSettings,
      ),
      _Guide(
        'reset',
        l.helpResetQuestion,
        l.helpResetAnswer,
        l.advancedSettings,
      ),
      _Guide('stats', l.helpStatsQuestion, l.helpStatsAnswer, null),
      _Guide('logs', l.helpLogsQuestion, l.helpLogsAnswer, null),
      _Guide(
        'release',
        l.helpReleaseQuestion,
        l.helpReleaseAnswer,
        l.appUpdates,
      ),
    ],
  ),
];

String _normalized(String value) => value
    .toLowerCase()
    .replaceAll('\u0451', '\u0435')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

class _HelpPage extends ConsumerStatefulWidget {
  const _HelpPage({required this.android, required this.linux});
  final bool android;
  final bool linux;

  @override
  ConsumerState<_HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends ConsumerState<_HelpPage> {
  final _search = TextEditingController();
  final GlobalKey<State<StatefulWidget>> _searchBox = GlobalKey();
  final _expanded = <String>{};
  final ValueNotifier<bool> _atTop = ValueNotifier(true);
  String _query = '';
  Set<String> _answers = const {};
  double _keyboard = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    // На коротком экране при закрытии клавиатуры заголовок переходит
    // из списка в верхнюю панель. Не оставляем поле поиска за её краем.
    if (_keyboard > 0 && inset == 0 && _expanded.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted && _keyboard == 0 && _expanded.isEmpty) {
          await _toSearch(Duration.zero);
        }
      });
    }
    _keyboard = inset;
  }

  Future<void> _toSearch(Duration duration) async {
    final search = _searchBox.currentContext;
    if (search == null) return;
    await Scrollable.ensureVisible(
      search,
      duration: duration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    _atTop.dispose();
    super.dispose();
  }

  void _update(String value) {
    final next = _normalized(value);
    if (next == _query && next.isNotEmpty) return;
    setState(() {
      _query = next;
      _answers = const {};
      _expanded.clear();
    });
  }

  void _clear() {
    _search.clear();
    _update('');
  }

  void _ask() {
    FocusManager.instance.primaryFocus?.unfocus();
    final answers = AndroidHelpAnswers.find(_search.text);
    setState(() {
      _answers = answers;
      _expanded.clear();
      if (answers.length == 1) _expanded.add(answers.single);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await _toSearch(Duration.zero);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final motion =
        ref.watch(optionProvider('ui.motion')).value != 'off' &&
        !MediaQuery.disableAnimationsOf(context);
    final duration = Duration(milliseconds: motion ? 225 : 0);
    final terms = _query.split(' ');
    final rows = <({_Topic? heading, _Guide guide})>[];
    final answers = <_Guide>[];
    for (final topic in _topics(
      l,
      android: widget.android,
      linux: widget.linux,
    )) {
      var first = true;
      for (final item in topic.items) {
        if (_answers.contains(item.id)) {
          answers.add(item);
          continue;
        }
        if (_query.isNotEmpty) {
          final index = _normalized(
            [
              topic.title,
              item.question,
              item.answer,
              item.section ?? l.aboutApp,
              if (item.section == l.appearance) l.settingsStyleTitle,
            ].join(' '),
          );
          if (!terms.every(index.contains)) continue;
        }
        rows.add((heading: first ? topic : null, guide: item));
        first = false;
      }
    }
    if (answers.isNotEmpty) {
      rows.insertAll(0, answers.map((guide) => (heading: null, guide: guide)));
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (event) {
        if (event.depth == 0 && event.metrics.axis == Axis.vertical) {
          _atTop.value = event.metrics.pixels < 70;
        }
        return false;
      },
      child: DiagnosticsPage(
        title: l.helpTitle,
        action: ValueListenableBuilder(
          valueListenable: _atTop,
          builder: (_, atTop, _) => atTop
              ? const SizedBox(width: 48)
              : PressFeedback(
                  child: Frost(
                    radius: 24,
                    child: IconButton(
                      key: const Key('help-return'),
                      tooltip: l.helpHome,
                      icon: const Icon(Icons.vertical_align_top_rounded),
                      onPressed: () => _toSearch(duration),
                    ),
                  ),
                ),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              key: _searchBox,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Frost(
                menu: true,
                radius: 22,
                child: TextField(
                  key: const Key('help-search'),
                  controller: _search,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: !widget.android,
                  maxLength: widget.android ? 300 : null,
                  onChanged: _update,
                  onSubmitted: widget.android ? (_) => _ask() : null,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    counterText: widget.android ? '' : null,
                    prefixIcon: widget.android && _query.isNotEmpty
                        ? IconButton(
                            key: const Key('help-ask'),
                            tooltip: l.androidHelpAsk,
                            onPressed: _ask,
                            icon: const Icon(Icons.search_rounded),
                          )
                        : const Icon(Icons.search_rounded),
                    hintText:
                        MediaQuery.textScalerOf(context).scale(16) > 20 ||
                            MediaQuery.sizeOf(context).width < 355
                        ? MaterialLocalizations.of(context).searchFieldLabel
                        : widget.android
                        ? l.androidHelpSearch
                        : l.helpSearch,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            key: const Key('help-clear'),
                            tooltip: l.helpClear,
                            onPressed: _clear,
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
            ),
          ),
          if (_query.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: rows.isEmpty
                    ? Column(
                        children: [
                          const SizedBox(height: 12),
                          const GlassGlyph(Icons.search_off_rounded),
                          const SizedBox(height: 10),
                          if (widget.android &&
                              AndroidHelpAnswers.find(_search.text).isNotEmpty)
                            TextButton(
                              onPressed: _ask,
                              child: Text(l.androidHelpAsk),
                            )
                          else
                            Text(l.helpNoResults, textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _clear,
                            child: Text(l.helpClear),
                          ),
                        ],
                      )
                    : Semantics(
                        liveRegion: true,
                        child: Text(switch (answers.length) {
                          0 => l.helpCount(rows.length),
                          1 => l.androidHelpAnswer,
                          _ => l.androidHelpClarify,
                        }, style: theme.textTheme.bodySmall),
                      ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            sliver: SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (_, index) {
                final item = rows[index].guide;
                return Column(
                  key: ValueKey(item.id),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (rows[index].heading case final heading?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
                        child: Row(
                          children: [
                            GlassGlyph(heading.icon),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  heading.title,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _Question(
                      guide: item,
                      label: item.section ?? l.aboutApp,
                      duration: duration,
                      expanded: _expanded.contains(item.id),
                      toggle: () => setState(() {
                        if (!_expanded.remove(item.id)) _expanded.add(item.id);
                      }),
                    ),
                    const SizedBox(height: 9),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({
    required this.guide,
    required this.label,
    required this.expanded,
    required this.toggle,
    required this.duration,
  });
  final _Guide guide;
  final String label;
  final bool expanded;
  final VoidCallback toggle;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = AppLocalizations.of(context);
    void reveal() {
      // Короткий ответ оставляем на месте. Для длинного показываем начало,
      // иначе при крупном шрифте пользователь увидит сразу последнюю строку.
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!context.mounted) return;
        final available = Scrollable.of(context).position.viewportDimension;
        final tall = (context.size?.height ?? 0) > available;
        await Scrollable.ensureVisible(
          context,
          duration: duration,
          curve: Curves.easeOutCubic,
          alignmentPolicy: tall
              ? ScrollPositionAlignmentPolicy.explicit
              : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      });
    }

    void activate() {
      FocusManager.instance.primaryFocus?.unfocus();
      toggle();
      if (!expanded && duration == Duration.zero) reveal();
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: expanded,
          button: true,
          child: InkWell(
            key: Key('help-question-${guide.id}'),
            onTap: activate,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      guide.question,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  AnimatedRotation(
                    duration: duration,
                    turns: expanded ? .5 : 0,
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: expanded
                          ? colors.secondary
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guide.answer,
                  key: Key('help-answer-${guide.id}'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  key: Key('help-open-${guide.id}'),
                  onPressed: () => Navigator.pop(context, guide.section),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        guide.section == null
                            ? Icons.arrow_back_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          semanticsLabel: guide.section == null
                              ? label
                              : l.helpOpen(label),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    return Frost(
      radius: 20,
      row: true,
      highlight: expanded,
      child: duration == Duration.zero
          ? content
          : AnimatedSize(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              onEnd: expanded ? reveal : null,
              child: content,
            ),
    );
  }
}
