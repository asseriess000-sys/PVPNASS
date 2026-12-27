import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/vpn/vpn_engine.dart';

// No platform calls or HTTP. Test cases publish lifecycle events explicitly.
class RejectedRefreshRepository implements SubscriptionRepository {
  final attempts = <int>[];
  @override
  Future<RefreshResult> refresh(int id) async {
    attempts.add(id);
    throw const SubscriptionFailure(SubscriptionFailureCode.unknownFormat);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class RecordingAndroidVpnEngine implements AndroidVpnEngine {
  final measured = <int>[];
  final opens = <int>[];
  int stops = 0;
  @override
  int get stopEpoch => stops;
  @override
  VpnSession current = const VpnSession(VpnPhase.disconnected);
  Stream<VpnSession> events = const Stream.empty();
  @override
  Stream<VpnSession> get changes => events;
  @override
  Stream<int> get pathChanges => const Stream.empty();
  @override
  Map<String, String> get device => const {'sdk': '35', 'accent': '-14671840'};
  @override
  String get sessionMode => 'android';
  @override
  bool get hasLocalProxy => false;
  @override
  bool? get profileRules => null;
  @override
  void connect(int nodeId) => opens.add(nodeId);
  @override
  void connectSelected(
    ServerNodeRow shown, {
    Future<bool> Function()? stillConfirmed,
  }) => opens.add(shown.id);
  @override
  void disconnect() {
    stops++;
  }

  @override
  void cancelMeasurements() {}
  @override
  bool isHttpEstimate(ServerNodeRow row) => false;
  @override
  Future<int?> measure(ServerNodeRow row) async {
    measured.add(row.id);
    return 40;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
