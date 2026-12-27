import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/db/app_database.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/features/common/dialogs.dart';
import 'package:pvpnass/features/import/qr_image.dart';
import 'package:pvpnass/features/sharing/pair_dialog.dart';
import 'package:pvpnass/features/sharing/profile_file_dialog.dart';
import 'package:pvpnass/features/sharing/television_dialog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';
import 'package:share_plus/share_plus.dart';

/// Не открываем почту через устаревший запасной путь share_plus на ПК.
/// Неизвестная версия Windows также ограничивается локальным QR-кодом.
class SubscriptionShare {
  const SubscriptionShare();

  static bool supportedWindows(String version) {
    final match = RegExp(r'\(Build (\d+)').firstMatch(version);
    return (int.tryParse(match?.group(1) ?? '') ?? 0) >= 17763;
  }

  bool get available =>
      Platform.isAndroid ||
      Platform.isWindows && supportedWindows(Platform.operatingSystemVersion);

  bool get canSaveProfiles => Platform.isAndroid;
  bool get canSendTelevision => Platform.isAndroid;

  Future<void> share(String link) async {
    if (!available) throw UnsupportedError('share');
    await SharePlus.instance.share(
      ShareParams(text: link, downloadFallbackEnabled: false),
    );
  }

  Future<Uint8List> qr(String link) => compute(drawQrImage, link);

  Future<void> copy(String link) =>
      Clipboard.setData(ClipboardData(text: link));

  static bool valid(String? link) {
    if (link == null ||
        link.length > 8192 ||
        link.contains(
          RegExp(r'[\s\\\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]|://[^/?#]*@'),
        )) {
      return false;
    }
    final uri = Uri.tryParse(link);
    return uri != null &&
        {'http', 'https'}.contains(uri.scheme) &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        uri.port > 0 &&
        uri.port <= 65535;
  }
}

enum _ShareAction { qr, send, view, pair, profiles, television }

enum _PrivateAction { revealOnce, profiles }

/// URL извлекаем из хранилища только после отдельного явного выбора.
/// Передача не затрагивает буфер обмена. Копирование — отдельное действие.
Future<void> shareSubscription(
  BuildContext context,
  SubscriptionRow source,
  SubscriptionRepository repository, {
  SubscriptionShare sharing = const SubscriptionShare(),
}) async {
  final l = AppLocalizations.of(context);
  // Сначала проверяем только открытый флаг из базы. До подтверждения
  // и выбора способа передачи не обращаемся к хранилищу секретов.
  final bool hidden;
  try {
    hidden = await repository.addressHidden(source.id);
  } on Object {
    if (context.mounted) {
      notice(context, l.storageFailed, kind: NoticeKind.error);
    }
    return;
  }
  if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
  if (hidden) {
    final accepted = await showDialog<_PrivateAction>(
      context: context,
      builder: (ctx) => SurfaceAlert(
        title: Text(l.providerPrivateTitle),
        content: sharing.canSaveProfiles
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.providerPrivateBody),
                  const SizedBox(height: 12),
                  _ProfileFileOption(
                    onTap: () => Navigator.pop(ctx, _PrivateAction.profiles),
                  ),
                ],
              )
            : Text(l.providerPrivateBody),
        actions: [
          TextButton(
            key: const Key('provider-private-cancel'),
            autofocus: true,
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('provider-private-once'),
            onPressed: () => Navigator.pop(ctx, _PrivateAction.revealOnce),
            child: Text(l.providerPrivateOnce),
          ),
        ],
      ),
    );
    if (accepted == null || !context.mounted) return;
    // У сохранения серверов нет разрешения показать, скопировать
    // или передать сам URL. Сразу выходим из ветки раскрытия ссылки.
    if (accepted == _PrivateAction.profiles) {
      await saveProfileFile(context, source);
      return;
    }
  }
  final action = await showDialog<_ShareAction>(
    context: context,
    builder: (ctx) => SurfaceAlert(
      title: Text(l.providerOptionsShare),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.subNumber(source.id.toString()),
            style: Theme.of(ctx).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Text(l.providerOptionsSharePrivacy),
          const SizedBox(height: 14),
          if (sharing.canSaveProfiles && !hidden) ...[
            _ProfileFileOption(
              onTap: () => Navigator.pop(ctx, _ShareAction.profiles),
            ),
            const Divider(),
          ],
          ListTile(
            key: const Key('provider-share-view'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.visibility_outlined),
            title: Text(l.providerLinkView),
            onTap: () => Navigator.pop(ctx, _ShareAction.view),
          ),
          const Divider(),
          if (Platform.isAndroid) ...[
            ListTile(
              key: const Key('provider-share-pair'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.cast_rounded),
              title: Text(l.pairSend),
              subtitle: Text(l.pairSendHint),
              onTap: () => Navigator.pop(ctx, _ShareAction.pair),
            ),
            const Divider(),
          ],
          if (sharing.canSendTelevision && !hidden) ...[
            ListTile(
              key: const Key('provider-share-television'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.tv_rounded),
              title: Text(l.televisionAction),
              subtitle: Text(l.televisionHint),
              onTap: () => Navigator.pop(ctx, _ShareAction.television),
            ),
            const Divider(),
          ],
          if (sharing.available) ...[
            ListTile(
              key: const Key('provider-share-send'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.share_outlined),
              title: Text(l.providerOptionsShareMenu),
              subtitle: Text(l.providerOptionsShareTarget),
              onTap: () => Navigator.pop(ctx, _ShareAction.send),
            ),
            const Divider(),
          ] else
            Text(l.providerOptionsShareNoMenu),
          ListTile(
            key: const Key('provider-share-qr'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.qr_code_rounded),
            title: Text(l.showQr),
            subtitle: Text(l.providerOptionsShareQr),
            onTap: () => Navigator.pop(ctx, _ShareAction.qr),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('provider-share-cancel'),
          onPressed: () => Navigator.pop(ctx),
          child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
        ),
      ],
    ),
  );
  if (action == null || !context.mounted) return;
  if (action == _ShareAction.television) {
    if (sharing.canSendTelevision && !hidden) {
      await sendToTelevision(context, source, repository);
    }
    return;
  }
  if (action == _ShareAction.profiles) {
    await saveProfileFile(context, source);
    return;
  }
  if (action == _ShareAction.pair) {
    await sendToReceiver(
      context,
      loadConfirmed: () => repository.urlOf(
        source.id,
        expectedKey: source.urlSecretKey,
        disclosureConfirmed: hidden,
      ),
    );
    return;
  }
  bool active() =>
      context.mounted &&
      ModalRoute.of(context)?.isCurrent != false &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  String? link;
  try {
    link = await repository.urlOf(
      source.id,
      expectedKey: source.urlSecretKey,
      disclosureConfirmed: hidden,
    );
  } on Object {
    // Ошибка хранилища не должна попасть в журнал вместе с данными.
  }
  if (!active()) return;
  if (link == null || !SubscriptionShare.valid(link)) {
    if (context.mounted) {
      notice(context, l.providerOptionsShareNoUrl, kind: NoticeKind.error);
    }
    return;
  }
  try {
    if (action == _ShareAction.send) {
      await sharing.share(link);
      return;
    }
    if (action == _ShareAction.view) {
      if (!context.mounted) return;
      final current = link;
      await showPrivateDialog<void>(
        context: context,
        builder: (_) => _SubscriptionUrl(
          current,
          sharing: sharing,
          canCopy: () async =>
              await repository.urlOf(
                source.id,
                expectedKey: source.urlSecretKey,
                disclosureConfirmed: hidden,
              ) ==
              current,
        ),
      );
      return;
    }
    final bytes = await sharing.qr(link);
    if (!active() || !context.mounted) {
      bytes.fillRange(0, bytes.length, 0);
      return;
    }
    await showPrivateQr(context, bytes);
  } on Object {
    if (context.mounted) {
      notice(context, switch (action) {
        _ShareAction.send => l.providerOptionsShareFailed,
        _ShareAction.qr => l.providerOptionsShareQrFailed,
        _ShareAction.view => l.providerOptionsShareNoUrl,
        _ShareAction.pair => l.pairFailed,
        _ShareAction.profiles => l.profileFileBlocked,
        _ShareAction.television => l.televisionFailed,
      }, kind: NoticeKind.error);
    }
  }
}

class _ProfileFileOption extends StatelessWidget {
  const _ProfileFileOption({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListTile(
      key: const Key('provider-share-profiles'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.lock_outline_rounded),
      title: Text(l.profileFileAction),
      subtitle: Text(l.profileFileHint),
      onTap: onTap,
    );
  }
}

/// Для QR подписки и сервера применяем одинаковое время жизни и очистку.
Future<void> showPrivateQr(BuildContext context, Uint8List bytes) async {
  var displayed = false;
  try {
    await showPrivateDialog<void>(
      context: context,
      builder: (_) {
        displayed = true;
        return _SubscriptionQr(bytes);
      },
    );
  } finally {
    if (!displayed) bytes.fillRange(0, bytes.length, 0);
  }
}

class _SubscriptionUrl extends StatefulWidget {
  const _SubscriptionUrl(
    this.address, {
    required this.sharing,
    required this.canCopy,
  });
  final String address;
  final SubscriptionShare sharing;
  final Future<bool> Function() canCopy;

  @override
  State<_SubscriptionUrl> createState() => _SubscriptionUrlState();
}

class _SubscriptionUrlState extends State<_SubscriptionUrl>
    with WidgetsBindingObserver {
  Timer? expire;
  bool hidden = false;
  bool busy = false;
  String? status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    expire = Timer(const Duration(minutes: 1), hide);
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      hidden = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => hide());
    }
  }

  void hide() {
    if (!mounted) return;
    if (!hidden) setState(() => hidden = true);
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !hidden) hide();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    expire?.cancel();
    super.dispose();
  }

  Future<void> copy() async {
    if (busy || hidden) return;
    final l = AppLocalizations.of(context);
    setState(() => busy = true);
    var copied = false;
    try {
      if (await widget.canCopy() &&
          mounted &&
          !hidden &&
          ModalRoute.of(context)?.isCurrent == true) {
        await widget.sharing.copy(widget.address);
        copied = true;
      }
    } on Object {
      // Не выводим текст системного исключения с данными буфера обмена.
    }
    if (!mounted || hidden) return;
    setState(() {
      busy = false;
      status = copied ? l.copiedNotice : l.providerLinkCopyFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SurfaceAlert(
      title: Text(l.providerLinkView),
      content: hidden
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.providerLinkDuration),
                const SizedBox(height: 14),
                ExcludeSemantics(
                  child: Text(
                    widget.address,
                    key: const Key('provider-link-value'),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                  ),
                ),
                if (status case final message?)
                  Semantics(liveRegion: true, child: Text(message)),
              ],
            ),
      actions: [
        TextButton(
          key: const Key('provider-link-copy'),
          onPressed: busy || hidden ? null : copy,
          child: Text(l.copyAction),
        ),
        TextButton(
          key: const Key('provider-link-close'),
          onPressed: hide,
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

/// Не оставляем QR на экране при сворачивании приложения и в кеше Flutter.
class _SubscriptionQr extends StatefulWidget {
  const _SubscriptionQr(this.bytes);
  final Uint8List bytes;
  @override
  State<_SubscriptionQr> createState() => _SubscriptionQrState();
}

class _SubscriptionQrState extends State<_SubscriptionQr>
    with WidgetsBindingObserver {
  late final MemoryImage image;
  Timer? expire;
  bool hidden = false;
  @override
  void initState() {
    super.initState();
    image = MemoryImage(widget.bytes);
    WidgetsBinding.instance.addObserver(this);
    expire = Timer(const Duration(minutes: 2), hide);
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      hidden = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      });
    }
  }

  void hide() {
    if (!mounted || hidden) return;
    setState(() => hidden = true);
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) hide();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    expire?.cancel();
    final bytes = widget.bytes;
    unawaited(
      image.evict().whenComplete(() => bytes.fillRange(0, bytes.length, 0)),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SurfaceAlert(
    title: Text(AppLocalizations.of(context).showQr),
    content: hidden
        ? const SizedBox.shrink()
        : Image(
            key: const Key('provider-share-code'),
            image: image,
            excludeFromSemantics: true,
            filterQuality: FilterQuality.none,
            fit: BoxFit.contain,
            errorBuilder: (context, _, _) =>
                Text(AppLocalizations.of(context).providerOptionsShareQrFailed),
          ),
    actions: [
      TextButton(
        key: const Key('provider-qr-close'),
        onPressed: hide,
        child: Text(MaterialLocalizations.of(context).closeButtonLabel),
      ),
    ],
  );
}
