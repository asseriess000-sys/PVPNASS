import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/domain/nodes/server_node.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';

/// Понятный текст ошибки: что случилось ([title]) и что делать ([action])
/// — принцип №3 плана. Сами тексты лежат в ARB (RU/EN).
class FailureText {
  const FailureText(this.title, this.action);
  final String title;
  final String action;
}

/// Код ошибки подписки → текст на языке интерфейса.
/// `switch` без `default`: если появится новый код, компилятор потребует
/// добавить для него текст — забыть невозможно.
FailureText subscriptionFailureText(
  AppLocalizations l,
  SubscriptionFailure failure,
) => switch (failure.code) {
  SubscriptionFailureCode.invalidUrl => FailureText(
    l.failSubInvalidUrlTitle,
    l.failSubInvalidUrlAction,
  ),
  SubscriptionFailureCode.noConnection => FailureText(
    l.failSubNoConnectionTitle,
    l.failSubNoConnectionAction,
  ),
  SubscriptionFailureCode.dnsFailure => FailureText(
    l.failSubDnsFailureTitle,
    l.failSubDnsFailureAction,
  ),
  SubscriptionFailureCode.timeout => FailureText(
    l.failSubTimeoutTitle,
    l.failSubTimeoutAction,
  ),
  SubscriptionFailureCode.tlsError => FailureText(
    l.failSubTlsErrorTitle,
    l.failSubTlsErrorAction,
  ),
  SubscriptionFailureCode.notFound => FailureText(
    l.failSubNotFoundTitle,
    l.failSubNotFoundAction,
  ),
  SubscriptionFailureCode.forbidden => FailureText(
    l.failSubForbiddenTitle,
    l.failSubForbiddenAction,
  ),
  SubscriptionFailureCode.rateLimited => FailureText(
    l.failSubRateLimitedTitle,
    l.failSubRateLimitedAction,
  ),
  SubscriptionFailureCode.serverError => FailureText(
    l.failSubServerErrorTitle,
    l.failSubServerErrorAction,
  ),
  SubscriptionFailureCode.httpError => FailureText(
    l.failSubHttpErrorTitle(failure.httpStatus ?? 0),
    l.failSubHttpErrorAction,
  ),
  SubscriptionFailureCode.tooLarge => FailureText(
    l.failSubTooLargeTitle,
    l.failSubTooLargeAction,
  ),
  SubscriptionFailureCode.emptyResponse => FailureText(
    l.failSubEmptyResponseTitle,
    l.failSubEmptyResponseAction,
  ),
  SubscriptionFailureCode.htmlPage => FailureText(
    l.failSubHtmlPageTitle,
    l.failSubHtmlPageAction,
  ),
  SubscriptionFailureCode.unknownFormat => FailureText(
    l.failSubUnknownFormatTitle,
    l.failSubUnknownFormatAction,
  ),
  SubscriptionFailureCode.wireguardConfig => FailureText(
    l.wireguardInvalid,
    l.wireguardCorrect,
  ),
  SubscriptionFailureCode.noServers => FailureText(
    l.failSubNoServersTitle,
    l.failSubNoServersAction,
  ),
  SubscriptionFailureCode.missingProfile => FailureText(
    l.failSubProfileTitle,
    l.failSubProfileAction,
  ),
  SubscriptionFailureCode.formatChange => FailureText(
    l.formatChange,
    l.reviewFormat,
  ),
  SubscriptionFailureCode.damagedRefresh => FailureText(
    l.damagedRefresh,
    failure.positions.isEmpty
        ? l.damagedAction
        : l.invalidEntries(failure.positions.take(10).join(', ')),
  ),
  SubscriptionFailureCode.expired => FailureText(
    l.failSubExpiredTitle,
    l.failSubExpiredAction,
  ),
  SubscriptionFailureCode.hwidNotSupported => FailureText(
    l.failSubHwidNotSupportedTitle,
    l.failSubHwidNotSupportedAction,
  ),
  SubscriptionFailureCode.hwidLimitReached => FailureText(
    l.failSubHwidLimitReachedTitle,
    l.failSubHwidLimitReachedAction,
  ),
  SubscriptionFailureCode.cancelled => FailureText(
    l.failSubCancelledTitle,
    l.failSubCancelledAction,
  ),
};

/// Проблема узла → пояснение для пользователя.
String nodeIssueText(AppLocalizations l, NodeIssue issue) => switch (issue) {
  NodeIssue.removedTransport => l.nodeIssueRemovedTransport,
  NodeIssue.legacyXtls => l.nodeIssueLegacyXtls,
  NodeIssue.shadowsocksPlugin => l.nodeIssueShadowsocksPlugin,
  NodeIssue.plaintextProhibited => l.nodeIssuePlaintextProhibited,
  NodeIssue.insecureIgnored => l.nodeIssueInsecureIgnored,
  NodeIssue.vmessLegacyAlterId => l.nodeIssueVmessLegacyAlterId,
};

/// Ошибка импорта → текст.
FailureText importFailureText(AppLocalizations l, ImportFailureCode code) =>
    switch (code) {
      ImportFailureCode.empty => FailureText(
        l.failImportEmptyTitle,
        l.failImportEmptyAction,
      ),
      ImportFailureCode.unsupportedLink => FailureText(
        l.failImportUnsupportedLinkTitle,
        l.failImportUnsupportedLinkAction,
      ),
      ImportFailureCode.encryptedLink => FailureText(
        l.failImportEncryptedLinkTitle,
        l.failImportEncryptedLinkAction,
      ),
      ImportFailureCode.invalidDeepLink => FailureText(
        l.failImportInvalidDeepLinkTitle,
        l.failImportInvalidDeepLinkAction,
      ),
      ImportFailureCode.noServers => FailureText(
        l.failImportNoServersTitle,
        l.failImportNoServersAction,
      ),
      ImportFailureCode.unknownFormat => FailureText(
        l.failImportUnknownFormatTitle,
        l.failImportUnknownFormatAction,
      ),
      ImportFailureCode.wireguardConfig => FailureText(
        l.wireguardInvalid,
        l.wireguardCorrect,
      ),
    };
