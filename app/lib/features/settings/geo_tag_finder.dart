part of 'geo_data_screen.dart';

/// Выбор возвращает только известный тег. Сохранение самого правила
/// по-прежнему требует отдельного действия в редакторе селектора.
Future<String?> pickRoutingTag(BuildContext context) => Navigator.push<String>(
  context,
  MaterialPageRoute(builder: (_) => const _TagFinder(pick: true)),
);

class _TagFinder extends StatefulWidget {
  const _TagFinder({required this.pick});
  final bool pick;

  @override
  State<_TagFinder> createState() => _TagFinderState();
}

class _TagFinderState extends State<_TagFinder> {
  final query = TextEditingController();
  final scroll = ScrollController();
  GeoDatabase? database;
  List<String> tags = GeoData.find('');

  @override
  void dispose() {
    query.dispose();
    scroll.dispose();
    super.dispose();
  }

  void update() {
    setState(() => tags = GeoData.find(query.text, database: database));
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> tap(String tag) async {
    if (widget.pick) {
      Navigator.pop(context, tag);
      return;
    }
    final l = AppLocalizations.of(context);
    final copy = await showDialog<bool>(
      context: context,
      builder: (context) => SurfaceAlert(
        title: SelectableText(tag),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.geoDataRows(bundledRouteCounts[tag]!)),
            const SizedBox(height: 8),
            Text(l.geoDataTagHint),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.copyAction),
          ),
        ],
      ),
    );
    if (!mounted || copy != true) return;
    try {
      await Clipboard.setData(ClipboardData(text: tag));
      if (mounted) notice(context, l.copiedNotice, kind: NoticeKind.success);
    } on Object {
      if (mounted) notice(context, l.storageFailed, kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return _GeoPage(
      title: widget.pick ? l.geoDataChoose : l.geoDataFind,
      child: CustomScrollView(
        controller: scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Frost(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const Key('geo-query'),
                      controller: query,
                      maxLength: 160,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: l.geoDataFind,
                        counterText: '',
                        suffixIcon: query.text.isEmpty
                            ? const Icon(Icons.search_rounded)
                            : IconButton(
                                tooltip: MaterialLocalizations.of(context)
                                    .deleteButtonTooltip,
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  query.clear();
                                  update();
                                },
                              ),
                      ),
                      onChanged: (_) => update(),
                    ),
                    const SizedBox(height: 8),
                    Text(l.geoDataFindHint, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final option in <GeoDatabase?, String>{
                          null: l.geoDataAll,
                          GeoDatabase.ip: l.geoDataNetworks,
                          GeoDatabase.site: l.geoDataDomains,
                        }.entries)
                          ChoiceChip(
                            key: ValueKey(
                              'geo-filter-${option.key?.name ?? 'all'}',
                            ),
                            selected: database == option.key,
                            label: Text(option.value, softWrap: true),
                            onSelected: (_) {
                              database = option.key;
                              update();
                            },
                          ),
                      ],
                    ),
                    Text(
                      tags.isEmpty
                          ? l.geoDataUnknown
                          : l.geoDataCount(tags.length),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
            sliver: SliverList.builder(
              itemCount: tags.length,
              itemBuilder: (context, index) {
                final tag = tags[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Frost(
                    radius: 18,
                    row: true,
                    child: ListTile(
                      key: ValueKey('geo-tag-$tag'),
                      title: Text(tag),
                      subtitle: Text(l.geoDataRows(bundledRouteCounts[tag]!)),
                      trailing: Icon(
                        widget.pick
                            ? Icons.add_rounded
                            : Icons.info_outline_rounded,
                      ),
                      onTap: () => tap(tag),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
