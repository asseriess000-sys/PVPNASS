part of 'provider_options_screen.dart';

bool _hasDirect(List<SiteSelector> groups) =>
    groups.any((g) => g.enabled && g.action == SelectorAction.direct);

class _RoutePicker extends StatelessWidget {
  const _RoutePicker({
    required this.settings,
    required this.selected,
    required this.paused,
    required this.busy,
    required this.choose,
  });
  final Map<String, String> settings;
  final String? selected;
  final bool paused;
  final bool busy;
  final Future<void> Function(String) choose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = selected;
    final value = name == null
        ? l.providerOptionsProfileShared
        : paused
        ? l.providerOptionsProfilePaused(name)
        : l.providerOptionsLocal(name);
    return OptionHelp(
      title: l.providerOptionsProfile,
      message: l.tipSelectorProfile,
      child: ListTile(
        key: const Key('provider-option-vpn.routingProfile'),
        title: Text(l.providerOptionsProfile),
        subtitle: Text(value),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: busy ? null : () => pick(context),
      ),
    );
  }

  Future<void> pick(BuildContext context) async {
    final l = AppLocalizations.of(context);
    Map<String, String> saved;
    Map<String, SelectorPolicy> policies;
    var broken = false;
    try {
      saved = SelectorProfiles.read(settings[SelectorProfiles.key]);
      policies = SelectorPolicies.decode(settings[SelectorPolicies.key]);
    } on FormatException {
      saved = {};
      policies = {};
      broken = true;
    }
    final result = await showDialog<String>(
      context: context,
      builder: (context) => SurfaceChoices(
        title: Text(l.providerOptionsProfile),
        children: [
          Text(
            broken
                ? l.providerOptionsProfileStale
                : saved.isEmpty
                ? l.providerOptionsProfileNone
                : l.providerOptionsProfileHelp,
          ),
          for (final option in ['', ...saved.keys])
            ListTile(
              key: ValueKey('provider-route-$option'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              title: Text(
                option.isEmpty ? l.providerOptionsProfileShared : option,
              ),
              subtitle: option.isEmpty
                  ? null
                  : Text(
                      (policies[option]?.direct ?? false)
                          ? l.routingDefaultDirect
                          : l.selPrimary,
                    ),
              selected: (selected ?? '') == option,
              trailing: (selected ?? '') == option
                  ? const Icon(Icons.check_circle_outline)
                  : null,
              onTap: () => Navigator.pop(context, option),
            ),
          const Divider(),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
            title: Text(l.selTitle),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => Navigator.pop(context, '\u0000'),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
          ),
        ],
      ),
    );
    if (!context.mounted || result == null) return;
    if (result == '\u0000') {
      openSelectors(context);
    } else {
      await choose(result);
    }
  }
}

Future<bool> _confirmRoute(
  BuildContext context,
  Map<String, String> settings,
  ProviderRouteReview review,
) async {
  final l = AppLocalizations.of(context);
  final preset =
      RoutingPreset.values
          .where((v) => v.name == settings['vpn.routing'])
          .firstOrNull ??
      RoutingPreset.global;
  final policy = review.policy;
  final strategy = policy.strategy.xrayName(preset);
  final warning = TextStyle(
    color: Theme.of(context).colorScheme.error,
    fontWeight: FontWeight.w700,
  );
  String action(SiteSelector group) => switch (group.action) {
    SelectorAction.primary => l.selPrimary,
    SelectorAction.direct => l.selDirect,
    SelectorAction.block => l.selBlock,
    SelectorAction.server => l.selServer,
  };
  return await showDialog<bool>(
        context: context,
        builder: (context) => SurfaceAlert(
          title: Text(l.providerOptionsProfileUse(review.name)),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.providerOptionsProfileEnable),
              const SizedBox(height: 10),
              Text(l.providerOptionsRemoteHint),
              const SizedBox(height: 10),
              Text(
                l.routingImportPolicy(
                  policy.direct ? l.selDirect : l.selPrimary,
                  policy.strategy == RouteResolution.auto
                      ? '${l.resolverAuto} · $strategy'
                      : strategy,
                ),
              ),
              if (policy.direct) Text(l.routingImportBypass, style: warning),
              if (_hasDirect(review.groups))
                Text(l.providerOptionsProfileDirect, style: warning),
              const SizedBox(height: 10),
              Text(l.selOrder),
              for (final (index, group) in review.groups.indexed)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    l.routingImportGroup(
                      index + 1,
                      group.name,
                      group.ips.length + group.domains.length,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          action(group),
                          if (!group.enabled) l.previewOff,
                        ].join(' · '),
                      ),
                      if (review.targets[group.target] case final node?)
                        ServerName(node.name),
                    ],
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SelectableText(group.entries),
                    const SizedBox(height: 8),
                  ],
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              key: const Key('provider-route-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.selApply),
            ),
          ],
        ),
      ) ??
      false;
}
