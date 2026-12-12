// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_nodes_dao.dart';

// ignore_for_file: type=lint
mixin _$ServerNodesDaoMixin on DatabaseAccessor<AppDatabase> {
  $SubscriptionsTable get subscriptions => attachedDatabase.subscriptions;
  $ServerNodesTable get serverNodes => attachedDatabase.serverNodes;
  ServerNodesDaoManager get managers => ServerNodesDaoManager(this);
}

class ServerNodesDaoManager {
  final _$ServerNodesDaoMixin _db;
  ServerNodesDaoManager(this._db);
  $$SubscriptionsTableTableManager get subscriptions =>
      $$SubscriptionsTableTableManager(_db.attachedDatabase, _db.subscriptions);
  $$ServerNodesTableTableManager get serverNodes =>
      $$ServerNodesTableTableManager(_db.attachedDatabase, _db.serverNodes);
}
