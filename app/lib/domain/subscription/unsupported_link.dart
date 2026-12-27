import 'package:pvpnass/domain/subscription/subscription_entry.dart';

/// Только известные схемы. Полученное от панели имя протокола может
/// содержать произвольный текст, поэтому оно не попадает в сообщения.
enum UnsupportedLink {
  ssr('SSR'),
  tuic('TUIC'),
  hysteria1('Hysteria 1');

  UnsupportedLink(this.title);
  final String title;

  static Set<UnsupportedLink> fromFailures(Iterable<EntryFailure> failures) {
    final result = <UnsupportedLink>{};
    for (final failure in failures) {
      if (failure.reason != EntryFailureReason.unsupportedScheme) continue;
      switch (failure.scheme) {
        case 'ssr':
          result.add(ssr);
        case 'tuic':
          result.add(tuic);
        case 'hysteria':
          result.add(hysteria1);
      }
      if (result.length == values.length) break;
    }
    return result.isEmpty ? const {} : Set.unmodifiable(result);
  }
}
