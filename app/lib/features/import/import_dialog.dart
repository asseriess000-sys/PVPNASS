import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/data/files/android_documents.dart';
import 'package:pvpnass/data/import/config_zip.dart';
import 'package:pvpnass/data/import/import_service.dart';
import 'package:pvpnass/data/parsers/subscription_text.dart';
import 'package:pvpnass/data/sharing/android_pair.dart';
import 'package:pvpnass/data/sharing/pair_invite.dart';
import 'package:pvpnass/data/sharing/pair_server.dart';
import 'package:pvpnass/data/sharing/profile_transfer.dart';
import 'package:pvpnass/data/subscription/subscription_repository.dart';
import 'package:pvpnass/domain/subscription/subscription_entry.dart';
import 'package:pvpnass/domain/subscription/subscription_failure.dart';
import 'package:pvpnass/domain/subscription/unsupported_link.dart';
import 'package:pvpnass/features/common/failure_text.dart';
import 'package:pvpnass/features/home/server_groups.dart';
import 'package:pvpnass/features/import/manual_profile.dart';
import 'package:pvpnass/features/import/qr_camera.dart';
import 'package:pvpnass/features/import/qr_image.dart';
import 'package:pvpnass/features/settings/backup_tile.dart';
import 'package:pvpnass/features/sharing/pair_dialog.dart';
import 'package:pvpnass/features/sharing/profile_file_dialog.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

enum ImportSource { input, clipboard, file, qr }

class ImportDialog extends ConsumerStatefulWidget {
  const ImportDialog({
    this.initial,
    this.subscriptionOnly = false,
    this.source = ImportSource.input,
    super.key,
  });
  final bool subscriptionOnly;
  final ImportSource source;
  final String? initial;

  @override
  ConsumerState<ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends ConsumerState<ImportDialog> {
  final _input = TextEditingController();
  final _documents = AndroidDocuments();
  ImportResult? _preview;
  FailureText? _error;
  bool _saving = false;
  bool _partial = false;
  bool _paired = false;
  bool _localFile = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (widget.initial case final text?) {
        _accept(text);
        return;
      }
      switch (widget.source) {
        case ImportSource.clipboard:
          await _paste();
          return;
        case ImportSource.file:
          await _pick(qr: false);
          return;
        case ImportSource.qr:
          await _pick(qr: true);
          return;
        case ImportSource.input:
          return;
      }
    });
  }

  bool _tooLarge(String text) {
    const limit = 5 * 1024 * 1024;
    if (text.length > limit ||
        (text.length > limit ~/ 3 && utf8.encode(text).length > limit)) {
      setState(() {
        _preview = null;
        _error = FailureText(AppLocalizations.of(context).inputTooLarge, '');
      });
      return true;
    }
    return false;
  }

  void _accept(String text) {
    _paired = false;
    // Внешний ввод не попадает в поле, системную клавиатуру и историю
    // редактирования даже при неудачном разборе файла или QR.
    _input.clear();
    _partial = false;
    _analyze(text);
  }

  Future<void> _receive() async {
    if (!mounted) return;
    final link = await receiveFromPhone(
      context,
      openServer: widget.subscriptionOnly
          ? null
          : (cancelled) =>
                AndroidPairReceiver.start(cancelled, kind: PairKind.server),
    );
    if (!mounted || link == null) return;
    // Ссылка не попадает ни в системную клавиатуру, ни в поле ввода.
    final result =
        (!widget.subscriptionOnly ? PairServer.preview(link) : null) ??
        ImportService.singleSubscription(link);
    setState(() {
      _input.clear();
      _partial = false;
      _localFile = false;
      _paired = result is ImportSubscriptions || result is ImportNodes;
      _preview = _paired ? result : null;
      _error = _paired
          ? null
          : FailureText(AppLocalizations.of(context).pairRejected, '');
    });
  }

  Future<void> _pick({
    required bool qr,
    bool clipboard = false,
    bool gallery = false,
    bool receive = false,
  }) async {
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      String? text;
      if (qr && Platform.isAndroid && !clipboard && !gallery) {
        var paired = receive;
        if (!paired) {
          try {
            paired = (await AndroidPair.network()).tv;
          } on Object {
            // Сканирование обычной подписки работает и без локальной сети.
          }
        }
        if (!mounted) return;
        if (paired) {
          await _receive();
          return;
        }
        text = await showDialog<String>(
          context: context,
          builder: (_) => QrCamera(offerPair: () => paired = true),
        );
        if (paired && mounted) {
          await _receive();
          return;
        }
      } else if (clipboard) {
        final bytes = await Pasteboard.image;
        if (bytes == null || bytes.length > 16 * 1024 * 1024) {
          throw const FormatException();
        }
        text = await compute(readQrImage, bytes);
      } else if (Platform.isAndroid) {
        final bytes = await _documents.pick(
          qr ? LocalDocumentKind.qr : LocalDocumentKind.config,
        );
        if (bytes == null || !mounted) return;
        if (!qr &&
            !widget.subscriptionOnly &&
            (ProfileTransfer.matches(bytes) || ConfigZip.matches(bytes))) {
          await _archive(bytes);
          return;
        }
        text = qr
            ? await compute(readQrImage, bytes)
            : SubscriptionText.decode(bytes);
      } else {
        final result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: qr
              ? ['png', 'jpg', 'jpeg', 'bmp', 'webp']
              : ['txt', 'json', 'conf', 'url', 'list', 'happ'],
        );
        final path = result?.files.single.path;
        if (path == null) return;
        final file = File(path);
        if (await file.length() > (qr ? 16 : 5) * 1024 * 1024) {
          throw const FormatException();
        }
        final bytes = await file.readAsBytes();
        text = qr
            ? await compute(readQrImage, bytes)
            : SubscriptionText.decode(bytes);
      }
      if (mounted && text != null) _accept(text);
    } on Object {
      if (mounted) {
        setState(() {
          _preview = null;
          _error = FailureText(qr ? l.qrError : l.fileError, '');
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _archive(Uint8List bytes) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _input.clear();
      _preview = null;
      _error = null;
      _partial = false;
      _paired = false;
      _localFile = false;
    });
    final zip = ConfigZip.matches(bytes);
    try {
      final result = zip
          ? await compute(ConfigZip.preview, bytes)
          : await openProfileFile(context, bytes);
      if (!mounted || result == null) return;
      setState(() {
        _preview = result;
        _localFile = result is ImportNodes;
      });
    } on Object {
      if (!mounted) return;
      final l = AppLocalizations.of(context);
      setState(
        () => _error = FailureText(
          zip ? l.configZipInvalid : l.profileFileInvalid,
          '',
        ),
      );
    }
  }

  @override
  void dispose() {
    _documents.cancel();
    _input.dispose();
    super.dispose();
  }

  void _analyze([String? source]) {
    _paired = false;
    _localFile = false;
    final text = source ?? _input.text;
    if (_tooLarge(text)) return;
    final result = widget.subscriptionOnly
        ? ImportService.singleSubscription(text)
        : ImportService.analyze(text);
    final l = AppLocalizations.of(context);
    final reason = result is ImportFailure
        ? unsupportedLinkText(
            l,
            result.unsupported,
            platform: Theme.of(context).platform,
          )
        : null;
    // После проверки достаточно доменов и количества записей.
    if (result is! ImportFailure ||
        reason != null ||
        result.code == ImportFailureCode.wireguardConfig) {
      FocusScope.of(context).unfocus();
      _input.clear();
    }
    setState(() {
      _preview = result is ImportFailure ? null : result;
      _error = result is ImportFailure
          ? widget.subscriptionOnly &&
                    result.code == ImportFailureCode.invalidDeepLink
                ? FailureText(
                    l.failSubInvalidUrlTitle,
                    l.failSubInvalidUrlAction,
                  )
                : reason != null
                ? FailureText(l.failImportUnsupportedLinkTitle, reason)
                : importFailureText(l, result.code)
          : null;
    });
  }

  Future<void> _paste() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted || _saving) return;
      final text = data?.text;
      if (text == null || text.trim().isEmpty) throw const FormatException();
      _accept(text);
    } on Object {
      if (mounted && !_saving) {
        setState(() {
          _preview = null;
          _partial = false;
          _paired = false;
          _error = FailureText(AppLocalizations.of(context).clipboardError, '');
        });
      }
    }
  }

  Future<void> _manual() async {
    if (_saving || widget.subscriptionOnly) return;
    FocusScope.of(context).unfocus();
    final server = await showManualServer(context);
    if (!mounted || server == null || _saving) return;
    // У мастера уже было явное подтверждение. В поле обычного импорта
    // не подставляем исходник, в нём есть учётные данные.
    final result = ImportService.analyze(server.rawSource);
    if (result is! ImportNodes ||
        result.parsed.nodes.length != 1 ||
        result.parsed.nodes.single.node != server) {
      setState(() {
        _error = FailureText(AppLocalizations.of(context).wizardRoundTrip, '');
      });
      return;
    }
    _input.clear();
    _partial = false;
    _preview = result;
    _paired = false;
    await _save();
  }

  Future<void> _save() async {
    if (_saving) return;
    final result = _preview;
    var saved = 0;
    var accepted = 0;
    var rejected = 0;
    final skipped = <(String?, List<int>, Set<UnsupportedLink>)>[];
    final repository = ref.read(subscriptionRepositoryProvider);
    final db = ref.read(appDatabaseProvider);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      switch (result) {
        case ImportNodes(:final parsed):
          final added = await repository.addManualNodes([
            for (final entry in parsed.nodes) entry.node,
          ]);
          if (added.isEmpty && mounted) {
            setState(
              () => _error = FailureText(
                AppLocalizations.of(context).dupNode,
                '',
              ),
            );
            return;
          }
          accepted = added.length;
          rejected = parsed.failures.length;
          if (rejected > 0) {
            skipped.add((
              null,
              parsed.failures.map((f) => f.position).toList(),
              UnsupportedLink.fromFailures(parsed.failures),
            ));
          }
        case ImportSubscriptions(:final links):
          for (final link in links) {
            final imported = await repository.add(link.url, name: link.name);
            accepted += imported.accepted;
            rejected += imported.skipped.length;
            if (imported.skipped.isNotEmpty) {
              skipped.add((
                Uri.parse(link.url).authority,
                imported.skipped,
                imported.unsupported,
              ));
            }
            saved++;
            if (widget.subscriptionOnly) {
              await db.transaction(() async {
                const key = SubscriptionRepository.selectedNodeKey;
                if (await db.settingsDao.get(key) != null ||
                    (await db.subscriptionsDao.all()).length != 1) {
                  return;
                }
                final rows = await db.serverNodesDao.bySubscription(
                  imported.subscriptionId,
                );
                final id = ServerGroup.firstUsable(
                  rows,
                  protectPairs: Platform.isAndroid,
                );
                if (id != null) await db.settingsDao.put(key, id.toString());
              });
            }
          }
        default:
          return;
      }
      if (mounted && skipped.isNotEmpty) {
        setState(() => _saving = false);
        final l = AppLocalizations.of(context);
        await showDialog<void>(
          context: context,
          builder: (ctx) => SurfaceAlert(
            title: Text(l.partialProfile),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.importAccepted(accepted, rejected)),
                for (final (domain, positions, unsupported) in skipped) ...[
                  const SizedBox(height: 8),
                  if (domain != null)
                    Text(domain, textDirection: TextDirection.ltr),
                  Text(l.invalidEntries(positions.take(10).join(', '))),
                  if (unsupportedLinkText(
                        l,
                        unsupported,
                        platform: Theme.of(ctx).platform,
                      )
                      case final reason?)
                    Text(reason),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
              ),
            ],
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on SubscriptionFailure catch (error) {
      if (mounted) {
        setState(
          () => _error = subscriptionFailureText(
            AppLocalizations.of(context),
            error,
          ),
        );
      }
    } on Object {
      if (mounted) {
        setState(
          () => _error = FailureText(
            AppLocalizations.of(context).storageFailed,
            '',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          // При повторе не отправляем уже успешно добавленные ссылки.
          if (result is ImportSubscriptions &&
              saved > 0 &&
              saved < result.links.length) {
            final remaining = result.links.skip(saved).toList();
            _preview = ImportSubscriptions(remaining);
            _input.clear();
            _partial = true;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final preview = _preview;
    final summary = switch (preview) {
      ImportNodes(:final parsed) => l.serverCount(parsed.nodes.length),
      ImportSubscriptions(:final links) => l.linkCount(links.length),
      _ => null,
    };
    return PopScope(
      canPop: !_saving,
      child: widget.subscriptionOnly
          ? GlassSheet(
              title: Text(
                widget.source == ImportSource.qr && preview == null
                    ? l.qrAction
                    : l.homeEmptyTitle,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (preview is ImportSubscriptions) ...[
                    if (_paired) ...[
                      Text(l.pairReceived),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Icon(
                          Icons.link_rounded,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            Uri.parse(preview.links.single.url).host,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(l.linkCount(1)),
                  ] else if (!_saving && widget.source == ImportSource.qr) ...[
                    TextButton.icon(
                      onPressed: () => _pick(qr: true),
                      icon: const Icon(Icons.qr_code_scanner),
                      label: Text(Platform.isAndroid ? l.qrAction : l.qrImage),
                    ),
                    if (Platform.isAndroid)
                      TextButton.icon(
                        onPressed: () => _pick(qr: true, gallery: true),
                        icon: const Icon(Icons.photo_outlined),
                        label: Text(l.qrImage),
                      ),
                    if (Platform.isAndroid) _receiveButton(l),
                    if (Platform.isWindows)
                      TextButton.icon(
                        onPressed: () => _pick(qr: true, clipboard: true),
                        icon: const Icon(Icons.screenshot_monitor),
                        label: Text(l.clipboardQr),
                      ),
                  ],
                  if (_error case final error?) ...[
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error.title,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                    if (error.action.isNotEmpty) Text(error.action),
                  ],
                  if (!_saving)
                    TextButton.icon(
                      key: const Key('backup-from-import'),
                      onPressed: () async {
                        final restored = await showBackupDialog(
                          context,
                          BackupAction.restore,
                        );
                        if (restored && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.restore_outlined),
                      label: Text(l.backupImport),
                    ),
                  if (_saving)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: LinearProgressIndicator(),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
                if (preview is ImportSubscriptions)
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l.addAction),
                  ),
              ],
            )
          : GlassSheet(
              title: Row(
                children: [
                  Icon(
                    Icons.add_link_rounded,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.importTitle)),
                ],
              ),
              content: SizedBox(
                width: 440,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _input,
                      autofocus: widget.source == ImportSource.input,
                      keyboardType: TextInputType.multiline,
                      enableIMEPersonalizedLearning: false,
                      enabled: !_saving,
                      minLines: 2,
                      maxLines: 4,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(labelText: l.inputLabel),
                      onChanged: (_) => setState(() {
                        _paired = false;
                        _localFile = false;
                        _partial = false;
                        _preview = null;
                        _error = null;
                      }),
                    ),
                    Wrap(
                      children: [
                        TextButton.icon(
                          onPressed: _saving ? null : () => _pick(qr: false),
                          icon: const Icon(Icons.folder_open),
                          label: Text(l.filesAction),
                        ),
                        TextButton.icon(
                          onPressed: _saving ? null : () => _pick(qr: true),
                          icon: const Icon(Icons.qr_code_scanner),
                          label: Text(l.qrAction),
                        ),
                        if (Platform.isAndroid)
                          TextButton.icon(
                            onPressed: _saving
                                ? null
                                : () => _pick(qr: true, gallery: true),
                            icon: const Icon(Icons.photo_outlined),
                            label: Text(l.qrImage),
                          ),
                        if (Platform.isAndroid) _receiveButton(l),
                        if (Platform.isWindows)
                          Semantics(
                            hint: l.qrScreenHint,
                            child: TextButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => _pick(qr: true, clipboard: true),
                              icon: const Icon(Icons.screenshot_monitor),
                              label: Text(l.clipboardQr),
                            ),
                          ),
                        TextButton.icon(
                          onPressed: _saving ? null : _paste,
                          icon: const Icon(Icons.content_paste),
                          label: Text(l.pasteAction),
                        ),
                        TextButton.icon(
                          key: const Key('manual-create'),
                          onPressed: _saving ? null : _manual,
                          icon: const Icon(Icons.tune_rounded),
                          label: Text(l.wizardCreate),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.science_outlined),
                          onPressed: _saving
                              ? null
                              : () {
                                  _accept(
                                    'socks://demo.invalid:1080#${Uri.encodeComponent(l.sampleName)}',
                                  );
                                },
                          label: Text(l.sampleAction),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    if (preview is ImportSubscriptions) ...[
                      if (_paired) Text(l.pairReceived),
                      for (final domain
                          in preview.links
                              .map((item) => Uri.parse(item.url).authority)
                              .toSet())
                        Text(
                          domain,
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      const SizedBox(height: 8),
                    ],
                    if (_paired && preview is ImportNodes) ...[
                      Text(
                        l.pairServerReceived(
                          preview.parsed.nodes.single.node.summary.protocol
                              .toUpperCase(),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_localFile && preview is ImportNodes)
                      Text(l.profileFileLocal),
                    if (_partial) Text(l.partialImport),
                    if (preview is ImportNodes &&
                        preview.parsed.failures.isNotEmpty) ...[
                      Text(
                        l.invalidEntries(
                          preview.parsed.failures
                              .take(10)
                              .map((failure) => failure.position)
                              .join(', '),
                        ),
                      ),
                      if (unsupportedLinkText(
                            l,
                            UnsupportedLink.fromFailures(
                              preview.parsed.failures,
                            ),
                            platform: Theme.of(context).platform,
                          )
                          case final reason?)
                        Text(reason),
                      const SizedBox(height: 8),
                    ],
                    if (preview is ImportNodes &&
                        preview.parsed.format ==
                            SubscriptionFormat.wireguardConfig)
                      Text(
                        preview.parsed.nodes.length == 1
                            ? l.wireguardPreview
                            : l.wireguardBatchPreview,
                      ),
                    if (summary != null)
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(summary)),
                        ],
                      )
                    else if (_error == null)
                      Text(
                        l.privateLink,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (_error case final error?) ...[
                      Text(
                        error.title,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      if (error.action.isNotEmpty) Text(error.action),
                    ],
                    if (_saving) const LinearProgressIndicator(),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
                FilledButton(
                  onPressed: _saving
                      ? null
                      : preview == null
                      ? _analyze
                      : _save,
                  child: Text(preview == null ? l.previewAction : l.addAction),
                ),
              ],
            ),
    );
  }

  Widget _receiveButton(AppLocalizations l) => TextButton.icon(
    key: const Key('import-from-phone'),
    onPressed: _saving ? null : () => _pick(qr: true, receive: true),
    icon: const Icon(Icons.cast_rounded),
    label: Text(l.pairReceive),
  );
}
