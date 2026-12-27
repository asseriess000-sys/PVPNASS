import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/import/manual_profile.dart';
import 'package:pvpnass/data/import/manual_transport.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/import/manual_transport.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

/// Только локальный черновик. Вызвавший экран записывает результат после
/// последнего подтверждения. Сетевых проверок и сохранения черновика нет.
Future<ServerNode?> showManualServer(
  BuildContext context, {
  ServerNode? initial,
  String? source,
  bool copy = false,
  ValueChanged<ManualTransportChange>? onTransportConfirmed,
}) => showPrivateDialog<ServerNode>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _ManualServer(
    initial: initial,
    source: source ?? initial?.rawSource,
    copy: copy,
    onTransportConfirmed: onTransportConfirmed,
  ),
);

enum _Stage { protocol, fields, source, review }

class _ManualServer extends StatefulWidget {
  const _ManualServer({
    required this.copy,
    this.initial,
    this.source,
    this.onTransportConfirmed,
  });
  final ServerNode? initial;
  final String? source;
  final bool copy;
  final ValueChanged<ManualTransportChange>? onTransportConfirmed;

  @override
  State<_ManualServer> createState() => _ManualServerState();
}

class _ManualServerState extends State<_ManualServer> {
  late final AppLifecycleListener life;
  final inputs = <ProfileField, TextEditingController>{};
  final anchors = <ProfileField, GlobalKey>{};
  final revealed = <ProfileField>{};
  final GlobalKey message = GlobalKey();
  final source = TextEditingController();
  late _Stage stage;
  _Stage? previous;
  ManualProfile? draft;
  ServerNode? ready;
  ManualTransportChange? transport;
  bool sourceVisible = false;
  String? error;
  ProfileField? invalid;
  bool get creating => widget.source == null;
  AppLocalizations get l => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    if (widget.initial case final node?) {
      draft = ManualProfile.fromNode(node);
    }
    source.text = widget.source ?? '';
    stage = creating
        ? _Stage.protocol
        : draft == null
        ? _Stage.source
        : _Stage.fields;
    life = AppLifecycleListener(
      onPause: _mask,
      onHide: _mask,
      onInactive: _mask,
    );
  }

  void _mask() {
    if (!mounted || (!sourceVisible && revealed.isEmpty)) return;
    setState(() {
      sourceVisible = false;
      revealed.clear();
    });
  }

  @override
  void dispose() {
    life.dispose();
    for (final input in inputs.values) {
      input.dispose();
    }
    source.dispose();
    super.dispose();
  }

  void _go(_Stage next) {
    FocusScope.of(context).unfocus();
    setState(() {
      previous = stage;
      stage = next;
      revealed.clear();
      sourceVisible = false;
      invalid = null;
      error = null;
      if (next != _Stage.review) {
        ready = null;
        transport = null;
      }
    });
  }

  bool get _canEditTransport =>
      !widget.copy &&
      widget.onTransportConfirmed != null &&
      widget.initial is XrayJsonNode &&
      widget.initial!.rawSource == widget.source &&
      source.text == widget.source &&
      !sourceVisible;

  Future<void> _transport() async {
    if (!_canEditTransport) return;
    FocusScope.of(context).unfocus();
    final change = await showManualTransport(context, source.text);
    if (!mounted || change == null || !_canEditTransport) return;
    transport = change;
    ready = change.node.copyWith(name: widget.initial!.name);
    _go(_Stage.review);
  }

  void _choose(ProxyProtocol protocol) {
    if (draft?.protocol != protocol) {
      for (final input in inputs.values) {
        input.dispose();
      }
      inputs.clear();
      anchors.clear();
      draft = ManualProfile(protocol);
    }
    _go(_Stage.fields);
  }

  void _problem(String text, [ProfileField? field]) {
    setState(() {
      sourceVisible = false;
      revealed.clear();
      invalid = field;
      error = text;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = anchors[field]?.currentContext ?? message.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: .2);
    });
  }

  void _review() {
    FocusScope.of(context).unfocus();
    try {
      if (stage == _Stage.fields) {
        ready = draft!.finish();
      } else {
        const limit = 5 * 1024 * 1024;
        if (source.text.length > limit ||
            utf8.encode(source.text).length > limit) {
          _problem(l.inputTooLarge);
          return;
        }
        final parsed = ImportService.analyze(source.text);
        if (parsed is! ImportNodes ||
            parsed.parsed.nodes.length != 1 ||
            parsed.parsed.entries.length != 1 ||
            parsed.parsed.failures.isNotEmpty ||
            parsed.parsed.duplicatesRemoved > 0) {
          _problem(l.wizardBadSource);
          return;
        }
        final node = parsed.parsed.nodes.single.node;
        if (node is LinkNode && !node.isSupported) {
          _problem(
            nodeIssueText(l, node.issues.firstWhere((issue) => issue.blocking)),
          );
          return;
        }
        ready = node;
      }
      _go(_Stage.review);
    } on ProfileError catch (e) {
      _problem(switch (e.problem) {
        ProfileProblem.missing => l.wizardMissing,
        ProfileProblem.invalid => l.wizardInvalid,
        ProfileProblem.address => l.wizardBadAddress,
        ProfileProblem.port => l.wizardBadPort,
        ProfileProblem.credential => l.wizardBadCredential,
        ProfileProblem.wireguard => l.wizardBadWireguard,
        ProfileProblem.roundTrip => l.wizardRoundTrip,
        ProfileProblem.protocol => nodeIssueText(l, e.issue!),
      }, e.field);
    } on Object {
      _problem(l.wizardBadSource);
    }
  }

  String _protocol(ProxyProtocol p) => switch (p) {
    ProxyProtocol.vless => 'VLESS',
    ProxyProtocol.vmess => 'VMess',
    ProxyProtocol.trojan => 'Trojan',
    ProxyProtocol.shadowsocks => 'Shadowsocks',
    ProxyProtocol.hysteria2 => 'Hysteria2',
    ProxyProtocol.wireguard => 'WireGuard',
    ProxyProtocol.socks => 'SOCKS5',
    ProxyProtocol.http => 'HTTP',
  };

  String _label(ProfileField field) => switch (field) {
    ProfileField.name => l.wizardName,
    ProfileField.address => l.wizardAddress,
    ProfileField.port => l.wizardPort,
    ProfileField.id => l.wizardID,
    ProfileField.user => l.wizardUser,
    ProfileField.password => l.wizardPassword,
    ProfileField.method => l.wizardMethod,
    ProfileField.flow => l.wizardFlow,
    ProfileField.network => l.wizardNetwork,
    ProfileField.security => l.wizardSecurity,
    ProfileField.sni => l.wizardSni,
    ProfileField.fingerprint => l.wizardFingerprint,
    ProfileField.alpn => l.wizardAlpn,
    ProfileField.publicKey => l.wizardPublicKey,
    ProfileField.shortId => l.wizardShortId,
    ProfileField.spiderX => l.wizardSpiderX,
    ProfileField.path => l.wizardPath,
    ProfileField.host => l.wizardHost,
    ProfileField.service => l.wizardService,
    ProfileField.authority => l.wizardAuthority,
    ProfileField.mode => l.wizardMode,
    ProfileField.seed => l.wizardSeed,
    ProfileField.header => l.wizardHeader,
    ProfileField.obfsPassword => l.wizardObfsPassword,
    ProfileField.hopPorts => l.wizardHopPorts,
    ProfileField.hopInterval => l.wizardHopInterval,
    ProfileField.up => l.wizardUp,
    ProfileField.down => l.wizardDown,
    ProfileField.privateKey => l.wizardPrivateKey,
    ProfileField.peerKey => l.wizardPeerKey,
    ProfileField.sharedKey => l.wizardSharedKey,
    ProfileField.addresses => l.wizardAddresses,
    ProfileField.allowedIPs => l.wizardAllowedIPs,
    ProfileField.dns => l.wizardDns,
    ProfileField.mtu => l.wizardMtu,
    ProfileField.keepAlive => l.wizardKeepAlive,
    ProfileField.reserved => l.wizardReserved,
  };

  String _choice(ProfileField field, String option) {
    if (option.isEmpty) return l.wizardChoiceDefault;
    if (field == ProfileField.security) {
      return option == 'none' ? l.wizardPlain : option.toUpperCase();
    }
    if (field == ProfileField.network) {
      return switch (option) {
        'ws' => 'WebSocket',
        'grpc' => 'gRPC',
        'httpupgrade' => 'HTTPUpgrade',
        'kcp' => 'mKCP',
        _ => option.toUpperCase(),
      };
    }
    return option;
  }

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: Theme.of(context).colorScheme.secondary),
    ),
  );

  void _changed(ProfileField f, String value) {
    final form = draft!;
    final update =
        form.choices(f) != null ||
        error != null ||
        (f == ProfileField.user || f == ProfileField.password) &&
            form.value(f).isEmpty != value.isEmpty;
    form.change(f, value);
    if (update) {
      setState(() {
        invalid = null;
        error = null;
        revealed.clear();
      });
    }
  }

  Widget _input(ProfileField f) {
    final form = draft!;
    final value = form.value(f);
    final choices = form.choices(f);
    final title = form.mandatory(f) ? '${_label(f)} *' : _label(f);
    final visible = revealed.contains(f);
    final key = ValueKey('manual-input-${f.name}');
    final options = {...?choices, value};
    return Padding(
      key: anchors.putIfAbsent(f, GlobalKey.new),
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 6),
          if (choices != null)
            if (form.locked(f))
              Text(
                _choice(f, value),
                key: key,
                style: Theme.of(context).textTheme.titleSmall,
              )
            else
              SurfaceDropdown<String>(
                key: key,
                value: value,
                items: {
                  for (final option in options)
                    option: Text(_choice(f, option)),
                },
                onChanged: (v) => _changed(f, v),
              )
          else
            Semantics(
              label: _label(f),
              child: TextField(
                key: key,
                controller: inputs.putIfAbsent(
                  f,
                  () => TextEditingController(text: value),
                ),
                keyboardType: f.number
                    ? TextInputType.number
                    : TextInputType.text,
                textInputAction: TextInputAction.next,
                enableIMEPersonalizedLearning: false,
                autocorrect: false,
                enableSuggestions: false,
                obscureText: f.secret && !visible,
                onChanged: (v) => _changed(f, v),
                decoration: InputDecoration(
                  isDense: true,
                  suffixIcon: f.secret
                      ? IconButton(
                          key: ValueKey('manual-visible-${f.name}'),
                          tooltip: visible ? l.wizardHide : l.wizardShow,
                          onPressed: () => setState(() {
                            revealed.clear();
                            if (!visible) revealed.add(f);
                          }),
                          icon: Icon(
                            visible
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          if (invalid == f && error != null) _error(),
        ],
      ),
    );
  }

  Widget _error() => Padding(
    key: message,
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: Text(
        error!,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );

  List<Widget> _chooseProtocol() => [
    Text(l.wizardProtocolHint),
    const SizedBox(height: 10),
    for (final protocol in ProxyProtocol.values)
      TextButton(
        key: ValueKey('manual-protocol-${protocol.name}'),
        onPressed: () => _choose(protocol),
        child: Row(
          children: [
            Expanded(child: Text(_protocol(protocol))),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
  ];

  List<Widget> _fields(ManualProfile form) => [
    if (widget.copy) Text(l.wizardCopyHint),
    if (!creating) ...[
      TextButton.icon(
        key: const Key('manual-source'),
        onPressed: () => _go(_Stage.source),
        icon: const Icon(Icons.code_rounded),
        label: Text(l.wizardSource),
      ),
      if (form.transport.any(form.locked)) Text(l.wizardLocked),
    ],
    Text(l.wizardRequired),
    _section(l.wizardEndpoint),
    _input(ProfileField.name),
    _input(ProfileField.address),
    _input(ProfileField.port),
    _section(l.wizardSecrets),
    if (form.protocol == ProxyProtocol.http) Text(l.wizardHttpHint),
    if (form.protocol == ProxyProtocol.http ||
        form.protocol == ProxyProtocol.socks)
      Text(l.wizardAuthHint),
    if (form.protocol == ProxyProtocol.wireguard) Text(l.wizardWireHint),
    ...form.credentials.map(_input),
    if (form.transport.isNotEmpty) ...[
      _section(l.wizardDetails),
      if (form.protocol == ProxyProtocol.hysteria2) Text(l.wizardHydraHint),
      ...form.transport.map(_input),
    ],
  ];

  List<Widget> _raw() => [
    if (widget.copy) Text(l.wizardCopyHint),
    if (_canEditTransport)
      TextButton.icon(
        key: const Key('manual-transport'),
        icon: const Icon(Icons.tune_rounded),
        onPressed: _transport,
        label: Text(l.manualTransport),
      ),
    if (draft == null)
      Text(l.wizardOnlySource)
    else ...[
      TextButton(
        key: const Key('manual-to-fields'),
        onPressed: () => _go(_Stage.fields),
        child: Text(l.wizardToForm),
      ),
      Text(l.wizardSourceConflict),
    ],
    const SizedBox(height: 10),
    Text(l.wizardSourceHint),
    TextButton.icon(
      key: const Key('manual-source-reveal'),
      onPressed: () => setState(() => sourceVisible = !sourceVisible),
      icon: Icon(
        sourceVisible
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,
      ),
      label: Text(sourceVisible ? l.wizardHideSource : l.wizardSource),
    ),
    if (sourceVisible)
      TextField(
        key: const Key('manual-source-text'),
        controller: source,
        minLines: 4,
        maxLines: 10,
        keyboardType: TextInputType.multiline,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        onChanged: (_) {
          if (error != null) setState(() => error = null);
        },
      ),
  ];

  List<Widget> _summary(ServerNode node) {
    final s = node.summary;
    final p = ProxyProtocol.values.singleWhere((p) => p.xrayName == s.protocol);
    final host = s.address.contains(':') ? '[${s.address}]' : s.address;
    final endpoint = '$host:${s.port}';
    final details = [
      _protocol(p),
      if (s.network == 'raw')
        'TCP'
      else if (s.network != null && s.network != 'hysteria')
        s.network!.toUpperCase(),
      if (s.security != 'none' && s.security != null) s.security!.toUpperCase(),
      if (node is XrayJsonNode) 'JSON',
    ].join(' · ');
    return [
      if (FallbackUrl.label(node.name) != null && node.name != endpoint)
        Text(
          node.name,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      _section(l.wizardEndpoint),
      Text(endpoint, textDirection: TextDirection.ltr),
      _section(l.wizardDetails),
      Text(details),
      if (transport case final change?) TransportReview(change),
      if ((p == ProxyProtocol.http || p == ProxyProtocol.socks) &&
          s.security == 'none')
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            l.wizardPlainWarning,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      if (node is LinkNode)
        for (final issue in node.issues) Text(nodeIssueText(l, issue)),
      const SizedBox(height: 12),
      Text(widget.copy ? l.wizardCopyHint : l.wizardNoConnection),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final actions = MaterialLocalizations.of(context);
    final confirm = stage == _Stage.review;
    final heading = switch (stage) {
      _Stage.protocol => l.wizardProtocol,
      _Stage.fields => _protocol(draft!.protocol),
      _Stage.source => l.wizardSource,
      _Stage.review => l.wizardReview,
    };
    return SurfaceAlert(
      key: ValueKey(stage),
      title: Text(heading),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ...switch (stage) {
            _Stage.protocol => _chooseProtocol(),
            _Stage.fields => _fields(draft!),
            _Stage.source => _raw(),
            _Stage.review => _summary(ready!),
          },
          if (error != null && invalid == null) _error(),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('manual-cancel'),
          onPressed: () => Navigator.pop(context),
          child: Text(actions.cancelButtonLabel),
        ),
        if (confirm || (creating && stage == _Stage.fields))
          TextButton(
            key: const Key('manual-back'),
            onPressed: () => _go(confirm ? previous! : _Stage.protocol),
            child: Text(actions.backButtonTooltip),
          ),
        if (confirm)
          FilledButton(
            key: const Key('manual-confirm'),
            onPressed: () {
              if (transport case final change?) {
                widget.onTransportConfirmed?.call(change);
              }
              Navigator.pop(context, ready);
            },
            child: Text(
              creating
                  ? l.addAction
                  : widget.copy
                  ? l.saveCopy
                  : l.saveAction,
            ),
          )
        else if (stage == _Stage.fields ||
            stage == _Stage.source && sourceVisible)
          FilledButton(
            key: const Key('manual-review'),
            onPressed: _review,
            child: Text(l.wizardCheck),
          ),
      ],
    );
  }
}
