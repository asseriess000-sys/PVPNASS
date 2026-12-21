import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/core/di/providers.dart';
import 'package:pvpnass/domain/settings/app_preferences.dart';
import 'package:pvpnass/features/import/import_dialog.dart';
import 'package:pvpnass/features/settings/backup_tile.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({required this.onImport, super.key});
  final Future<void> Function(ImportSource, [String?]) onImport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final canvas = Color.alphaBlend(
      theme.colorScheme.secondary.withValues(alpha: .038),
      theme.scaffoldBackgroundColor,
    );
    final l = AppLocalizations.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 680;
    final header = Padding(
      padding: EdgeInsets.fromLTRB(narrow ? 18 : 28, 10, narrow ? 8 : 20, 6),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      width: 36,
                      height: 36,
                      cacheWidth: (48 * MediaQuery.devicePixelRatioOf(context))
                          .ceil(),
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.appTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        Text(
                          l.appSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          SurfaceMenuButton<LanguagePreference>(
            tooltip: l.settingsLanguage,
            initialValue: ref.watch(appPreferencesProvider).language,
            onSelected: ref.read(appPreferencesProvider.notifier).setLanguage,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: LanguagePreference.system,
                child: Text(l.languageSystem),
              ),
              PopupMenuItem(
                value: LanguagePreference.russian,
                child: Text(l.languageRussian),
              ),
              PopupMenuItem(
                value: LanguagePreference.english,
                child: Text(l.languageEnglish),
              ),
            ],
            icon: const Icon(Icons.language_rounded, size: 23),
          ),
        ],
      ),
    );
    return ColoredBox(
      color: canvas,
      child: SafeArea(
        child: Column(
          children: [
            header,
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final wide =
                      box.maxWidth >= 710 &&
                      MediaQuery.textScalerOf(context).scale(14) < 21;
                  final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
                  final title = Text(
                    l.introTitle,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: wide ? Colors.white : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: wide ? 36 : 32,
                      letterSpacing: -1.1,
                      height: 1.13,
                    ),
                  );
                  final art = RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/earth.jpg',
                          fit: BoxFit.cover,
                          alignment: const Alignment(.1, -.38),
                          excludeFromSemantics: true,
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                canvas,
                                canvas.withValues(alpha: 0),
                                canvas.withValues(alpha: 0),
                                if (wide)
                                  Color.lerp(
                                    Colors.black,
                                    theme.colorScheme.secondary,
                                    .09,
                                  )!
                                else
                                  canvas,
                              ],
                              stops: const [0, .23, .57, 1],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  final form = _WelcomeForm(onImport: onImport, wide: wide);
                  if (wide) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1120),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                28,
                                18,
                                28,
                                34,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(26),
                                      child: SizedBox(
                                        height: (box.maxHeight - 64)
                                            .clamp(440, 650)
                                            .toDouble(),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            art,
                                            Align(
                                              alignment: Alignment.bottomLeft,
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  28,
                                                ),
                                                child: title,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: box.maxWidth > 900 ? 54 : 26),
                                  Expanded(child: form),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  // При открытой клавиатуре форма и фокус не меняют родителя.
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: keyboard
                              ? 0
                              : (box.maxHeight - 335)
                                    .clamp(
                                      128,
                                      (box.maxWidth * 1.22).clamp(128, 540),
                                    )
                                    .toDouble(),
                          child: art,
                        ),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 524),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(23, 4, 23, 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (!keyboard) ...[
                                    Text(
                                      l.homeEmptyTitle,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                  form,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeForm extends StatefulWidget {
  const _WelcomeForm({required this.onImport, required this.wide});
  final bool wide;
  final Future<void> Function(ImportSource, [String?]) onImport;

  @override
  State<_WelcomeForm> createState() => _WelcomeFormState();
}

class _WelcomeFormState extends State<_WelcomeForm> {
  final _text = TextEditingController();
  bool _ready = false;
  bool _opening = false;
  String? _error;
  static const _limit = 65536;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _changed(String value) {
    final ready = value.trim().isNotEmpty;
    if (_ready != ready || _error != null) {
      setState(() {
        _ready = ready;
        _error = null;
      });
    }
  }

  Future<void> _paste() async {
    final l = AppLocalizations.of(context);
    try {
      final raw = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      if (!mounted) return;
      if (raw != null && raw.trim().isNotEmpty) {
        if (raw.length > _limit || raw.trim().contains('\n')) {
          setState(
            () => _error = raw.length > _limit
                ? l.inputTooLarge
                : l.failSubInvalidUrlAction,
          );
        } else {
          _text.text = raw.trim();
          _changed(_text.text);
        }
        return;
      }
    } on PlatformException {
      // Пользователь может ввести ссылку вручную.
    }
    if (mounted) setState(() => _error = l.clipboardError);
  }

  Future<void> _open(ImportSource source, [String? text]) async {
    if (_opening) return;
    _opening = true;
    FocusScope.of(context).unfocus();
    try {
      await widget.onImport(source, text);
    } finally {
      _opening = false;
    }
  }

  Future<void> _continue() async {
    if (_ready) await _open(ImportSource.input, _text.text.trim());
  }

  // Сохраняем короткий первый экран. Переезд на другое устройство
  // доступен даже без адреса подписки и без разрешения на камеру.
  Widget _linkMenu(BuildContext overlay, EditableTextState field) {
    final media = MediaQuery.of(overlay);
    final anchor = field.contextMenuAnchors.primaryAnchor;
    final offset = Offset(10, media.padding.top + 10);
    final items = <ContextMenuButtonItem>[
      ...field.contextMenuButtonItems,
      ContextMenuButtonItem(
        label: AppLocalizations.of(context).backupShort,
        onPressed: () async {
          field.hideToolbar();
          if (_opening) return;
          _opening = true;
          try {
            await showBackupDialog(context, BackupAction.restore);
          } finally {
            _opening = false;
          }
        },
      ),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        10,
        offset.dy,
        10,
        media.viewInsets.bottom + 10,
      ),
      child: CustomSingleChildLayout(
        delegate: DesktopTextSelectionToolbarLayoutDelegate(
          anchor: anchor - offset,
        ),
        child: SizedBox(
          width: 218,
          child: Frost(
            menu: true,
            radius: 16,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in items)
                    TextButton(
                      onPressed: item.onPressed,
                      child: Text(
                        AdaptiveTextSelectionToolbar.getButtonLabel(
                          context,
                          item,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final c = theme.colorScheme;
    final mobile = theme.platform == TargetPlatform.android;
    final big = MediaQuery.textScalerOf(context).scale(14) > 20;
    final stroke = c.onSurface.withValues(alpha: .17);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
    );
    final paste = FilledButton(
      onPressed: _ready
          ? () {
              _text.clear();
              _changed('');
            }
          : _paste,
      style: FilledButton.styleFrom(
        backgroundColor: _ready ? c.surfaceContainerHighest : c.secondary,
        foregroundColor: _ready ? c.onSurface : c.onSecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      child: _ready
          ? Icon(
              Icons.close_rounded,
              semanticLabel: MaterialLocalizations.of(context)
                  .deleteButtonTooltip,
              size: 18,
            )
          : Text(
              l.pasteAction,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.wide) ...[
          Text(
            l.homeEmptyTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -.6,
            ),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          l.welcomeDescription,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 15,
            height: 1.42,
            color: c.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 21),
        Frost(
          radius: 18,
          menu: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('welcome-link'),
                    contextMenuBuilder: _linkMenu,
                    controller: _text,
                    onChanged: _changed,
                    onSubmitted: (_) => _continue(),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    enableSuggestions: false,
                    enableIMEPersonalizedLearning: false,
                    obscureText: true,
                    decoration: InputDecoration(
                      filled: false,
                      isDense: true,
                      hintText: l.welcomeLink,
                      hintStyle: TextStyle(
                        color: c.onSurfaceVariant,
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                if (!big) paste,
              ],
            ),
          ),
        ),
        if (big) Padding(padding: const EdgeInsets.only(top: 8), child: paste),
        if (_error case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(message, style: TextStyle(color: c.error)),
            ),
          ),
        MotionSize(
          duration: const Duration(milliseconds: 170),
          child: _ready
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        shape: shape,
                        minimumSize: const Size(0, 54),
                        backgroundColor: c.secondary,
                        foregroundColor: c.onSecondary,
                        disabledBackgroundColor: c.onSurface.withValues(
                          alpha: .12,
                        ),
                        disabledForegroundColor: c.onSurface.withValues(
                          alpha: .57,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      onPressed: _continue,
                      child: Text(
                        l.welcomeContinue,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            shape: shape,
            minimumSize: const Size(0, 53),
            side: BorderSide(color: stroke),
            foregroundColor: c.onSurface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          onPressed: () => _open(ImportSource.qr),
          icon: const Icon(Icons.qr_code_scanner_rounded, size: 21),
          label: Text(
            mobile ? l.qrAction : l.qrImage,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
