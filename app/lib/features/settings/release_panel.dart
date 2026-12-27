import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/updates/release_notes.dart';
import 'package:pvpnass/data/updates/releases.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

String releaseDescription(BuildContext context, ReleaseAsset asset) {
  final l = AppLocalizations.of(context);
  final channel = asset.version.preview ? l.releasePreview : l.releaseStable;
  final bytes = asset.size;
  if (bytes == null) return channel;
  final mb = NumberFormat('0.0', l.localeName).format(bytes / 1000000);
  return '$channel · ${l.releaseSize(mb)}';
}

/// Одна и та же вёрстка для доступного и уже установленного выпуска.
/// Наличие пакета, а не содержимое описания, определяет действия.
class ReleasePanel extends StatefulWidget {
  const ReleasePanel({
    required this.current,
    required this.notes,
    required this.onClose,
    this.asset,
    this.onInstall,
    this.onDownload,
    this.busy = false,
    this.installing = false,
    this.progress,
    this.error,
    this.stalePackage = false,
    super.key,
  });
  final String current;
  final String notes;
  final ReleaseAsset? asset;
  final VoidCallback onClose;
  final VoidCallback? onInstall;
  final VoidCallback? onDownload;
  final bool busy;
  final bool installing;
  final int? progress;
  final String? error;

  /// Старое подтверждение нельзя использовать для другого файла или канала.
  final bool stalePackage;

  @override
  State<ReleasePanel> createState() => _ReleasePanelState();
}

class _ReleasePanelState extends State<ReleasePanel> {
  final _scroll = ScrollController();
  late ReleaseNotes _groups;

  void _parse() {
    _groups = releaseNotes(
      widget.notes,
      Localizations.localeOf(context).languageCode,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _parse();
  }

  @override
  void didUpdateWidget(ReleasePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.notes != oldWidget.notes) _parse();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final mat = MaterialLocalizations.of(context);
    final asset = widget.asset;
    final closeOnly = asset == null || widget.stalePackage;
    final canClose = !widget.installing ? widget.onClose : null;
    final accent = c.secondary;
    final button = c.secondary;
    final ink = c.onSurface;
    final muted = c.onSurfaceVariant;
    final border = ink.withValues(alpha: .10);
    final hint = switch (theme.platform) {
      TargetPlatform.android => l.releaseHint,
      TargetPlatform.linux => l.releaseLinuxHint,
      _ => l.releaseWindowsHint,
    };
    final small = MediaQuery.sizeOf(context).width < 380;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final progress = widget.progress;
    final label = widget.installing
        ? l.releaseVerified
        : progress == 100
        ? l.releaseCheckFile
        : progress == null
        ? l.releaseFetching
        : '${l.releaseFetching}  $progress%';

    final header = Row(
      children: [
        if (!small && scale < 1.5) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: Icon(Icons.rocket_launch_rounded, size: 23, color: accent),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                asset == null ? l.releaseHistory : l.updateReady,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                  letterSpacing: -.35,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(9),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                child: Wrap(
                  spacing: 7,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l.releaseTag(widget.current),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: asset == null ? accent : muted,
                      ),
                    ),
                    if (asset != null) ...[
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: accent,
                      ),
                      Text(
                        l.releaseTag(asset.version.name),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (asset != null && asset.size != null) ...[
                const SizedBox(height: 5),
                Text(
                  releaseDescription(context, asset),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ],
          ),
        ),
        IconButton(
          onPressed: canClose,
          tooltip: mat.closeButtonTooltip,
          icon: Icon(
            Icons.close_rounded,
            color: canClose == null ? c.outline : muted,
            size: 22,
          ),
        ),
      ],
    );
    final notes = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, group) in _groups.entries.indexed) ...[
          if (i > 0) const SizedBox(height: 19),
          _NoteGroup(
            group.key,
            group.value,
            ink: ink,
            muted: muted,
            dark: dark,
          ),
        ],
        if (asset != null) ...[
          if (_groups.isEmpty) Text(hint, style: TextStyle(color: muted)),
          const SizedBox(height: 12),
          Divider(color: border),
          ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 6),
            leading: Icon(
              Icons.verified_user_outlined,
              size: 19,
              color: accent,
            ),
            textColor: accent,
            collapsedTextColor: muted,
            title: Text(
              l.releaseDetails,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_groups.isNotEmpty)
                Text(
                  hint,
                  style: TextStyle(fontSize: 13, color: muted, height: 1.45),
                ),
              const SizedBox(height: 12),
              SelectableText(
                asset.file,
                style: TextStyle(color: ink, fontSize: 13),
              ),
              const SizedBox(height: 8),
              SelectableText(
                l.releaseHash(asset.digest),
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: muted,
                ),
              ),
              if (!widget.stalePackage)
                TextButton.icon(
                  onPressed: widget.busy ? null : widget.onDownload,
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(l.updateDownload),
                ),
            ],
          ),
        ],
      ],
    );
    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.error case final message?)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: TextStyle(color: c.error, fontSize: 13),
              ),
            ),
          ),
        if (widget.busy) ...[
          LinearProgressIndicator(
            borderRadius: BorderRadius.circular(8),
            color: accent,
            backgroundColor: border,
            value: widget.installing || progress == null || progress == 100
                ? null
                : progress / 100,
            semanticsLabel: label,
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(color: ink, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ] else
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: button,
              foregroundColor: c.onSecondary,
              minimumSize: const Size(0, 51),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              textStyle: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(17),
              ),
            ),
            onPressed: closeOnly ? canClose : widget.onInstall,
            child: Text(
              closeOnly
                  ? mat.closeButtonLabel
                  : asset.size != null && widget.error != null
                  ? l.releaseAndroidRetry
                  : asset.size != null &&
                        theme.platform == TargetPlatform.android
                  ? l.releaseTransfer
                  : l.releaseTo(asset.version.name),
              textAlign: TextAlign.center,
            ),
          ),
        if (!closeOnly && !widget.installing)
          TextButton(
            onPressed: canClose,
            style: TextButton.styleFrom(foregroundColor: muted),
            child: Text(mat.cancelButtonLabel),
          ),
      ],
    );
    return SurfaceDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 492, maxHeight: 694),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          small ? 13 : 18,
          20,
          small ? 13 : 18,
          closeOnly || widget.installing ? 18 : 5,
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            // На коротком экране или с очень крупным шрифтом прокручивается
            // всё окно. Не оставляем текст в области высотой в одну строку.
            final together =
                box.maxHeight < 410 * scale ||
                box.maxWidth < 225 * scale ||
                scale > 1.4;
            Widget inset(Widget child) => Container(
              decoration: BoxDecoration(
                color: Color.lerp(
                  c.surface,
                  dark ? Colors.black : Colors.white,
                  .34,
                )!.withValues(alpha: .42),
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(17),
              ),
              clipBehavior: Clip.antiAlias,
              width: double.infinity,
              child: child,
            );
            Widget scroll(Widget child) => ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: RawScrollbar(
                controller: _scroll,
                thumbVisibility: true,
                thumbColor: muted.withValues(alpha: .42),
                thickness: 3,
                radius: const Radius.circular(6),
                crossAxisMargin: 4,
                mainAxisMargin: 12,
                child: SingleChildScrollView(
                  controller: _scroll,
                  physics: const ClampingScrollPhysics(),
                  padding: together
                      ? const EdgeInsets.only(right: 6)
                      : const EdgeInsets.fromLTRB(14, 15, 16, 8),
                  child: child,
                ),
              ),
            );
            const gap = SizedBox(height: 17);
            if (together) {
              return scroll(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    header,
                    gap,
                    inset(
                      Padding(padding: const EdgeInsets.all(12), child: notes),
                    ),
                    gap,
                    actions,
                  ],
                ),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                header,
                gap,
                Flexible(child: inset(scroll(notes))),
                gap,
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NoteGroup extends StatelessWidget {
  const _NoteGroup(
    this.kind,
    this.items, {
    required this.ink,
    required this.muted,
    required this.dark,
  });
  final ChangeKind kind;
  final List<ReleaseNote> items;
  final Color ink;
  final Color muted;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (label, icon, color) = switch (kind) {
      ChangeKind.added => (
        l.releaseNew,
        Icons.auto_awesome_rounded,
        dark ? const Color(0xff69e4ae) : const Color(0xff086944),
      ),
      ChangeKind.improved => (
        l.releaseBetter,
        Icons.bolt_rounded,
        dark ? const Color(0xff72ceff) : const Color(0xff075d99),
      ),
      ChangeKind.fixed => (
        l.releaseFixes,
        Icons.build_rounded,
        dark ? const Color(0xffffc476) : const Color(0xff8a4c02),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: .115),
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final note in items)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(3, 8, 9, 0),
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (note.title.isNotEmpty)
                          TextSpan(
                            text: note.title,
                            style: TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        TextSpan(
                          text: note.title.isEmpty
                              ? note.detail
                              : ' ${note.detail}',
                        ),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
