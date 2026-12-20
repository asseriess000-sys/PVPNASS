enum ChangeKind { added, improved, fixed }

typedef ReleaseNote = ({String title, String detail});
typedef ReleaseNotes = Map<ChangeKind, List<ReleaseNote>>;

/// Только известные разделы и обычный текст. Инструкции по установке,
/// ссылки на пакеты и остальная разметка GitHub остаются на странице релиза.
ReleaseNotes releaseNotes(String body, String language) {
  // Эти заголовки разбираем из Markdown на GitHub, подписи берём из ARB.
  const sections = {
    'новое': ('ru', ChangeKind.added), // i18n-ignore
    'улучшения': ('ru', ChangeKind.improved), // i18n-ignore
    'исправления': ('ru', ChangeKind.fixed), // i18n-ignore
    'что исправлено': ('ru', ChangeKind.fixed), // i18n-ignore
    'что изменилось': ('ru', ChangeKind.improved), // i18n-ignore
    'new': ('en', ChangeKind.added),
    'improvements': ('en', ChangeKind.improved),
    'fixes': ('en', ChangeKind.fixed),
    'changes': ('en', ChangeKind.improved),
  };
  final groups = <String, ReleaseNotes>{};
  (String, ChangeKind)? section;
  final bold = RegExp(r'^\*\*([^*]{1,120})\*\*\s*');
  final control = RegExp(r'[\x00-\x1f\u202a-\u202e\u2066-\u2069]');
  if (body.length > 65536) return {};
  for (final raw in body.split('\n')) {
    final line = raw.trim();
    if (line.startsWith('#')) {
      section =
          sections[line.replaceFirst(RegExp(r'^#+\s*'), '').toLowerCase()];
    } else if (section != null &&
        (line.startsWith('- ') || line.startsWith('* '))) {
      final text = line.substring(2).replaceAll(control, '').trim();
      if (text.isEmpty ||
          text.length > 700 ||
          text.contains('](') ||
          text.contains('<')) {
        continue;
      }
      final items = (groups[section.$1] ??= {})[section.$2] ??= [];
      if (items.length >= 12) continue;
      final match = bold.firstMatch(text);
      items.add((
        title: match?[1] ?? '',
        detail: text.substring(match?.end ?? 0),
      ));
    }
  }
  return groups[language] ?? groups['en'] ?? groups['ru'] ?? {};
}
