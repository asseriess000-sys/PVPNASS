import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:path/path.dart' as p;
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:tray_manager/tray_manager.dart' as tray;
import 'package:win32_registry/win32_registry.dart';
import 'package:window_manager/window_manager.dart';

final desktopProvider = Provider<DesktopShell?>((ref) => null);

class DesktopShell {
  DesktopShell(this.window);
  static Future<Window?> runnerWindow() async {
    const channel = MethodChannel('pvpnass/desktop');
    final handle = await channel.invokeMethod<int>('windowHandle');
    return handle == null || handle == 0
        ? null
        : Window.createWithNativeWindow(Pointer<Void>.fromAddress(handle));
  }

  final Window window;
  tray.TrayIcon? _tray;
  tray.Menu? _menu;
  tray.MenuItem? _usage;
  String? _lastUsage;
  String? _available;
  tray.MenuItem? _show;
  tray.MenuItem? _quit;
  tray.MenuItem? _connection;
  tray.MenuItem? _servers;
  void Function()? onToggle;
  void Function()? onServers;
  void Function()? onSubscriptions;
  tray.Image? _icon;
  bool get canHide => _icon != null && (_tray?.isVisible() ?? false);

  void hideToTray() {
    if (canHide) window.hide();
  }

  void setup() {
    launchAtStartup.setup(
      appName: 'PVPNASS',
      appPath: Platform.resolvedExecutable,
    );
    _tray = tray.TrayIcon.create();
    _tray?.addListener((event) {
      if (event is tray.TrayIconClickedEvent) show();
    });
    _menu = tray.Menu.create();
    _usage = tray.MenuItem.createWithLabelAndType('', tray.MenuItemType.normal);
    _usage?.addListener((event) {
      if (event is tray.MenuItemClickedEvent) onSubscriptions?.call();
    });
    _connection = tray.MenuItem.createWithLabelAndType(
      '',
      tray.MenuItemType.normal,
    );
    _servers = tray.MenuItem.createWithLabelAndType(
      '',
      tray.MenuItemType.normal,
    );
    _connection?.addListener((event) {
      if (event is tray.MenuItemClickedEvent) onToggle?.call();
    });
    _servers?.addListener((event) {
      if (event is tray.MenuItemClickedEvent) onServers?.call();
    });
    _show = tray.MenuItem.createWithLabelAndType('', tray.MenuItemType.normal);
    _quit = tray.MenuItem.createWithLabelAndType('', tray.MenuItemType.normal);
    _show?.addListener((event) {
      if (event is tray.MenuItemClickedEvent) show();
    });
    _quit?.addListener((event) {
      if (event is tray.MenuItemClickedEvent) window.close();
    });
    _menu
      ?..addItem(_connection)
      ..addItem(_servers)
      ..addItem(_usage)
      ..addItem(_show)
      ..addItem(_quit);
    _tray
      ?..setContextMenu(_menu)
      ..setContextMenuTrigger(tray.ContextMenuTrigger.rightClicked);
    updateIcon();
  }

  void registerLinks() {
    final root = Registry.currentUser;
    try {
      final scheme = root.createKey(r'Software\Classes\pvpnass');
      try {
        scheme
          ..createValue(const RegistryValue.string('', 'URL:PVPNASS'))
          ..createValue(const RegistryValue.string('URL Protocol', ''));
        final command = scheme.createKey(r'shell\open\command');
        try {
          command.createValue(
            RegistryValue.string('', '"${Platform.resolvedExecutable}" "%1"'),
          );
        } finally {
          command.close();
        }
      } finally {
        scheme.close();
      }
    } finally {
      root.close();
    }
  }

  void updateIcon() {
    const asset = 'tray.png';
    final image = tray.Image.fromFile(
      p.join(
        p.dirname(Platform.resolvedExecutable),
        'data',
        'flutter_assets',
        'assets',
        'images',
        asset,
      ),
    );
    if (image != null) {
      _tray?.icon = image;
      _tray?.setVisible(true);
      _icon?.dispose();
      _icon = image;
    }
  }

  void localize(AppLocalizations l) {
    _servers?.label = l.chooseServer;
    _show?.label = _available ?? l.showWindow;
    _quit?.label = l.quitApp;
  }

  void subscriptionAction(AppLocalizations l, String? traffic) {
    final label = [l.subCaption, ?traffic].join(' · ');
    if (label == _lastUsage) return;
    _lastUsage = label;
    _usage?.label = label;
    _tray?.setTooltip([l.appTitle, ?_available, ?traffic].join(' · '));
  }

  void releaseAction(AppLocalizations l, String? version) {
    final label = version == null ? null : '${l.updateReady} · $version';
    if (_available == label) return;
    _available = label;
    _lastUsage = null;
    _show?.label = label ?? l.showWindow;
  }

  void connectionAction(String label, {required bool enabled}) {
    _connection
      ?..label = label
      ..isEnabled = enabled;
  }

  void show() {
    window.show();
    if (window.isMinimized) window.restore();
    window.focus();
  }
}
