import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:pvpnass/data/import/manual_profile_codec.dart';
import 'package:pvpnass/data/parsers/link_parser.dart';
import 'package:pvpnass/data/parsers/text_codecs.dart';
import 'package:pvpnass/data/parsers/wireguard_config.dart';
import 'package:pvpnass/data/subscription/fallback_url.dart';
import 'package:pvpnass/data/subscription/subscription_parser.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';

/// Только названия полей. Даже сообщение об ошибке не содержит введённого значения.
enum ProfileField {
  name,
  address,
  port,
  id,
  user,
  password,
  method,
  flow,
  network,
  security,
  sni,
  fingerprint,
  alpn,
  publicKey,
  shortId,
  spiderX,
  path,
  host,
  service,
  authority,
  mode,
  seed,
  header,
  obfsPassword,
  hopPorts,
  hopInterval,
  up,
  down,
  privateKey,
  peerKey,
  sharedKey,
  addresses,
  allowedIPs,
  dns,
  mtu,
  keepAlive,
  reserved;

  bool get secret => const {
    id,
    user,
    password,
    publicKey,
    shortId,
    spiderX,
    seed,
    obfsPassword,
    path,
    service,
    privateKey,
    peerKey,
    sharedKey,
  }.contains(this);

  bool get number =>
      const {port, hopInterval, up, down, mtu, keepAlive}.contains(this);
}

enum ProfileProblem {
  missing,
  invalid,
  address,
  port,
  credential,
  wireguard,
  roundTrip,
  protocol,
}

class ProfileError implements Exception {
  const ProfileError(this.problem, [this.field, this.issue]);
  final ProfileProblem problem;
  final ProfileField? field;
  final NodeIssue? issue;
  @override
  String toString() => 'ProfileError(${problem.name}, ${field?.name})';
}

/// Временная форма. Данные не отправляются на сервер, не сохраняются
/// как черновик и не записываются при переключении шагов.
final class ManualProfile {
  ManualProfile(this.protocol) {
    values.addAll({
      ProfileField.port: switch (protocol) {
        ProxyProtocol.wireguard => '51820',
        ProxyProtocol.socks => '1080',
        ProxyProtocol.http => '8080',
        ProxyProtocol.shadowsocks => '8388',
        _ => '443',
      },
      ProfileField.network: 'tcp',
      ProfileField.security: protocol == ProxyProtocol.http ? 'none' : 'tls',
      ProfileField.method: protocol == ProxyProtocol.shadowsocks
          ? 'aes-256-gcm'
          : 'auto',
      ProfileField.allowedIPs: '0.0.0.0/0, ::/0',
    });
  }

  final ProxyProtocol protocol;
  final values = <ProfileField, String>{};
  ServerNode? _original;
  LinkNode? _source;
  Map<ProfileField, String>? _before;
  bool get editing => _original != null;
  bool get unchanged => editing && mapEquals(_before, values);
  bool get hasStream => const {
    ProxyProtocol.vless,
    ProxyProtocol.vmess,
    ProxyProtocol.trojan,
  }.contains(protocol);
  static const _networks = ['tcp', 'ws', 'grpc', 'httpupgrade', 'xhttp', 'kcp'];
  static const ssMethods = [
    'aes-128-gcm',
    'aes-256-gcm',
    'chacha20-ietf-poly1305',
    'xchacha20-ietf-poly1305',
    '2022-blake3-aes-128-gcm',
    '2022-blake3-aes-256-gcm',
    '2022-blake3-chacha20-poly1305',
  ];
  static const vmessMethods = [
    'auto',
    'aes-128-gcm',
    'chacha20-poly1305',
    'none',
    'zero',
  ];

  static ManualProfile? fromNode(ServerNode node) {
    final link = switch (node) {
      final LinkNode n => n,
      final XrayJsonNode n => ManualProfileCodec.simpleHttp(n),
    };
    if (link == null || !link.isSupported) return null;
    final outbound = link.outbound;
    final st = outbound.stream;
    final sec = st.security;
    final form = ManualProfile(outbound.protocol)
      .._source = link
      .._original = node;
    final raw = <ProfileField, Object?>{
      ProfileField.name: link.name,
      ProfileField.address: outbound.address,
      ProfileField.port: outbound.port,
      ProfileField.network: st.network.linkName,
      ProfileField.security: sec.type.xrayName,
      ProfileField.sni: sec.serverName,
      ProfileField.fingerprint: sec.fingerprint,
      ProfileField.alpn: sec.alpn.join(','),
      ProfileField.publicKey: sec.publicKey,
      ProfileField.shortId: sec.shortId,
      ProfileField.spiderX: sec.spiderX,
      ProfileField.path: st.path,
      ProfileField.host: st.host,
      ProfileField.service: st.serviceName,
      ProfileField.authority: st.authority,
      ProfileField.mode: st.mode,
      ProfileField.header: st.headerType,
      ProfileField.seed: st.seed,
    };
    switch (outbound.settings) {
      case final VlessSettings s:
        raw[ProfileField.id] = s.id;
        raw[ProfileField.flow] = s.flow;
      case final VmessSettings s:
        raw[ProfileField.id] = s.id;
        raw[ProfileField.method] = s.security;
      case final TrojanSettings s:
        raw[ProfileField.password] = s.password;
      case final ShadowsocksSettings s:
        raw[ProfileField.password] = s.password;
        raw[ProfileField.method] = s.method;
      case final Hysteria2Settings s:
        raw.addAll({
          ProfileField.password: s.auth,
          ProfileField.obfsPassword: s.obfsPassword,
          ProfileField.hopPorts: s.hopPorts,
          ProfileField.hopInterval: s.hopInterval,
          ProfileField.up: s.upMbps,
          ProfileField.down: s.downMbps,
        });
      case final WireguardSettings s:
        raw.addAll({
          ProfileField.privateKey: s.secretKey,
          ProfileField.peerKey: s.publicKey,
          ProfileField.sharedKey: s.preSharedKey,
          ProfileField.addresses: s.addresses.join(', '),
          ProfileField.allowedIPs: s.allowedIPs.join(', '),
          ProfileField.dns: s.dns.join(', '),
          ProfileField.mtu: s.mtu,
          ProfileField.keepAlive: s.keepAlive,
          ProfileField.reserved: s.reserved.join(', '),
        });
      case SocksSettings(:final user, :final pass) ||
          HttpSettings(:final user, :final pass):
        raw[ProfileField.user] = user;
        raw[ProfileField.password] = pass;
    }
    form.values
      ..clear()
      ..addAll({
        for (final e in raw.entries)
          if (e.value != null) e.key: e.value!.toString(),
      });
    form._before = Map.of(form.values);
    return form;
  }

  String value(ProfileField f) => values[f] ?? '';
  void change(ProfileField field, String value) {
    values[field] = value;
    if (field == ProfileField.network && !locked(field)) {
      if (!choices(ProfileField.security)!
          .contains(this.value(ProfileField.security))) {
        values[ProfileField.security] = 'tls';
      }
      const [
        ProfileField.mode,
        ProfileField.header,
        ProfileField.flow,
      ].forEach(values.remove);
    }
    if (field == ProfileField.security && !locked(field) && value == 'none') {
      values.remove(ProfileField.flow);
    }
  }

  List<ProfileField> get credentials => switch (protocol) {
    ProxyProtocol.vless => [ProfileField.id],
    ProxyProtocol.vmess => [ProfileField.id, ProfileField.method],
    ProxyProtocol.shadowsocks => [ProfileField.method, ProfileField.password],
    ProxyProtocol.trojan || ProxyProtocol.hysteria2 => [ProfileField.password],
    ProxyProtocol.wireguard => [
      ProfileField.privateKey,
      ProfileField.peerKey,
      ProfileField.addresses,
      ProfileField.allowedIPs,
    ],
    ProxyProtocol.socks ||
    ProxyProtocol.http => [ProfileField.user, ProfileField.password],
  };

  List<ProfileField> get transport => [
    if (hasStream) ...[
      ProfileField.network,
      if (value(ProfileField.network) == 'tcp' ||
          value(ProfileField.network) == 'kcp')
        ProfileField.header,
      if (value(ProfileField.network) == 'kcp') ProfileField.seed,
      if (value(ProfileField.network) == 'grpc') ...[
        ProfileField.service,
        ProfileField.authority,
        ProfileField.mode,
      ],
      if (const {
            'ws',
            'httpupgrade',
            'xhttp',
          }.contains(value(ProfileField.network)) ||
          value(ProfileField.network) == 'tcp' &&
              value(ProfileField.header) == 'http') ...[
        ProfileField.host,
        ProfileField.path,
      ],
      if (value(ProfileField.network) == 'xhttp') ProfileField.mode,
    ],
    if (hasStream || protocol == ProxyProtocol.http) ProfileField.security,
    if (hasStream && value(ProfileField.security) != 'none' ||
        protocol == ProxyProtocol.hysteria2 ||
        protocol == ProxyProtocol.http &&
            value(ProfileField.security) == 'tls') ...[
      ProfileField.sni,
      if (protocol != ProxyProtocol.http) ProfileField.fingerprint,
      if (value(ProfileField.security) == 'reality') ...[
        ProfileField.publicKey,
        ProfileField.shortId,
        ProfileField.spiderX,
      ] else if (protocol != ProxyProtocol.http)
        ProfileField.alpn,
      if (protocol == ProxyProtocol.vless &&
          value(ProfileField.network) == 'tcp' &&
          value(ProfileField.header) != 'http')
        ProfileField.flow,
    ],
    if (protocol == ProxyProtocol.hysteria2) ...[
      ProfileField.obfsPassword,
      ProfileField.hopPorts,
      ProfileField.hopInterval,
      ProfileField.up,
      ProfileField.down,
    ],
    if (protocol == ProxyProtocol.wireguard) ...[
      ProfileField.sharedKey,
      ProfileField.dns,
      ProfileField.mtu,
      ProfileField.keepAlive,
      ProfileField.reserved,
    ],
  ];

  List<String>? choices(ProfileField field) => switch (field) {
    ProfileField.network => _networks,
    ProfileField.fingerprint => fingerprints,
    ProfileField.security =>
      protocol == ProxyProtocol.http
          ? ['none', 'tls']
          : [
              'tls',
              if (const {
                'tcp',
                'grpc',
                'xhttp',
              }.contains(value(ProfileField.network)))
                'reality',
              'none',
            ],
    ProfileField.header =>
      value(ProfileField.network) == 'tcp'
          ? ['', 'http']
          : ['', 'srtp', 'utp', 'wechat-video', 'dtls', 'wireguard', 'dns'],
    ProfileField.mode =>
      value(ProfileField.network) == 'grpc'
          ? ['', 'multi']
          : ['', 'auto', 'packet-up', 'stream-up', 'stream-one'],
    ProfileField.flow => ['', 'xtls-rprx-vision', 'xtls-rprx-vision-udp443'],
    ProfileField.method =>
      protocol == ProxyProtocol.shadowsocks ? ssMethods : vmessMethods,
    _ => null,
  };
  // В простом профиле режимы можно менять прямо в форме. Переключение
  // транспорта с готовыми заголовками, масками или полями другого
  // транспорта могло бы незаметно изменить смысл оригинала.
  bool locked(ProfileField field) {
    final old = _source;
    if (old == null ||
        !const {
          ProfileField.network,
          ProfileField.security,
          ProfileField.header,
        }.contains(field)) {
      return false;
    }
    final settings = old.outbound.settings;
    if (old.extra.isNotEmpty ||
        settings is VlessSettings &&
            (settings.flow != null || settings.encryption != 'none')) {
      return true;
    }
    final stream = old.outbound.stream;
    if (field == ProfileField.security) {
      return stream.finalmask != null ||
          stream.security != SecurityOptions(type: stream.security.type);
    }
    return stream.security.type == SecurityType.reality ||
        stream !=
            StreamSettings(network: stream.network, security: stream.security);
  }

  bool mandatory(ProfileField field) => switch (field) {
    ProfileField.address ||
    ProfileField.port ||
    ProfileField.id ||
    ProfileField.privateKey ||
    ProfileField.peerKey => true,
    ProfileField.allowedIPs || ProfileField.addresses => !editing,
    ProfileField.password =>
      protocol == ProxyProtocol.trojan ||
          protocol == ProxyProtocol.shadowsocks ||
          ((protocol == ProxyProtocol.socks ||
                  protocol == ProxyProtocol.http) &&
              value(ProfileField.user).isNotEmpty),
    ProfileField.user => value(ProfileField.password).isNotEmpty,
    ProfileField.publicKey ||
    ProfileField.sni => value(ProfileField.security) == 'reality',
    _ => false,
  };

  String? _read(ProfileField f) {
    final raw = value(f);
    if (raw.length > 2048 ||
        RegExp(r'[\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]')
            .hasMatch(raw)) {
      throw ProfileError(ProfileProblem.invalid, f);
    }
    if (f.secret && raw.trim() != raw) {
      throw ProfileError(ProfileProblem.credential, f);
    }
    final v = raw.trim();
    if (v.isEmpty && mandatory(f)) {
      throw ProfileError(ProfileProblem.missing, f);
    }
    return v.isEmpty ? null : v;
  }

  int? _int(ProfileField f, int min, int max) {
    final v = _read(f);
    if (v == null) return null;
    final n = int.tryParse(v);
    if (n == null || n < min || n > max || '$n' != v) {
      throw ProfileError(
        f == ProfileField.port ? ProfileProblem.port : ProfileProblem.invalid,
        f,
      );
    }
    return n;
  }

  String? _hostname(ProfileField f) {
    var v = _read(f);
    if (v == null) return null;
    if (v.startsWith('[') && v.endsWith(']') && v.contains(':')) {
      v = v.substring(1, v.length - 1);
    }
    final ip = InternetAddress.tryParse(v);
    if (ip != null &&
        !v.contains('%') &&
        !ip.isMulticast &&
        ip.rawAddress.any((b) => b != 0)) {
      return v;
    }
    if (v.length > 253 ||
        RegExp(r'^[0-9.]+$').hasMatch(v) ||
        v
            .split('.')
            .any(
              (part) =>
                  !RegExp(r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$')
                      .hasMatch(part),
            )) {
      throw ProfileError(ProfileProblem.address, f);
    }
    return v;
  }

  String _id() {
    final id = _read(ProfileField.id)!;
    if (id == _before?[ProfileField.id]) return id;
    if (!RegExp(r'^[\da-fA-F]{8}(?:-[\da-fA-F]{4}){3}-[\da-fA-F]{12}$')
            .hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000') {
      throw const ProfileError(ProfileProblem.credential, ProfileField.id);
    }
    return id;
  }

  ProtocolSettings _settings(String address, int port) {
    final old = _source?.outbound.settings;
    switch (protocol) {
      case ProxyProtocol.vless:
        final prev = old as VlessSettings?;
        return ProtocolSettings.vless(
          id: _id(),
          encryption: prev?.encryption ?? 'none',
          flow: transport.contains(ProfileField.flow)
              ? _read(ProfileField.flow)
              : prev?.flow,
        );
      case ProxyProtocol.vmess:
        return ProtocolSettings.vmess(
          id: _id(),
          security: value(ProfileField.method),
          alterId: (old as VmessSettings?)?.alterId ?? 0,
        );
      case ProxyProtocol.trojan:
        return ProtocolSettings.trojan(password: _read(ProfileField.password)!);
      case ProxyProtocol.shadowsocks:
        final method = value(ProfileField.method);
        final password = _read(ProfileField.password)!;
        if (method.startsWith('2022-')) {
          final length = method.contains('aes-128') ? 16 : 32;
          for (final part in password.split(':')) {
            if (TextCodecs.base64Bytes(part)?.length != length) {
              throw const ProfileError(
                ProfileProblem.credential,
                ProfileField.password,
              );
            }
          }
        }
        final previous = old as ShadowsocksSettings?;
        return ProtocolSettings.shadowsocks(
          method: method,
          password: password,
          plugin: previous?.plugin,
          pluginOptions: previous?.pluginOptions,
        );
      case ProxyProtocol.hysteria2:
        final prev = old as Hysteria2Settings?;
        final obfs = _read(ProfileField.obfsPassword);
        final ports = _read(ProfileField.hopPorts);
        final interval = _int(ProfileField.hopInterval, 5, 86400);
        if (ports == null && interval != null) {
          throw const ProfileError(
            ProfileProblem.missing,
            ProfileField.hopPorts,
          );
        }
        if (prev?.obfs != null &&
            prev!.obfs != 'salamander' &&
            obfs != prev.obfsPassword) {
          throw const ProfileError(ProfileProblem.roundTrip);
        }
        return ProtocolSettings.hysteria2(
          auth: _read(ProfileField.password) ?? '',
          obfs: obfs == prev?.obfsPassword
              ? prev?.obfs
              : obfs == null
              ? null
              : 'salamander',
          obfsPassword: obfs,
          hopPorts: ports,
          hopInterval: interval,
          upMbps: _int(ProfileField.up, 0, 100000),
          downMbps: _int(ProfileField.down, 0, 100000),
        );
      case ProxyProtocol.wireguard:
        final local = _read(ProfileField.addresses);
        final allowed = _read(ProfileField.allowedIPs);
        if ((local == null &&
                (_before?[ProfileField.addresses] ?? '').isNotEmpty) ||
            (allowed == null &&
                (_before?[ProfileField.allowedIPs] ?? '').isNotEmpty)) {
          throw const ProfileError(ProfileProblem.wireguard);
        }
        final fields = <String, String?>{
          'PrivateKey': _read(ProfileField.privateKey),
          'Address': local ?? '172.16.0.2/32',
          'MTU': _read(ProfileField.mtu),
          'DNS': _read(ProfileField.dns),
          'PublicKey': _read(ProfileField.peerKey),
          'PresharedKey': _read(ProfileField.sharedKey),
          'AllowedIPs': allowed ?? '0.0.0.0/0, ::/0',
          'PersistentKeepalive': _read(ProfileField.keepAlive),
        };
        if (fields.values.any((v) => v?.contains('#') ?? false)) {
          throw const ProfileError(ProfileProblem.wireguard);
        }
        final text = [
          '[Interface]',
          for (final key in ['PrivateKey', 'Address', 'MTU', 'DNS'])
            if (fields[key] != null) '$key=${fields[key]}',
          '[Peer]',
          for (final key in [
            'PublicKey',
            'PresharedKey',
            'AllowedIPs',
            'PersistentKeepalive',
          ])
            if (fields[key] != null) '$key=${fields[key]}',
          'Endpoint=${address.contains(':') ? '[$address]' : address}:$port',
        ].join('\n');
        final data = <int>[];
        final reserved = _read(ProfileField.reserved);
        if (reserved != null) {
          for (final part in reserved.split(',')) {
            final n = int.tryParse(part.trim());
            if (n == null || n < 0 || n > 255) {
              throw const ProfileError(
                ProfileProblem.invalid,
                ProfileField.reserved,
              );
            }
            data.add(n);
          }
          if (data.length != 3) {
            throw const ProfileError(
              ProfileProblem.invalid,
              ProfileField.reserved,
            );
          }
        }
        try {
          final result = LinkParser.parse(WireguardConfig.toLink(text));
          if (result is! LinkParsed) {
            throw const ProfileError(ProfileProblem.wireguard);
          }
          final settings = result.node.outbound.settings as WireguardSettings;
          return settings.copyWith(
            addresses: local == null ? const [] : settings.addresses,
            allowedIPs: allowed == null ? const [] : settings.allowedIPs,
            reserved: data,
          );
        } on FormatException {
          throw const ProfileError(ProfileProblem.wireguard);
        }
      case ProxyProtocol.socks:
      case ProxyProtocol.http:
        final user = _read(ProfileField.user);
        final password = _read(ProfileField.password);
        if (user?.contains(':') ?? false) {
          throw const ProfileError(ProfileProblem.invalid, ProfileField.user);
        }
        return protocol == ProxyProtocol.socks
            ? ProtocolSettings.socks(user: user, pass: password)
            : ProtocolSettings.http(user: user, pass: password);
    }
  }

  SecurityOptions _security(SecurityOptions old, Set<ProfileField> visible) {
    final type = protocol == ProxyProtocol.hysteria2
        ? SecurityType.tls
        : SecurityType.values.singleWhere(
            (t) => t.xrayName == value(ProfileField.security),
          );
    if (type == SecurityType.none) return old.copyWith(type: type);
    final sni = _hostname(ProfileField.sni);
    final fp = visible.contains(ProfileField.fingerprint)
        ? _read(ProfileField.fingerprint)
        : old.fingerprint;
    if (fp != null && fp != old.fingerprint && !fingerprints.contains(fp)) {
      throw const ProfileError(
        ProfileProblem.invalid,
        ProfileField.fingerprint,
      );
    }
    var sec = old.copyWith(type: type, serverName: sni, fingerprint: fp);
    if (type == SecurityType.reality) {
      final key = _read(ProfileField.publicKey)!;
      final sid = _read(ProfileField.shortId);
      final spider = _read(ProfileField.spiderX);
      if (key != old.publicKey &&
          (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(key) ||
              TextCodecs.base64Bytes(key)?.length != 32)) {
        throw const ProfileError(
          ProfileProblem.credential,
          ProfileField.publicKey,
        );
      }
      if (sid != null &&
          sid != old.shortId &&
          !RegExp(r'^(?:[\da-fA-F]{2}){1,8}$').hasMatch(sid)) {
        throw const ProfileError(
          ProfileProblem.credential,
          ProfileField.shortId,
        );
      }
      if (spider != null && !spider.startsWith('/') && spider != old.spiderX) {
        throw const ProfileError(ProfileProblem.invalid, ProfileField.spiderX);
      }
      sec = sec.copyWith(publicKey: key, shortId: sid, spiderX: spider);
    } else if (visible.contains(ProfileField.alpn)) {
      final alpn =
          _read(ProfileField.alpn)?.split(',').map((v) => v.trim()).toList() ??
          <String>[];
      if (alpn.length > 16 ||
          alpn.any((v) => !RegExp(r'^[\x21-\x7e]{1,255}$').hasMatch(v)) ||
          protocol == ProxyProtocol.hysteria2 &&
              alpn.isNotEmpty &&
              !alpn.contains('h3')) {
        throw const ProfileError(ProfileProblem.invalid, ProfileField.alpn);
      }
      sec = sec.copyWith(alpn: alpn);
    }
    return sec;
  }

  static const fingerprints = [
    '',
    'chrome',
    'firefox',
    'safari',
    'ios',
    'android',
    'edge',
    '360',
    'qq',
    'random',
    'randomized',
  ];

  StreamSettings _stream() {
    final old = _source?.outbound.stream ?? const StreamSettings();
    if (!hasStream &&
        protocol != ProxyProtocol.http &&
        protocol != ProxyProtocol.hysteria2) {
      return old;
    }
    final visible = transport.toSet();
    String? read(ProfileField field, String? before) =>
        visible.contains(field) ? _read(field) : before;
    final network = protocol == ProxyProtocol.hysteria2
        ? TransportType.hysteria
        : TransportType.values.singleWhere(
            (t) => t.linkName == value(ProfileField.network),
          );
    final host = read(ProfileField.host, old.host);
    final authority = read(ProfileField.authority, old.authority);
    final path = read(ProfileField.path, old.path);
    for (final (field, v, prior) in [
      (ProfileField.host, host, old.host),
      (ProfileField.authority, authority, old.authority),
    ]) {
      if (v != null &&
          v != prior &&
          (!RegExp(r'^[a-zA-Z0-9.:\[\],_-]+$').hasMatch(v) ||
              (network != TransportType.raw && v.contains(',')))) {
        throw ProfileError(ProfileProblem.invalid, field);
      }
    }
    if (path != old.path && path != null && !path.startsWith('/')) {
      throw const ProfileError(ProfileProblem.invalid, ProfileField.path);
    }
    return old.copyWith(
      network: network,
      security: _security(old.security, visible),
      host: host,
      path: path,
      authority: authority,
      mode: read(ProfileField.mode, old.mode),
      headerType: read(ProfileField.header, old.headerType),
      serviceName: read(ProfileField.service, old.serviceName),
      seed: read(ProfileField.seed, old.seed),
    );
  }

  /// Проходим весь путь сохранения до записи в базу. Другие, даже
  /// неизвестные мастеру, параметры должны остаться в исходном документе.
  ServerNode finish() {
    if (unchanged) return _original!;
    try {
      final address = _hostname(ProfileField.address)!;
      final port = _int(ProfileField.port, 1, 65535)!;
      final name =
          _read(ProfileField.name) ??
          (address.contains(':') ? '[$address]:$port' : '$address:$port');
      if (name.length > 128 ||
          FallbackUrl.label(name) == null ||
          const EntryRules().isSeparator(name) ||
          RegExp(
            r'(?:token|secret|password|authorization)\s*[:=]',
            caseSensitive: false,
          ).hasMatch(name)) {
        throw const ProfileError(ProfileProblem.invalid, ProfileField.name);
      }
      for (final f in [...credentials, ...transport]) {
        final options = choices(f);
        if (options != null &&
            !options.contains(value(f)) &&
            value(f) != _before?[f]) {
          throw ProfileError(ProfileProblem.invalid, f);
        }
        if (locked(f) && value(f) != (_before?[f] ?? '')) {
          throw const ProfileError(ProfileProblem.roundTrip);
        }
      }
      final settings = _settings(address, port);
      final outbound = ProxyOutbound(
        address: address,
        port: port,
        settings: settings,
        stream: _stream(),
      );
      final candidate = LinkNode(
        name: name,
        outbound: outbound,
        rawSource: '',
        extra: _source?.extra ?? const {},
      );
      final raw = ManualProfileCodec.encode(_source, candidate);
      final parsed = SubscriptionParser.parse(raw);
      if (parsed.entries.length != 1 ||
          parsed.nodes.length != 1 ||
          parsed.failures.isNotEmpty ||
          parsed.duplicatesRemoved != 0) {
        throw const ProfileError(ProfileProblem.roundTrip);
      }
      final node = parsed.nodes.single.node;
      final readBack = switch (node) {
        final LinkNode n => n,
        final XrayJsonNode n => ManualProfileCodec.simpleHttp(n),
      };
      if (readBack == null ||
          readBack.name != name ||
          outbound != readBack.outbound ||
          !mapEquals(readBack.extra, candidate.extra)) {
        throw const ProfileError(ProfileProblem.roundTrip);
      }
      for (final issue in readBack.issues) {
        if (issue.blocking) {
          throw ProfileError(ProfileProblem.protocol, null, issue);
        }
      }
      return node;
    } on ProfileError {
      rethrow;
    } on Object {
      // У FormatException и JSON-исключений есть исходный документ.
      // Его нельзя отправлять в интерфейс или журнал.
      throw const ProfileError(ProfileProblem.roundTrip);
    }
  }
}
