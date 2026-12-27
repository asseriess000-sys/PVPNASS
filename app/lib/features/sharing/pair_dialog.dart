import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/sharing/android_pair.dart';
import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/data/sharing/pair_transfer.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/import/qr_camera.dart';
import 'package:pvpnass/features/import/qr_image.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

String _message(AppLocalizations l, PairProblem error, PairKind kind) =>
    switch (error) {
      PairProblem.network => l.pairNetwork,
      PairProblem.changed => l.pairChanged,
      PairProblem.expired => l.pairExpired,
      PairProblem.invalid => l.pairInvalid,
      PairProblem.rejected =>
        kind == PairKind.server ? l.pairServerRejected : l.pairRejected,
      PairProblem.wrongKind => l.pairWrongKind,
      PairProblem.failed || PairProblem.cancelled => l.pairFailed,
    };

typedef ReceiverFactory = Future<PairReceiver> Function(
  bool Function() cancelled,
);
Future<Uint8List> _render(String text) => compute(drawQrImage, text);

/// До нажатия «Показать код» слушателя нет. Полученный адрес возвращается
/// на обычный экран проверки источника и никогда не загружается автоматически.
Future<String?> receiveFromPhone(
  BuildContext context, {
  ReceiverFactory open = AndroidPairReceiver.start,
  ReceiverFactory? openServer,
  Future<Uint8List> Function(String) render = _render,
}) => showPrivateDialog<String>(
  context: context,
  builder: (_) => _ReceiverDialog(open, openServer, render),
);

Future<void> sendToReceiver(
  BuildContext context, {
  required Future<String?> Function() loadConfirmed,
  PairKind kind = PairKind.subscription,
}) async {
  final l = AppLocalizations.of(context);
  final qr = await showPrivateDialog<String>(
    context: context,
    builder: (_) => QrCamera(
      title: l.pairScanTitle,
      hint: kind == PairKind.server ? l.pairServerScan : l.pairScanIntro,
    ),
  );
  if (qr == null || !context.mounted) return;
  PairInvite? target;
  try {
    target = PairInvite.parse(qr, now: DateTime.now(), expected: kind);
    final network = await AndroidPair.network(target.address);
    if (!context.mounted ||
        ModalRoute.of(context)?.isCurrent == false ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    if (!target.validAt(DateTime.now())) throw PairProblem.expired;
    final result = await confirmPairTransfer(
      context,
      target,
      AndroidPairSender(target, network),
      loadConfirmed,
    );
    if (context.mounted && result == true) {
      notice(
        context,
        kind == PairKind.server ? l.pairServerSent : l.pairSent,
        kind: NoticeKind.success,
      );
    }
  } on Object catch (error) {
    if (context.mounted) {
      notice(
        context,
        _message(l, error is PairProblem ? error : PairProblem.failed, kind),
        kind: NoticeKind.error,
      );
    }
  } finally {
    target?.dispose();
  }
}

Future<bool?> confirmPairTransfer(
  BuildContext context,
  PairInvite invite,
  PairSender sender,
  Future<String?> Function() loadConfirmed,
) async {
  try {
    return await showPrivateDialog<bool>(
      context: context,
      builder: (_) => _SendDialog(invite, sender, loadConfirmed),
    );
  } finally {
    sender.close();
    invite.dispose();
  }
}

/// Не ждём завершения анимации закрытия окна. Уже при нажатии «Назад»
/// или уходе в фон перестаём принимать данные и освобождаем одноразовый код.
abstract class _ForegroundDialog<T extends StatefulWidget, R> extends State<T>
    with WidgetsBindingObserver {
  bool _closed = false;
  bool get stopped =>
      _closed ||
      !mounted ||
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
      ModalRoute.of(context)?.isCurrent != true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && stopped) finish();
    });
  }

  void release();
  void _stop() {
    if (_closed) return;
    _closed = true;
    release();
  }

  void finish([R? result]) {
    if (_closed || !mounted) return;
    _stop();
    if (ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, result);
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) finish();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    super.dispose();
  }

  Widget alert(
    BuildContext context, {
    required String title,
    required Widget content,
    Widget? action,
  }) {
    final unavailable = PrivateDisplay.unavailable(context);
    return PopScope<R>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _stop();
      },
      child: SurfaceAlert(
        title: Text(title),
        content: _closed
            ? const SizedBox.shrink()
            : unavailable
            ? Text(AppLocalizations.of(context).pairNotAvailable)
            : content,
        actions: [
          TextButton(
            key: const Key('pair-cancel'),
            autofocus: true,
            onPressed: finish,
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          if (!_closed && !unavailable && action != null) action,
        ],
      ),
    );
  }
}

class _ReceiverDialog extends StatefulWidget {
  const _ReceiverDialog(this.open, this.openServer, this.render);
  final ReceiverFactory open;
  final ReceiverFactory? openServer;
  final Future<Uint8List> Function(String) render;
  @override
  State<_ReceiverDialog> createState() => _ReceiveState();
}

class _ReceiveState extends _ForegroundDialog<_ReceiverDialog, String> {
  PairProblem? error;
  PairKind kind = PairKind.subscription;
  bool working = false;
  MemoryImage? image;
  PairReceiver? receiver;
  Timer? timer;
  final ValueNotifier<int> seconds = ValueNotifier(0);

  void _tick(PairReceiver current) {
    if (stopped || !identical(current, receiver)) {
      current.close();
      return;
    }
    final now = DateTime.now();
    if (!current.invite.validAt(now)) {
      _failed(PairProblem.expired);
      return;
    }
    seconds.value = current.invite.expires - now.millisecondsSinceEpoch ~/ 1000;
  }

  @override
  void release() {
    timer?.cancel();
    timer = null;
    final old = receiver;
    receiver = null;
    old?.close();
    final bitmap = image;
    image = null;
    if (bitmap != null) {
      final bytes = bitmap.bytes;
      bitmap
          .evict()
          .whenComplete(() => bytes.fillRange(0, bytes.length, 0))
          .ignore();
    }
  }

  @override
  void dispose() {
    seconds.dispose();
    super.dispose();
  }

  void _failed(PairProblem reason) {
    release();
    if (!stopped) {
      setState(() {
        error = reason;
        working = false;
      });
    }
  }

  Future<void> start() async {
    if (working || stopped) return;
    setState(() {
      working = true;
      error = null;
    });
    try {
      final open = kind == PairKind.server ? widget.openServer! : widget.open;
      final current = await open(() => stopped);
      if (stopped) {
        current.close();
        return;
      }
      if (current.invite.kind != kind) {
        current.close();
        throw PairProblem.wrongKind;
      }
      receiver = current;
      final bytes = await widget.render(current.invite.qr);
      if (stopped || !identical(current, receiver)) {
        bytes.fillRange(0, bytes.length, 0);
        current.close();
        return;
      }
      image = MemoryImage(bytes);
      _tick(current);
      if (!identical(current, receiver)) return;
      timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick(current));
      setState(() {});
      final link = await current.result;
      if (stopped || !identical(current, receiver)) return;
      if (link != null && PairTransfer.supported(link, kind: kind)) {
        finish(link);
      } else {
        _failed(current.issue ?? PairProblem.rejected);
      }
    } on Object catch (e) {
      _failed(e is PairProblem ? e : PairProblem.failed);
    }
  }

  Widget _code(AppLocalizations l, MemoryImage picture, String code) {
    final qr = Image(
      image: picture,
      key: const Key('pair-qr'),
      excludeFromSemantics: true,
      filterQuality: FilterQuality.none,
      errorBuilder: (context, _, _) => Text(l.providerOptionsShareQrFailed),
      width: 248,
      height: 248,
      fit: BoxFit.contain,
    );
    final info = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Code(code),
        ValueListenableBuilder<int>(
          valueListenable: seconds,
          builder: (context, value, _) => Text(
            l.pairCount(
              '${value ~/ 60}:${(value % 60).toString().padLeft(2, '0')}',
            ),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          kind == PairKind.server ? l.pairServerGuide : l.pairScreenGuide,
          textAlign: TextAlign.center,
        ),
      ],
    );
    if (MediaQuery.sizeOf(context).aspectRatio > 1.2 &&
        MediaQuery.sizeOf(context).width >= 520 &&
        MediaQuery.textScalerOf(context).scale(16) <= 21) {
      return Row(
        children: [
          Expanded(child: qr),
          const SizedBox(width: 16),
          Expanded(child: info),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [qr, const SizedBox(height: 8), info],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return alert(
      context,
      title: kind == PairKind.server ? l.pairServerPrepare : l.pairPrepare,
      content: switch ((image, receiver, error)) {
        (final picture?, final current?, _) => _code(
          l,
          picture,
          current.invite.code,
        ),
        _ when working => const LinearProgressIndicator(),
        _ => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.openServer != null)
              CheckboxListTile(
                key: const Key('pair-server-mode'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.pairServerOnly),
                value: kind == PairKind.server,
                onChanged: (value) => setState(() {
                  kind = value == true
                      ? PairKind.server
                      : PairKind.subscription;
                  error = null;
                }),
              ),
            Text(l.pairPrepareBody),
            if (error case final reason?) ...[
              const SizedBox(height: 8),
              Text(_message(l, reason, kind)),
            ],
          ],
        ),
      },
      action: working
          ? null
          : FilledButton(
              key: const Key('pair-open'),
              onPressed: start,
              child: Text(l.pairPrepareAction),
            ),
    );
  }
}

class _SendDialog extends StatefulWidget {
  const _SendDialog(this.invite, this.sender, this.load);
  final PairInvite invite;
  final PairSender sender;
  final Future<String?> Function() load;
  @override
  State<_SendDialog> createState() => _SendState();
}

class _SendState extends _ForegroundDialog<_SendDialog, bool> {
  bool sending = false;
  String? failure;
  Timer? deadline;

  @override
  void initState() {
    super.initState();
    final until = DateTime.fromMillisecondsSinceEpoch(
      widget.invite.expires * 1000,
    );
    deadline = Timer(until.difference(DateTime.now()), () {
      if (stopped) return;
      fail(AppLocalizations.of(context).pairExpired);
    });
  }

  @override
  void release() {
    deadline?.cancel();
    widget.sender.close();
    widget.invite.dispose();
  }

  void fail(String text) {
    release();
    if (!stopped) setState(() => failure = text);
  }

  Future<void> send() async {
    if (sending || stopped || failure != null) return;
    final l = AppLocalizations.of(context);
    setState(() => sending = true);
    try {
      if (!widget.invite.validAt(DateTime.now())) throw PairProblem.expired;
      final link = await widget.load();
      if (stopped || failure != null) return;
      if (link == null) {
        fail(
          widget.invite.kind == PairKind.server
              ? l.wizardChanged
              : l.providerOptionsShareNoUrl,
        );
        return;
      }
      if (!PairTransfer.supported(link, kind: widget.invite.kind)) {
        throw PairProblem.rejected;
      }
      await widget.sender.send(link);
      if (!stopped && failure == null) finish(true);
    } on Object catch (error) {
      if (!stopped && failure == null) {
        fail(
          _message(
            l,
            error is PairProblem ? error : PairProblem.failed,
            widget.invite.kind,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return alert(
      context,
      title: l.pairCompare,
      content: failure != null
          ? Text(failure!)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Code(widget.invite.code),
                const SizedBox(height: 12),
                Text(
                  widget.invite.kind == PairKind.server
                      ? l.pairServerAllow(widget.invite.address)
                      : l.pairAllow(widget.invite.address),
                ),
                if (sending) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
              ],
            ),
      action: sending || failure != null
          ? null
          : FilledButton(
              key: const Key('pair-confirm'),
              onPressed: send,
              child: Text(l.pairConfirm),
            ),
    );
  }
}

class _Code extends StatelessWidget {
  const _Code(this.value);
  final String value;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '${value.substring(0, 3)} ${value.substring(3)}', // i18n-ignore six digits
        textDirection: TextDirection.ltr,
        style: theme.textTheme.headlineMedium?.copyWith(
          letterSpacing: 2,
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.secondary,
        ),
      ),
    );
  }
}
