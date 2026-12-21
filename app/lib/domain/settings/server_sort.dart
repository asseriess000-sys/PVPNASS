/// Значения прежнего общего порядка остаются совместимыми с 1.0.6.
/// Отсутствие настройки подписки означает наследование общего порядка.
enum ServerSort {
  provider('0'),
  alphabet('1'),
  latency('2');

  ServerSort(this.value);
  final String value;

  static const key = 'ui.sort';
  static String forSubscription(int id) => '$key.$id';
  static String recommendation(int id) => 'provider.sort.$id';

  static ServerSort? fromHeader(String? text) =>
      switch (text?.trim().toLowerCase()) {
        'none' => provider,
        'name' => alphabet,
        'ping' => latency,
        _ => null,
      };

  static ServerSort resolve({
    ServerSort? personal,
    ServerSort? global,
    ServerSort? recommended,
  }) => personal ?? global ?? recommended ?? provider;

  static ServerSort? parse(String? raw) =>
      values.where((sort) => sort.value == raw).firstOrNull;
}
