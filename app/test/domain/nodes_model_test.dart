import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/hwid/device_identity.dart';
import 'package:pvpnass/domain/nodes/node_name.dart';
import 'package:pvpnass/domain/nodes/proxy_outbound.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';

void main() {
  group('NodeName (имена из панели — только для показа и сортировки)', () {
    test('флаги → коды стран, по порядку; двойной флаг', () {
      final n = NodeName.parse('  🇺🇸🇩🇪 "Двойной" узел');
      expect(n.countryCodes, ['US', 'DE']);
      expect(n.primaryCountry, 'US');
      expect(n.display, '🇺🇸🇩🇪 "Двойной" узел');
      expect(n.sortKey, 'двойной узел');
      expect(n.original, '  🇺🇸🇩🇪 "Двойной" узел');
    });

    test('эмодзи-украшения и стрелки не влияют на сортировку', () {
      expect(NodeName.parse('🎯 Автовыбор VPN').sortKey, 'автовыбор vpn');
      expect(
        NodeName.parse('🇫🇲 ⬇️⬇️ ОБХОД  «БС»  НИЖЕ ⬇️⬇️').sortKey,
        'обход бс ниже',
      );
      expect(
        NodeName.parse('Германия ⚡ HTTPUpgrade').sortKey,
        'германия httpupgrade',
      );
    });

    test('без флагов и одиночная «буква-флаг» не превращается в страну', () {
      final plain = NodeName.parse('Server 1');
      expect(plain.countryCodes, isEmpty);
      expect(plain.primaryCountry, isNull);
      expect(NodeName.parse('🇳 one').countryCodes, isEmpty);
    });
  });

  group('модели', () {
    test('протокол и «учётка» для каждого вида настроек', () {
      const cases = <(ProtocolSettings, ProxyProtocol, String)>[
        (ProtocolSettings.vless(id: 'u'), ProxyProtocol.vless, 'u'),
        (ProtocolSettings.vmess(id: 'v'), ProxyProtocol.vmess, 'v'),
        (ProtocolSettings.trojan(password: 'p'), ProxyProtocol.trojan, 'p'),
        (
          ProtocolSettings.shadowsocks(method: 'm', password: 'p'),
          ProxyProtocol.shadowsocks,
          'm:p',
        ),
        (ProtocolSettings.hysteria2(auth: 'a'), ProxyProtocol.hysteria2, 'a'),
        (
          ProtocolSettings.wireguard(secretKey: 's', publicKey: 'k'),
          ProxyProtocol.wireguard,
          's',
        ),
        (ProtocolSettings.socks(user: 'u'), ProxyProtocol.socks, 'u:'),
        (ProtocolSettings.http(pass: 'p'), ProxyProtocol.http, ':p'),
      ];
      for (final (s, protocol, credential) in cases) {
        expect(s.protocol, protocol);
        expect(s.credential, credential);
      }
      expect(ProxyProtocol.hysteria2.xrayName, 'hysteria');
      expect(TransportType.http2.isSupported, isFalse);
      expect(TransportType.xhttp.isSupported, isTrue);
    });

    test('JSON-узел всегда «поддерживается», сводка — своя', () {
      const summary = NodeSummary(
        protocol: 'trojan',
        address: 'j.example.com',
        port: 443,
      );
      const node = ServerNode.xrayJson(
        name: 'J',
        config: {},
        mainOutbound: {},
        outboundSummary: summary,
        rawSource: '{}',
      );
      expect(node.isSupported, isTrue);
      expect(node.summary, summary);
    });

    test('ParsedSubscription разделяет серверы и разделители', () {
      const p = ParsedSubscription(
        format: SubscriptionFormat.plainLinks,
        entries: [
          SubscriptionEntry.separator(
            title: 'S',
            kind: SeparatorKind.section,
            stableKey: 's',
          ),
        ],
      );
      expect(p.nodes, isEmpty);
      expect(p.separators.single.title, 'S');
    });
  });

  group('запасной источник сведений об устройстве (до Этапа 4)', () {
    test('нет системного ID и модели; имя ОС по-человечески', () async {
      const source = GenericDeviceInfoSource();
      expect(await source.machineId(), isNull);
      expect(await source.model(), isNull);
      expect(source.osName, isNotEmpty);
      expect(source.osVersion, isNotEmpty);
      expect(GenericDeviceInfoSource.osNameFor('android'), 'Android');
      expect(GenericDeviceInfoSource.osNameFor('ios'), 'iOS');
      expect(GenericDeviceInfoSource.osNameFor('linux'), 'Linux');
      expect(GenericDeviceInfoSource.osNameFor('macos'), 'macOS');
      expect(GenericDeviceInfoSource.osNameFor('windows'), 'Windows');
      expect(GenericDeviceInfoSource.osNameFor('fuchsia'), 'fuchsia');
    });
  });
}
