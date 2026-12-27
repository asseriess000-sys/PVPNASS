import 'package:flutter_test/flutter_test.dart';

import '../../support/offline_xray_check.dart';

void main() {
  test('ordinary local proxy uses offline core test', () {
    expect(
      offlineXrayCheck({
        'inbounds': [
          {'protocol': 'socks'},
        ],
      }, 'node.json'),
      ['run', '-test', '-c', 'node.json'],
    );
  });
  for (final section in ['inbounds', 'outbounds']) {
    for (final protocol in ['tun', 'wireguard']) {
      test('$protocol in $section only permits conversion', () {
        expect(
          offlineXrayCheck({
            section: [
              {'protocol': 'socks'},
              {'protocol': protocol},
            ],
          }, 'node.json'),
          ['convert', 'pb', '-outpbfile', 'node.json.pb', 'node.json'],
        );
      });
    }
  }
}
