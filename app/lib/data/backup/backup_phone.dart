import 'package:flutter/services.dart';
import 'package:pvpnass/data/vpn/android_vpn_engine.dart';

typedef BackupPhoneState = ({bool automation, int icon});

/// Эти параметры живут в ОС. Их значения не входят в переносимые данные.
/// После фиксации нельзя откатывать БД или пропускать очистку старых
/// секретов из-за недоступного Android-канала.
final class BackupPhone {
  static const _appearance = MethodChannel('pvpnass/preferences');

  bool incomplete = false;

  Future<BackupPhoneState> read() async {
    final enabled = await AndroidVpnEngine.channel.invokeMethod<bool>(
      'automationState',
    );
    final icon = await _appearance.invokeMethod<int>('icon');
    if (enabled == null || icon == null || icon < 0) {
      throw const FormatException();
    }
    return (automation: enabled, icon: icon);
  }

  Future<bool> afterCommit({required bool resetIcon}) async {
    try {
      incomplete =
          await AndroidVpnEngine.channel.invokeMethod<bool>(
            'automationRevoke',
          ) !=
          true;
    } on Object {
      incomplete = true;
    }
    if (resetIcon) {
      try {
        if (await _appearance.invokeMethod<int>('setIcon', 0) != 0) {
          incomplete = true;
        }
      } on Object {
        incomplete = true;
      }
    }
    return !incomplete;
  }
}
