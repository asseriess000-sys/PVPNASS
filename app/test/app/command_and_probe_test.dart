import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/settings/probe_settings.dart';
import 'package:pvpnass/features/settings/app_commands.dart';
import 'package:pvpnass/main.dart' as app;

void main() {
  test('Cold links do not count as a normal automatic launch', () {
    expect(app.fromExternalAction([]), isFalse);
    expect(app.fromExternalAction(['--from-tile']), isTrue);
    expect(app.fromExternalAction(['PVPNASS://status']), isTrue);
    expect(app.fromExternalAction(['--flag', 'pvpnass://unknown']), isTrue);
    expect(app.fromExternalAction(['--foo=pvpnass://start']), isFalse);
  });
  test('only documented commands and exact destinations are accepted', () {
    for (final item in {
      AppCommand.connect: ['connect', 'open/'],
      AppCommand.disconnect: ['disconnect/', 'close'],
      AppCommand.toggle: ['toggle'],
      AppCommand.status: ['status', 'status/'],
      AppCommand.pause: ['routing/off'],
      AppCommand.route: ['routing/add/e30=', 'routing/onadd/e30='],
      AppCommand.add: [
        'add?url=https%3A%2F%2Fexample.invalid',
        'import/e30%3D',
      ],
    }.entries) {
      for (final suffix in item.value) {
        expect(AppCommand.parse(Uri.parse('pvpnass://$suffix')), item.key);
      }
    }
    for (final invalid in [
      'https://connect',
      'happ://toggle',
      'incy://connect',
      'pvpnass:connect',
      'pvpnass://toggle:123',
      'pvpnass://user@disconnect',
      'pvpnass://open/foo',
      'pvpnass://status?callback=https://example.invalid',
      'pvpnass://status#foo',
      'pvpnass://status/view',
      'pvpnass://status_without_ui',
      'pvpnass://close?target=a',
      'pvpnass://open#fragment',
      'pvpnass://connect_without_ui',
      'pvpnass://routing/onadd/',
      'pvpnass://routing/clear',
      'pvpnass://routing/off?ok',
      'pvpnass://add/${'x' * (1024 * 1024)}',
    ]) {
      expect(AppCommand.parse(Uri.parse(invalid)), isNull);
    }
  });

  test(
    'custom reference addresses only accept plain HTTPS public hostnames',
    () {
      for (final url in [
        'https://example.org',
        'https://ping.example.org/small-204',
        'https://a.example.com/a~b_1.txt',
      ]) {
        expect(ProbeSettings.validTarget(url), isTrue, reason: url);
      }
      for (final url in [
        'http://example.org',
        'https://example.org:8080',
        'https://user@example.com',
        'https://example.org/a?auth=test',
        'https://localhost',
        'https://[::1]',
        'https://demo.local',
        'https://127.0.0.1',
        'https://a.lan',
        'https://a.internal',
        'https://foo.localhost',
        'https://router.home.arpa',
        'https://a.com/a#b',
        'https://a.com/%0a',
        'https://-a.com',
        'https://a.com/abc\nheader',
        'https://a.com/${'x' * 512}',
      ]) {
        expect(ProbeSettings.validTarget(url), isFalse, reason: url);
      }
    },
  );

  test(
    'probe timeouts and target survive reload with conservative defaults',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await ProbeSettings.save(
        db,
        ProbeSettings.service,
        'https://example.org/204',
      );
      for (final n in [1, 5, 11, 15, 20, 0, -1, 21]) {
        await ProbeSettings.save(db, ProbeSettings.timeout, '$n');
        final options = await ProbeSettings.read(db);
        expect(options.service, 'https://example.org/204');
        expect(options.timeout, n < 1 || n > 20 ? 10 : n);
      }
      await db.settingsDao.put(ProbeSettings.service, 'http://127.0.0.1');
      expect((await ProbeSettings.read(db)).service, 'google');
    },
  );
}
