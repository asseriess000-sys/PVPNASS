import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/node_rows.dart';

// Замер, избранное и позиция в списке могут обновиться между кадрами.
// Все сведения самого профиля должны остаться теми, что видел пользователь.
bool sameServerProfile(ServerNodeRow? current, ServerNodeRow shown) =>
    current != null &&
    current.kind == NodeRows.kindServer &&
    shown.kind == NodeRows.kindServer &&
    current.id == shown.id &&
    current.subscriptionId == shown.subscriptionId &&
    current.stableKey == shown.stableKey &&
    current.name == shown.name &&
    current.protocol == shown.protocol &&
    current.address == shown.address &&
    current.port == shown.port &&
    current.network == shown.network &&
    current.security == shown.security &&
    current.rawSource == shown.rawSource &&
    current.providerJson == shown.providerJson &&
    current.tags == shown.tags;

/// Все строки до применения поиска и фильтров. Снимок общий для меню и
/// плиток одного кадра, без копирования профилей на каждую строку.
class ServerGroupSnapshot {
  const ServerGroupSnapshot(this._rows, [this._origin]);

  final List<ServerNodeRow> _rows;
  // Для автоподбора важны и правила исходного сервера. При явном
  // выборе пользователь указывает назначение независимо от источника.
  final ServerNodeRow? _origin;

  // Как в ServerGroup.collect, у ручных и безымянных записей нет пары.
  static (int?, String, int?) _key(ServerNodeRow row) {
    final name = row.name.trim();
    if (row.subscriptionId == null || name.isEmpty) return (null, '', row.id);
    return (row.subscriptionId, name, null);
  }

  /// Фоновая задача может обновить SQLite, не меняя поколение в этом
  /// изоляте. За один проход сверяем все варианты, включая скрытые фильтром
  /// и неоднозначные дубликаты. Читаем каждую нужную подписку один раз.
  Future<bool> matches(AppDatabase db, Iterable<ServerNodeRow> targets) async {
    final groups = <(int?, String, int?)>{};
    final sources = <int?>{};
    final requested = <int, ServerNodeRow>{};
    for (final row in [...targets, ?_origin]) {
      groups.add(_key(row));
      sources.add(row.subscriptionId);
      requested[row.id] = row;
    }
    final expected = <int, ServerNodeRow>{
      for (final row in _rows)
        if (row.kind == NodeRows.kindServer && groups.contains(_key(row)))
          row.id: row,
    };
    if (expected.isEmpty) return false;
    for (final row in requested.values) {
      if (!sameServerProfile(expected[row.id], row)) return false;
    }
    for (final source in sources) {
      final rows = await db.serverNodesDao.bySubscription(source);
      for (final row in rows) {
        if (row.kind != NodeRows.kindServer || !groups.contains(_key(row))) {
          continue;
        }
        if (!sameServerProfile(expected.remove(row.id), row)) return false;
      }
    }
    return expected.isEmpty;
  }
}
