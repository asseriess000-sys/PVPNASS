import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/tokens/tokens.dart';
import 'package:pvpnass/ui/widgets/frost.dart';
import 'package:pvpnass/ui/widgets/glass_controls.dart';

// Масштаб Android бывает нелинейным. Измеряем размер реального заголовка.
bool androidSettingsFitInline(BuildContext context) =>
    MediaQuery.sizeOf(context).width >=
    136 + MediaQuery.textScalerOf(context).scale(16) * 9;

/// При большом масштабе оставляем подписи всю ширину до кнопки справки.
/// Нажатие на текст и сам переключатель меняет одно и то же значение.
class AndroidSettingsSwitch extends StatelessWidget {
  const AndroidSettingsSwitch({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    if (androidSettingsFitInline(context)) {
      return GlassSwitch(
        title: Text(title),
        value: value,
        onChanged: onChanged,
      );
    }
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 0, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.bodyLarge),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: ExcludeFocus(
                  child: Switch(value: value, onChanged: onChanged),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Одна поверхность на раздел. Разделитель начинается там же, где текст.
class AndroidSettingsGroup extends StatelessWidget {
  const AndroidSettingsGroup({
    required this.children,
    this.withIcons = false,
    super.key,
  });

  final List<Widget> children;
  final bool withIcons;

  static const double _inset = PvSpace.md;
  static const _icon = 36.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    return Frost(
      padding: EdgeInsets.symmetric(vertical: withIcons ? 0 : PvSpace.xs),
      child: AndroidSettingsRows(
        inset:
            _inset +
            (withIcons && androidSettingsFitInline(context) ? _icon + _gap : 0),
        children: children,
      ),
    );
  }
}

class AndroidSettingsRows extends StatelessWidget {
  const AndroidSettingsRows({
    required this.children,
    this.inset = PvSpace.md,
    super.key,
  });

  final List<Widget> children;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, item) in children.indexed) ...[
          if (index != 0)
            Divider(
              thickness: 1 / MediaQuery.devicePixelRatioOf(context),
              height: 1,
              indent: inset,
              endIndent: PvSpace.md,
              color: colors.onSurface.withValues(alpha: .18),
            ),
          if (item is Text)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: item,
            )
          else
            item,
        ],
      ],
    );
  }
}

enum AndroidSettingsSection { preferences, updates, more }

class AndroidSettingsLink extends StatelessWidget {
  const AndroidSettingsLink({
    required this.section,
    required this.title,
    required this.value,
    required this.icon,
    required this.onTap,
    this.titleStyle,
    super.key,
  });

  final AndroidSettingsSection section;
  final String title;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inline = androidSettingsFitInline(context);
    final trailing = [
      const SizedBox(width: PvSpace.sm),
      Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ];
    final detail = Text(
      value,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.28,
      ),
    );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AndroidSettingsGroup._inset,
            vertical: 14,
          ),
          child: Row(
            children: [
              if (inline) ...[
                _SectionIcon(icon),
                const SizedBox(width: AndroidSettingsGroup._gap),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: (titleStyle ?? theme.textTheme.titleMedium)
                          ?.copyWith(letterSpacing: 0),
                    ),
                    const SizedBox(height: 2),
                    if (inline)
                      detail
                    else
                      Row(
                        children: [
                          Expanded(child: detail),
                          ...trailing,
                        ],
                      ),
                  ],
                ),
              ),
              if (inline) ...trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionIcon extends StatelessWidget {
  const _SectionIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Оттенки различают назначения. Само состояние всегда написано рядом.
    final tint = switch (icon) {
      Icons.power_settings_new => PvLightColors.signal,
      Icons.sync => Colors.teal.shade700,
      Icons.system_update_alt_rounded => Colors.blue.shade700,
      Icons.phone_android_outlined => Colors.blueGrey.shade600,
      Icons.tune => PvLightColors.warning,
      Icons.info_outline => Colors.indigo.shade500,
      _ => colors.primary,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(tint, Colors.white, .13)!,
            Color.lerp(tint, colors.primary, .08)!,
          ],
        ),
      ),
      child: SizedBox.square(
        dimension: AndroidSettingsGroup._icon,
        child: Icon(icon, size: 22, color: Colors.white),
      ),
    );
  }
}

class AndroidSettingsHeading extends StatelessWidget {
  const AndroidSettingsHeading({
    required this.title,
    required this.onBack,
    this.main = false,
    super.key,
  });

  final String title;
  final VoidCallback? onBack;
  final bool main;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final large = MediaQuery.textScalerOf(context).scale(16) > 24;
    final style = large
        ? text.titleMedium?.copyWith(fontSize: main ? 18 : 16)
        : main
        ? text.headlineLarge
        : text.titleLarge;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: PvSpace.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (onBack != null)
            PressFeedback(
              child: Frost(child: BackButton(onPressed: onBack)),
            ),
          Semantics(header: true, child: Text(title, style: style)),
        ],
      ),
    );
  }
}

/// Телефонная навигация хранит страницу в WorkspaceShell. Поле не меняет
/// ключ при поиске, чтобы не потерять фокус при вводе следующей буквы.
class AndroidSettingsIndex extends StatelessWidget {
  const AndroidSettingsIndex({
    required this.onBack,
    required this.search,
    required this.onChanged,
    required this.items,
    super.key,
  });

  final VoidCallback? onBack;
  final TextEditingController search;
  final ValueChanged<String> onChanged;
  final List<AndroidSettingsLink> items;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filtering = search.text.trim().isNotEmpty;
    final panels = <AndroidSettingsSection, List<Widget>>{};
    for (final item in items) {
      final group = filtering
          ? AndroidSettingsSection.preferences
          : item.section;
      (panels[group] ??= []).add(item);
    }
    final large = MediaQuery.textScalerOf(context).scale(16) > 24;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: AndroidSettingsHeading(
            title: l.settingsTab,
            onBack: onBack,
            main: true,
          ),
        ),
        Expanded(
          child: Reveal(
            back: true,
            child: ListView(
              key: const PageStorageKey('android-settings-index'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                36 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                KeyedSubtree(
                  key: const Key('settings-query'),
                  child: TextField(
                    key: const Key('settings-search'),
                    controller: search,
                    textInputAction: TextInputAction.search,
                    onChanged: onChanged,
                    style: theme.textTheme.bodyLarge,
                    decoration: InputDecoration(
                      hintText: large
                          ? MaterialLocalizations.of(context).searchFieldLabel
                          : l.settingsSearch,
                      hintStyle: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      constraints: const BoxConstraints(minHeight: 48),
                      suffixIcon: search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .clearButtonTooltip,
                              onPressed: () {
                                search.clear();
                                onChanged('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                if (panels.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(l.settingNone, textAlign: TextAlign.center),
                  ),
                for (final panel in panels.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: AndroidSettingsGroup(
                      key: ValueKey('settings-group-${panel.key.index}'),
                      withIcons: true,
                      children: panel.value,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
