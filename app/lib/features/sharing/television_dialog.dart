import 'dart:async';

import 'package:flutter/services.dart' show MaxLengthEnforcement;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/sharing/television.dart';
import 'package:pvpnass/data/subscription/subscription_headers.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

Future<void> sendToTelevision(
  BuildContext context,
  SubscriptionRow source,
  SubscriptionRepository repository,
) async {
  if (ModalRoute.isCurrentOf(context) != true ||
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
    return;
  }
  final db = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(appDatabaseProvider);
  // Между открытием общего меню и нажатием на ТВ могла обновиться
  // подписка. Не показываем даже форму ввода для скрывшегося адреса.
  bool available;
  try {
    available =
        await db.subscriptionsDao.byId(source.id) == source &&
        !await repository.addressHidden(source.id);
  } on Object {
    available = false;
  }
  if (!context.mounted ||
      ModalRoute.isCurrentOf(context) != true ||
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
    return;
  }
  if (!available) {
    notice(
      context,
      AppLocalizations.of(context).televisionSourceChanged,
      kind: NoticeKind.error,
    );
    return;
  }
  await showPrivateDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _TelevisionDialog(source, repository, db),
  );
}

class _TelevisionDialog extends StatefulWidget {
  const _TelevisionDialog(this.source, this.repository, this.db);

  final SubscriptionRow source;
  final SubscriptionRepository repository;
  final AppDatabase db;

  @override
  State<_TelevisionDialog> createState() => _TelevisionDialogState();
}

class _TelevisionDialogState extends State<_TelevisionDialog>
    with WidgetsBindingObserver {
  final _code = TextEditingController();
  late final _transfer = TelevisionTransfer(_current)..addListener(_refresh);
  late final StreamSubscription<List<SubscriptionRow>> _rows;
  late final StreamSubscription<String?> _hidden;
  Timer? _entryTimer;
  bool _closed = false;
  bool _confirmed = false;

  bool get _present =>
      mounted &&
      !_closed &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
      ModalRoute.isCurrentOf(context) == true;

  Future<bool> _current() async {
    if (!_present) return false;
    final id = widget.source.id;
    final exists = await widget.db.subscriptionsDao.byId(id) == widget.source;
    return exists &&
        _present &&
        !await widget.repository.addressHidden(id) &&
        _present;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final source = widget.source;
    _rows = widget.db.subscriptionsDao.watchAll().listen((rows) {
      if (!rows.contains(source)) _transfer.sourceChanged();
    }, onError: (Object _) => _transfer.sourceChanged());
    _hidden = widget.db.settingsDao
        .watch(SubscriptionHeaders.hideUrlKey(source.id))
        .listen((value) {
          if (value == 'on') _transfer.sourceChanged();
        }, onError: (Object _) => _transfer.sourceChanged());
  }

  void _refresh() {
    if (_closed || !mounted) return;
    _entryTimer?.cancel();
    if (_code.text.isNotEmpty) _code.clear();
    setState(() {});
  }

  void _stop() {
    if (_closed) return;
    _closed = true;
    _entryTimer?.cancel();
    _transfer.cancel();
    _code.clear();
    unawaited(_rows.cancel());
    unawaited(_hidden.cancel());
  }

  void _close() {
    if (!mounted || _closed) return;
    _stop();
    final route = ModalRoute.of(context);
    if (route?.isCurrent == true) {
      Navigator.pop(context);
    } else if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _close();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    _transfer.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (!_present) return;
    FocusScope.of(context).unfocus();
    await _transfer.open(_code.text);
  }

  Future<void> _send() async {
    if (!_confirmed || !_present) return;
    await _transfer.sendConfirmed(
      () => widget.repository.urlOf(
        widget.source.id,
        expectedKey: widget.source.urlSecretKey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Перекрытие другим маршрутом тоже завершает показ одноразового кода.
    if (!_present) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _close());
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final buttons = MaterialLocalizations.of(context);
    final protected = !PrivateDisplay.unavailable(context);
    final status = _transfer.status;
    final entering = protected && status == TelevisionStatus.entry;
    final ready = protected && status == TelevisionStatus.ready;
    final busy =
        status == TelevisionStatus.opening ||
        status == TelevisionStatus.sending;
    return PopScope<void>(
      onPopInvokedWithResult: (popped, _) {
        if (popped) _stop();
      },
      child: SurfaceAlert(
        key: ValueKey(status),
        title: Text(l.televisionAction),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!protected)
              Text(l.pairNotAvailable)
            else if (entering) ...[
              Text(l.televisionCodeInfo),
              const SizedBox(height: 12),
              Text(l.televisionPrivacy),
              const SizedBox(height: 16),
              TextField(
                key: const Key('television-code'),
                controller: _code,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                enableInteractiveSelection: false,
                autofillHints: null,
                textCapitalization: TextCapitalization.characters,
                textDirection: TextDirection.ltr,
                maxLength: 8,
                // Девятый символ делает весь ввод неверным. Не превращаем
                // его молча в другой, формально допустимый код.
                maxLengthEnforcement: MaxLengthEnforcement.none,
                decoration: InputDecoration(labelText: l.televisionCode),
                onChanged: (value) {
                  _entryTimer?.cancel();
                  if (value.isNotEmpty) {
                    _entryTimer = Timer(const Duration(minutes: 2), _close);
                  }
                  setState(() {});
                },
              ),
            ] else if (ready) ...[
              Text(
                l.subNumber(widget.source.id.toString()),
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Text(l.televisionReview),
              const SizedBox(height: 12),
              Text(l.televisionPayload),
              const SizedBox(height: 12),
              CheckboxListTile(
                key: const Key('television-confirm'),
                title: Text(l.televisionConfirm),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _confirmed,
                onChanged: (value) =>
                    setState(() => _confirmed = value == true),
              ),
            ] else ...[
              Semantics(liveRegion: true, child: Text(_message(l, status))),
              if (!busy &&
                  status != TelevisionStatus.accepted &&
                  status != TelevisionStatus.unknown &&
                  status != TelevisionStatus.sourceChanged) ...[
                const SizedBox(height: 12),
                Text(l.televisionAlternative),
              ],
            ],
          ],
        ),
        actions: [
          TextButton(
            key: const Key('television-close'),
            autofocus: true,
            onPressed: _close,
            child: Text(
              entering || ready || busy
                  ? buttons.cancelButtonLabel
                  : buttons.closeButtonLabel,
            ),
          ),
          if (entering)
            FilledButton(
              key: const Key('television-open'),
              onPressed: TelevisionTransfer.validCode(_code.text)
                  ? _open
                  : null,
              child: Text(l.televisionOpen),
            ),
          if (ready)
            FilledButton(
              key: const Key('television-send'),
              onPressed: _confirmed ? _send : null,
              child: Text(l.televisionSend),
            ),
        ],
      ),
    );
  }
}

String _message(AppLocalizations l, TelevisionStatus status) =>
    switch (status) {
      TelevisionStatus.opening => l.televisionOpening,
      TelevisionStatus.sending => l.televisionSending,
      TelevisionStatus.accepted => l.televisionAccepted,
      TelevisionStatus.invalid => l.televisionInvalid,
      TelevisionStatus.expired => l.televisionExpired,
      TelevisionStatus.used => l.televisionUsed,
      TelevisionStatus.limited => l.televisionLimited,
      TelevisionStatus.changed => l.televisionChanged,
      TelevisionStatus.cancelled => l.televisionCancelled,
      TelevisionStatus.unknown => l.televisionUnknown,
      TelevisionStatus.sourceChanged => l.televisionSourceChanged,
      TelevisionStatus.invalidLink => l.televisionInvalidLink,
      _ => l.televisionFailed,
    };
