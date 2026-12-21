import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/files/android_documents.dart';
import 'package:pvpnass/data/themes/android_document.dart';
import 'package:pvpnass/data/themes/telegram_stickers.dart';
import 'package:pvpnass/features/home/sticker_previews.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/theme/studio.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/glass_card.dart';
import 'package:pvpnass/ui/widgets/glass_preferences.dart';
import 'package:pvpnass/ui/widgets/glow_background.dart';

/// При повторном «Поделиться» на открытом экране не теряем черновик.
class StickerTarget {
  void Function(Map<String, String>)? apply;
  Completer<void>? _picker;

  Future<void>? get picking => _picker?.future;

  Future<Map<String, String>?> _choose(
    BuildContext context,
    StickerPicker picker,
  ) async {
    if (_picker != null) return null;
    final done = _picker = Completer<void>();
    try {
      return await Navigator.of(context)
          .push(MaterialPageRoute<Map<String, String>>(builder: (_) => picker));
    } finally {
      _picker = null;
      done.complete();
    }
  }
}

final stickerTargetProvider = Provider<StickerTarget>((ref) => StickerTarget());

Future<Map<String, String>?> chooseStickers(
  BuildContext context, {
  String? url,
  Uint8List? bytes,
  String phase = 'off',
}) => ProviderScope.containerOf(context, listen: false)
    .read(stickerTargetProvider)
    ._choose(
      context,
      StickerPicker(initial: url, shared: bytes, initialPhase: phase),
    );

class StickerPicker extends ConsumerStatefulWidget {
  const StickerPicker({
    this.initial,
    this.shared,
    this.initialPhase = 'off',
    this.gateway,
    super.key,
  });
  final String? initial;
  final Uint8List? shared;
  final String initialPhase;
  final StickerGateway? gateway;
  @override
  ConsumerState<StickerPicker> createState() => _StickerPickerState();
}

class _StickerPickerState extends ConsumerState<StickerPicker> {
  final _input = TextEditingController();
  final _documents = AndroidThemePicker();
  late StickerGateway source;
  late StickerPreviews pool;
  final _chosen = <String, ButtonArtwork>{};
  final _ids = <String, String>{};
  late String phase;
  bool loading = false;
  bool processing = false;
  bool _single = false;
  TelegramSet? pack;
  String? _error;

  @override
  void initState() {
    super.initState();
    source = widget.gateway ?? PublicStickerGateway();
    pool = StickerPreviews(source);
    phase = widget.initialPhase;
    _input.text = widget.initial ?? '';
    if (widget.shared case final data?) {
      _single = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_choose(() => Future.value(data)));
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _releaseArtwork();
  }

  void _releaseArtwork({ButtonArtwork? keep}) {
    for (final item in _chosen.values.toSet()) {
      if (item != keep) item.releasePreview();
    }
  }

  void _clearPhase(String key) {
    final old = _chosen.remove(key);
    _ids.remove(key);
    if (old != null && !_chosen.containsValue(old)) old.releasePreview();
  }

  @override
  void dispose() {
    _releaseArtwork();
    _documents.cancel();
    pool.close();
    source.close();
    _input.dispose();
    super.dispose();
  }

  void _report(Object e) {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    setState(
      () => _error = switch (e) {
        StickerError.busy => l.studioTelegramRate,
        StickerError.tooLarge => l.studioTelegramOversize,
        StickerError.missing => l.studioTelegramMissing,
        StickerError.network || StickerError.invalid => l.studioTelegramNetwork,
        _ => l.themeImageError,
      },
    );
  }

  Future<void> _load() async {
    if (loading || processing) return;
    final name = StickerSetName.parse(_input.text);
    if (name == null) {
      setState(
        () => _error = AppLocalizations.of(context).studioTelegramLinkError,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      _error = null;
    });
    try {
      final result = await source.load(name);
      if (!mounted) return;
      setState(() {
        pack = result;
        _single = false;
      });
    } on Object catch (e) {
      _report(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _paste() async {
    try {
      final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      if (!mounted) return;
      if (text == null || StickerSetName.parse(text) == null) {
        setState(
          () => _error = AppLocalizations.of(context).studioTelegramLinkError,
        );
        return;
      }
      setState(() {
        _input.text = text.trim();
        _error = null;
      });
    } on Object {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context).studioTelegramLinkError,
        );
      }
    }
  }

  Future<void> _pickFile() async {
    if (loading || processing) return;
    setState(() => loading = true);
    try {
      final bytes = await _documents.picture();
      if (bytes == null || !mounted) return;
      setState(() {
        loading = false;
        _single = true;
      });
      await _choose(() => Future.value(bytes));
    } on DocumentTooLarge {
      _report(StickerError.tooLarge);
    } on Object catch (e) {
      _report(e);
    } finally {
      if (mounted && loading) setState(() => loading = false);
    }
  }

  Future<void> _choose(Future<Uint8List> Function() data, {String? id}) async {
    if (processing || loading) return;
    final key = phase;
    setState(() {
      processing = true;
      _error = null;
    });
    try {
      final existing = id == null
          ? null
          : _ids.entries.where((e) => e.value == id).firstOrNull?.key;
      final cached = _chosen[existing];
      ButtonArtwork picture;
      if (cached != null) {
        picture = cached;
      } else {
        final bytes = await data();
        if (!mounted) return;
        picture = await ButtonArtwork.prepare(bytes);
      }
      if (!mounted) return;
      if (!ref.read(studioVisibleProvider) ||
          !TickerMode.valuesOf(context).enabled) {
        picture.releasePreview();
      }
      setState(() {
        if (_chosen[key] != picture) _clearPhase(key);
        _chosen[key] = picture;
        if (id != null) {
          _ids[key] = id;
        } else {
          _ids.remove(key);
        }
      });
    } on Object catch (e) {
      _report(e);
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  void _all() {
    final art = _chosen[phase];
    final id = _ids[phase];
    if (art == null) return;
    setState(() {
      _releaseArtwork(keep: art);
      for (final key in ['off', 'busy', 'on']) {
        _chosen[key] = art;
        if (id != null) {
          _ids[key] = id;
        } else {
          _ids.remove(key);
        }
      }
    });
  }

  Future<void> _save() async {
    if (_chosen.isEmpty || loading || processing) return;
    setState(() {
      processing = true;
      _error = null;
    });
    try {
      final names = <ButtonArtwork, String>{};
      for (final item in _chosen.values.toSet()) {
        if (!mounted) return;
        names[item] = await item.stage(ref.read(draftPicturesProvider));
      }
      if (mounted) {
        // Редактор открывает первое полученное состояние. Сохраняем
        // показанный стикер первым и не подменяем пустые состояния.
        Navigator.pop(context, <String, String>{
          if (_chosen[phase] case final current?) phase: names[current]!,
          for (final entry in _chosen.entries)
            if (entry.key != phase) entry.key: names[entry.value]!,
        });
      }
    } on Object {
      if (mounted) {
        setState(() => _error = AppLocalizations.of(context).storageFailed);
      }
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  void _reset() {
    pool.close();
    if (widget.gateway == null) {
      source.close();
      source = PublicStickerGateway();
    }
    pool = StickerPreviews(source);
    setState(() {
      pack = null;
      _single = false;
      _input.clear();
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final section = pack;
    final initial = section == null && !_single;
    final locked = loading || processing;
    final chosen = _chosen.containsKey(phase);
    final display =
        ref.watch(studioVisibleProvider) &&
        TickerMode.valuesOf(context).enabled;
    ref.listen(studioVisibleProvider, (_, visible) {
      if (!visible) _releaseArtwork();
    });
    final motion =
        !MediaQuery.disableAnimationsOf(context) &&
        ref.watch(motionAllowedProvider) &&
        ref.watch(glassQualityProvider) != GlassQuality.low;
    final labels = {
      'off': l.previewOff,
      'busy': l.previewBusy,
      'on': l.previewOn,
    };
    final short =
        MediaQuery.sizeOf(context).height < 620 ||
        MediaQuery.textScalerOf(context).scale(14) > 19;
    final phaseBar = Row(
      children: [
        for (final k in labels.keys)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Semantics(
                selected: phase == k,
                button: true,
                value: _chosen.containsKey(k) ? l.studioTelegramSelected : null,
                child: Material(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: phase == k
                          ? c.secondary
                          : c.outlineVariant.withValues(alpha: .5),
                      width: phase == k ? 1.6 : 1,
                    ),
                  ),
                  color: phase == k
                      ? c.secondary.withValues(alpha: .14)
                      : c.surface.withValues(alpha: .63),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('sticker-phase-$k'),
                    onTap: locked
                        ? null
                        : () => setState(() {
                            if (_single &&
                                _chosen.length == 1 &&
                                _chosen.containsKey(phase) &&
                                k != phase) {
                              _chosen[k] = _chosen.remove(phase)!;
                            }
                            phase = k;
                            _error = null;
                          }),
                    child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox.square(
                            dimension: short ? 42 : 60,
                            child:
                                (display ? _chosen[k] : null)?.view(
                                  animate: motion && k == phase,
                                ) ??
                                Icon(
                                  switch (k) {
                                    'busy' => Icons.more_horiz_rounded,
                                    'on' => Icons.bolt_rounded,
                                    _ => Icons.power_settings_new_rounded,
                                  },
                                  color: c.onSurfaceVariant.withValues(
                                    alpha: .6,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            child: Text(
                              labels[k]!,
                              maxLines: 1,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: phase == k ? c.secondary : c.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    final form = GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.secondary.withValues(alpha: .16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Icon(Icons.send_rounded, color: c.secondary, size: 30),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(l.studioTelegramNote, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 18),
          TextField(
            key: const Key('sticker-url'),
            controller: _input,
            enabled: !locked,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            maxLength: 256,
            onSubmitted: (_) => unawaited(_load()),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: l.studioTelegramInput,
              hintText: l.studioTelegramExample,
              counterText: '',
              suffixIcon: IconButton(
                key: const Key('sticker-paste'),
                onPressed: locked ? null : _paste,
                tooltip: l.pasteLink,
                icon: const Icon(Icons.content_paste_rounded),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.studioTelegramPrivacy,
            style: theme.textTheme.bodySmall?.copyWith(
              color: c.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('sticker-load'),
            onPressed: locked ? null : _load,
            icon: const Icon(Icons.cloud_download_outlined),
            label: Text(l.studioTelegramFetch),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            key: const Key('sticker-file'),
            onPressed: locked ? null : _pickFile,
            icon: const Icon(Icons.folder_open_rounded),
            label: Text(l.studioTelegramLocal),
          ),
        ],
      ),
    );

    final actionBar = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        phaseBar,
        // Высота одинакова у подсказки, действий и загрузки. Учитываем
        // перенос подписей при крупном шрифте и коротком экране.
        IndexedStack(
          alignment: AlignmentDirectional.centerStart,
          index: processing && !initial ? 2 : (chosen ? 1 : 0),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.image_outlined,
                    size: 20,
                    color: c.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.nativeStickerEmpty,
                      key: const Key('sticker-empty'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: chosen ? const Key('sticker-all') : null,
                      onPressed: locked || !chosen ? null : _all,
                      icon: const Icon(Icons.layers_outlined, size: 18),
                      label: Text(l.studioTelegramEvery),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('sticker-clear'),
                  onPressed: locked || !chosen
                      ? null
                      : () => setState(() => _clearPhase(phase)),
                  tooltip: l.studioTelegramClear,
                  icon: const Icon(Icons.clear_rounded),
                ),
              ],
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (processing && !initial)
                  const LinearProgressIndicator()
                else
                  const SizedBox(height: 4),
                const SizedBox(height: 6),
                Text(l.studioTelegramLoading, style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ],
    );
    final status = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loading || processing && initial) ...[
          const LinearProgressIndicator(),
          if (processing)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                l.studioTelegramLoading,
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
        if (_error case final message?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Semantics(
              liveRegion: true,
              child: Text(message, style: TextStyle(color: c.error)),
            ),
          ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 2,
        scrolledUnderElevation: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            section?.title ??
                (_single ? l.studioTelegramShared : l.studioTelegram),
            maxLines: 1,
          ),
        ),
        actions: [
          if (!initial)
            IconButton(
              icon: const Icon(Icons.change_circle_outlined),
              tooltip: l.studioTelegramAnother,
              onPressed: locked ? null : _reset,
            ),
        ],
      ),
      body: GlowBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    if (!initial && !short) ...[
                      const SizedBox(height: 10),
                      actionBar,
                    ],
                    if (!initial && !short) status,
                    Expanded(
                      child: CustomScrollView(
                        key: ValueKey(
                          section?.name ?? (_single ? '_file' : '_form'),
                        ),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        scrollCacheExtent: const ScrollCacheExtent.pixels(80),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 12),
                                if (initial) ...[
                                  if (_chosen.isNotEmpty) actionBar,
                                  status,
                                  form,
                                ] else ...[
                                  if (short) ...[actionBar, status],
                                  if (section != null) ...[
                                    Text(
                                      l.studioTelegramCount(
                                        section.items.length,
                                      ),
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      l.studioTelegramPick,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ] else ...[
                                    Text(
                                      l.studioTelegramShareHint,
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                    const SizedBox(height: 14),
                                    OutlinedButton.icon(
                                      onPressed: locked ? null : _pickFile,
                                      icon: const Icon(
                                        Icons.folder_open_rounded,
                                      ),
                                      label: Text(l.studioTelegramLocal),
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                          if (section != null)
                            SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 104,
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                  ),
                              delegate: SliverChildBuilderDelegate(
                                (context, i) {
                                  final item = section.items[i];
                                  final selected = _ids[phase] == item.id;
                                  final kind = switch (item.kind) {
                                    StickerKind.image => l.studioTelegramStill,
                                    StickerKind.vector =>
                                      l.studioTelegramVector,
                                    StickerKind.video => l.studioTelegramVideo,
                                  };
                                  return Semantics(
                                    label: l.studioTelegramItem(i + 1, kind),
                                    button: true,
                                    selected: selected,
                                    child: Material(
                                      clipBehavior: Clip.antiAlias,
                                      color: selected
                                          ? c.secondary.withValues(alpha: .17)
                                          : c.surface.withValues(alpha: .77),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                        side: BorderSide(
                                          color: selected
                                              ? c.secondary
                                              : c.outlineVariant.withValues(
                                                  alpha: .45,
                                                ),
                                          width: selected ? 1.6 : 1,
                                        ),
                                      ),
                                      child: InkWell(
                                        key: ValueKey('sticker-item-$i'),
                                        onTap: locked
                                            ? null
                                            : () => _choose(
                                                () => source.file(item.id),
                                                id: item.id,
                                              ),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Padding(
                                              padding: const EdgeInsets.all(9),
                                              child: StickerThumbnail(
                                                item: item,
                                                pool: pool,
                                              ),
                                            ),
                                            if (selected ||
                                                item.kind != StickerKind.image)
                                              PositionedDirectional(
                                                bottom: 4,
                                                end: 4,
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    color: selected
                                                        ? c.secondary
                                                        : c.surface.withValues(
                                                            alpha: .88,
                                                          ),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(3),
                                                    child: Icon(
                                                      selected
                                                          ? Icons.check_rounded
                                                          : item.kind ==
                                                                StickerKind
                                                                    .vector
                                                          ? Icons
                                                                .auto_awesome_rounded
                                                          : Icons
                                                                .play_arrow_rounded,
                                                      color: selected
                                                          ? c.onSecondary
                                                          : c.onSurfaceVariant,
                                                      size: 13,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                childCount: section.items.length,
                                addAutomaticKeepAlives: false,
                              ),
                            ),
                          const SliverToBoxAdapter(child: SizedBox(height: 20)),
                        ],
                      ),
                    ),
                    if (_chosen.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const Key('sticker-save'),
                            onPressed: locked ? null : _save,
                            icon: const Icon(Icons.check_rounded),
                            label: Text(l.studioTelegramChoose),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
