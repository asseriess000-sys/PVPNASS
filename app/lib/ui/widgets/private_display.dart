import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// У стандартного showDialog результат готов в начале анимации закрытия.
/// Держим защиту до фактического удаления последнего окна из дерева.
Future<T?> showPrivateDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool protect = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  builder: (ctx) =>
      protect ? PrivateDisplay(child: Builder(builder: builder)) : builder(ctx),
);

/// Данные и их тип не покидают Dart. В нативную часть отправляем только
/// факт того, нужно ли защищать это окно от стандартного захвата экрана.
class PrivateDisplay extends StatefulWidget {
  const PrivateDisplay({required this.child, this.active = true, super.key});

  final bool active;
  final Widget child;

  static bool unavailable(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Status>()?.unavailable ??
      false;

  @override
  State<PrivateDisplay> createState() => _PrivateDisplayState();
}

class _PrivateDisplayState extends State<PrivateDisplay> {
  static const _channel = MethodChannel('pvpnass/private-display');

  // Быстрые переходы и вложенные окна используют одну защиту. Закрытие
  // внутреннего окна не может снять её с оставшегося содержимого.
  static Completer<bool>? _current;
  static Timer? _deadline;
  static bool _confirmed = false;
  static int _count = 0;
  bool? _protected;
  int _revision = 0;

  static Future<bool> _protect(bool enabled) async {
    try {
      return await _channel.invokeMethod<bool>('protect', enabled) == true;
    } on Object {
      // Неподдерживаемая платформа или старый клиент. Покажем предупреждение.
      return false;
    }
  }

  static Future<bool> _acquire() {
    _count++;
    final existing = _current;
    if (existing != null) return existing.future;
    final pending = _current = Completer<bool>();
    _confirmed = false;
    void finish(bool ok) {
      if (pending.isCompleted || !identical(pending, _current)) return;
      _deadline?.cancel();
      _confirmed = ok;
      pending.complete(ok);
    }

    _deadline = Timer(const Duration(seconds: 1), () => finish(false));
    unawaited(_protect(true).then(finish));
    return pending.future;
  }

  static Future<void> _release() async {
    // MethodChannel доставляет сообщения в порядке отправки. Не ждём
    // ответа о снятии защиты перед открытием нового окна. На платформе
    // без обработчика он может не прийти. Поздний повтор не должен
    // перекрыть следующее включение защиты.
    final confirmed = _confirmed;
    if (!await _protect(false) && confirmed && _current == null) {
      await _protect(false);
    }
  }

  void _start() {
    final revision = ++_revision;
    unawaited(
      _acquire().then((ok) {
        if (mounted && _revision == revision) setState(() => _protected = ok);
      }),
    );
  }

  void _stop() {
    _protected = null;
    _revision++;
    if (--_count != 0) return;
    _deadline?.cancel();
    _deadline = null;
    final pending = _current!;
    _current = null;
    if (!pending.isCompleted) pending.complete(false);
    unawaited(_release());
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(PrivateDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) return;
    if (widget.active) {
      _start();
    } else {
      _stop();
    }
  }

  @override
  void dispose() {
    if (widget.active) _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    final ready = _protected;
    if (ready == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return _Status(unavailable: !ready, child: widget.child);
  }
}

class _Status extends InheritedWidget {
  const _Status({required this.unavailable, required super.child});
  final bool unavailable;

  @override
  bool updateShouldNotify(_Status oldWidget) =>
      oldWidget.unavailable != unavailable;
}
