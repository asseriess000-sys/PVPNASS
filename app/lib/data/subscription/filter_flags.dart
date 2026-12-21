import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';

/// Один поток на экран вместо отдельного SQL-запроса для каждой подписки.
/// Записи остальных настроек не должны перестраивать список серверов.
final StreamProvider<Set<String>> filterFlagsProvider =
    StreamProvider.autoDispose<Set<String>>((ref) {
      final db = ref.watch(appDatabaseProvider);
      return (db.select(db.appSettings)..where(
            (s) =>
                s.key.like('${SubscriptionHeaders.filterPrefix}%') &
                s.value.equals('on'),
          ))
          .watch()
          .map((rows) => {for (final row in rows) row.key})
          .distinct(setEquals);
    });
