import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

// У каждого кода ошибки — непустой заголовок и подсказка на обоих языках,
// и тексты разных ошибок не совпадают (не скопировали по ошибке).
void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    group('язык ${locale.languageCode}', () {
      late AppLocalizations l;
      setUpAll(() async => l = await AppLocalizations.delegate.load(locale));

      test('ошибки подписки', () {
        final titles = <String>{};
        for (final code in SubscriptionFailureCode.values) {
          final t = subscriptionFailureText(
            l,
            SubscriptionFailure(code, httpStatus: 418),
          );
          expect(t.title.trim(), isNotEmpty, reason: code.name);
          expect(t.action.trim(), isNotEmpty, reason: code.name);
          expect(titles.add(t.title), isTrue, reason: 'повтор: ${code.name}');
        }
        expect(
          subscriptionFailureText(
            l,
            const SubscriptionFailure(
              SubscriptionFailureCode.httpError,
              httpStatus: 418,
            ),
          ).title,
          contains('418'),
        );
      });

      test('проблемы узлов и импорта', () {
        expect(
          NodeIssue.values.map((i) => nodeIssueText(l, i)).toSet(),
          hasLength(NodeIssue.values.length),
        );
        for (final code in ImportFailureCode.values) {
          final t = importFailureText(l, code);
          expect(t.title, isNotEmpty);
          expect(t.action, isNotEmpty);
        }
      });
    });
  }

  test('русский текст действительно русский', () async {
    final ru = await AppLocalizations.delegate.load(const Locale('ru'));
    expect(
      subscriptionFailureText(
        ru,
        const SubscriptionFailure(SubscriptionFailureCode.hwidLimitReached),
      ).title,
      'Достигнут лимит устройств',
    );
  });
}
