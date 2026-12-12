import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

abstract interface class SessionEngine implements VpnEngine {
  static const probeLimit = 2;
  String? get sessionMode;
  bool? get profileRules;
  Future<int?> measure(ServerNodeRow row);
  void cancelMeasurements();
}
