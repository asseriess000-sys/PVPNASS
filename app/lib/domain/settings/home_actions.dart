enum HomeAction {
  search,
  ping,
  refresh,
  routes,
  filter,
  themes;

  static const List<HomeAction> defaults = [search, ping, routes, themes];

  static bool valid(String value) {
    final items = value.split(',');
    return items.length <= values.length &&
        items.length == items.toSet().length &&
        items.every((s) => values.any((action) => action.name == s));
  }

  static List<HomeAction> read(String? value) => value == null || !valid(value)
      ? defaults
      : value.split(',').map(values.byName).toList(growable: false);
}
