part of 'connection_card.dart';

// На светлой тонированной подложке мелкая цветная надпись теряет контраст.
// Меняем только цвет текста на этих поверхностях, сохраняя палитру шаблона.
Color _homeInk(ThemeData theme, Color ink) =>
    theme.platform == TargetPlatform.android &&
        theme.brightness == Brightness.light
    ? Color.lerp(ink, theme.colorScheme.onSurface, .22)!
    : ink;

class _AuraConnection extends ConsumerWidget {
  const _AuraConnection({
    required this.card,
    required this.managed,
    required this.proxyOnly,
    required this.phase,
    required this.label,
    required this.powerLabel,
    required this.recovery,
    required this.toggle,
  });
  final ConnectionCard card;
  final bool managed;
  final bool proxyOnly;
  final VpnPhase phase;
  final String label;
  final String powerLabel;
  final Widget recovery;
  final VoidCallback? toggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final style = ref.watch(studioProvider);
    final engine = ref.watch(vpnEngineProvider);
    final connected = phase == VpnPhase.connected;
    final pending =
        phase == VpnPhase.connecting || phase == VpnPhase.disconnecting;
    final problem =
        phase == VpnPhase.error ||
        card.waitingForReply ||
        (pending && engine.current.error != null);
    final phone = card.openServers != null;
    final mobile = phone && theme.platform == TargetPlatform.android;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    final smallWidth = MediaQuery.sizeOf(context).width < 350;
    final current = card.node;
    final sub = card.subscription;
    final condensed =
        homeOption(
          ref,
          'ui.compactPower',
          current?.subscriptionId ?? sub?.id,
        ) ==
        'on';
    final inline =
        phone && ref.watch(optionProvider('ui.inlineServers')).value == 'on';
    final lowWindow = !phone && MediaQuery.sizeOf(context).height < 740;
    final short =
        MediaQuery.sizeOf(context).height < 740 ||
        !phone ||
        inline ||
        condensed;
    final gap = condensed || inline
        ? 4.0
        : lowWindow
        ? 8.0
        : short
        ? 12.0
        : 20.0;
    final diameter = card.homeList
        ? (condensed || smallWidth || largeText ? 72.0 : 94.0)
        : condensed
        ? 76.0
        : mobile && !short
        ? (largeText ? 176.0 : 200.0)
        : lowWindow
        ? 120.0
        : (short ? 132.0 : 153.0);
    final signal = theme.brightness == Brightness.dark
        ? PvColors.signal
        : PvLightColors.signal;
    final accent = problem
        ? c.error
        : connected
        ? studioStatusColor(style, c)
        : pending
        ? c.secondary
        : c.onSurfaceVariant;
    final power = SizedBox.square(
      dimension: diameter * buttonSize(style),
      child: PressFeedback(
        recessed:
            mobile &&
            style['power'] == 'aura' &&
            style['on'] == null &&
            style['off'] == null &&
            style['busy'] == null,
        child: FittedBox(
          child: SeasonPower(
            style: style,
            phase: phase,
            child: PowerEffect(
              phase: phase,
              label: powerLabel,
              onPressed: toggle,
            ),
          ),
        ),
      ),
    );
    final showStatus =
        proxyOnly ||
        style['status'] != 'off' ||
        pending ||
        problem ||
        (condensed && style['timer'] == 'off');
    final headline = mobile && !condensed && !card.homeList;
    final plainStatus = headline && !problem;
    // В узком окне с крупным шрифтом отдаём строку целиком пояснению.
    final fullWidthWarning = headline && problem && largeText && smallWidth;
    final status = Semantics(
      liveRegion: true,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: condensed || card.homeList
              ? 0
              : fullWidthWarning
              ? 6
              : 12,
          vertical: card.homeList
              ? 0
              : plainStatus
              ? 2
              : 6,
        ),
        decoration: BoxDecoration(
          color: condensed || plainStatus || card.homeList
              ? Colors.transparent
              : accent.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!condensed && !fullWidthWarning && !card.homeList) ...[
              Icon(
                problem
                    ? Icons.error_outline_rounded
                    : connected
                    ? Icons.check_circle_rounded
                    : pending
                    ? Icons.sync_rounded
                    : Icons.circle_outlined,
                size: problem || connected || pending ? 18 : 12,
                color: accent,
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: problem ? _homeInk(theme, c.error) : c.onSurface,
                  fontSize: headline ? 16 : null,
                  letterSpacing: headline ? 0 : null,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: condensed || card.homeList
                    ? TextAlign.start
                    : TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
    if (card.homeList) {
      // Свободное место нужно списку. Текущий выбор остаётся возле
      // кнопки даже при прокрутке другой подписки или при поиске.
      final details = card.openServers;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              power,
              const SizedBox(width: 14),
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('server-picker'),
                    onTap: details,
                    onLongPress: current == null
                        ? null
                        : () => card.inspect(context, ref, current),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showStatus)
                            Row(
                              children: [
                                Icon(
                                  problem
                                      ? Icons.error_outline_rounded
                                      : pending
                                      ? Icons.sync_rounded
                                      : Icons.circle,
                                  color: accent,
                                  size: problem || pending ? 16 : 8,
                                ),
                                const SizedBox(width: 7),
                                Expanded(child: status),
                              ],
                            ),
                          if (style['timer'] != 'off')
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _SessionClock(size: condensed ? 22 : 28),
                            ),
                          const SizedBox(height: 3),
                          Row(
                            key: const Key('inline-current'),
                            children: [
                              Flexible(
                                child: DefaultTextStyle(
                                  style: theme.textTheme.titleSmall!.copyWith(
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0,
                                  ),
                                  child: current == null
                                      ? Text(l.chooseServer)
                                      : ServerName(current.name, maxLines: 1),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 19,
                                color: c.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (managed) Text(l.alwaysOpen, textAlign: TextAlign.center),
          if (connected) ...[
            if (ref.watch(optionProvider('ui.showSpeed')).value != 'off')
              const _LiveRates(compact: true),
            const _LiveMemory(),
            const ActiveOutbounds(),
            ActiveCheckButton(current),
            if (engine is AndroidVpnEngine && engine.hasLocalProxy)
              const ProxyAccessButton(),
          ],
          recovery,
          if (card.quickBar != null) card.quickBar!,
        ],
      );
    }
    final hero = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (condensed)
          Frost(
            radius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                power,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showStatus) status,
                      if (style['timer'] != 'off')
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _SessionClock(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else if (headline) ...[
          if (showStatus) status,
          if (style['timer'] != 'off') ...[
            if (showStatus) const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: _SessionClock(
                size: short
                    ? 34
                    : largeText
                    ? 42
                    : 48,
              ),
            ),
          ],
          SizedBox(height: gap),
          power,
        ] else ...[
          if (style['timer'] != 'off') ...[
            const FittedBox(fit: BoxFit.scaleDown, child: _SessionClock()),
            SizedBox(height: short ? 4 : 8),
          ],
          if (showStatus) status,
          SizedBox(height: gap),
          power,
        ],
        SizedBox(height: headline && !short ? 12 : gap),
        // На обычном экране Android скорость и проверка занимают две строки.
        // Резервируем их сразу, чтобы смена состояния не сдвигала кнопку
        // под пальцем. При крупном шрифте и ошибках разрешаем рост.
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: engine is AndroidVpnEngine && phone && !short ? 80 : 0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (managed) Text(l.alwaysOpen, textAlign: TextAlign.center),
              if (connected) const _LiveMemory(),
              if (connected &&
                  ref.watch(optionProvider('ui.showSpeed')).value != 'off')
                _LiveRates(compact: phone || lowWindow)
              else if (!managed &&
                  style['hint'] != 'off' &&
                  !pending &&
                  !problem &&
                  current != null)
                Text(
                  connected ? l.tapStop : l.tapConnect,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.onSurface,
                    fontSize: headline ? 15 : null,
                    letterSpacing: headline ? 0 : null,
                  ),
                ),
              if (connected) const ActiveOutbounds(),
              if (connected) ActiveCheckButton(current),
              if (connected &&
                  engine is AndroidVpnEngine &&
                  engine.hasLocalProxy)
                const ProxyAccessButton()
              else if (connected && proxyOnly && engine is WindowsVpnEngine)
                const WindowsProxyAccess()
              else
                recovery,
            ],
          ),
        ),
        if (engine is! SessionEngine)
          Text(
            l.demoHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
    final flag = current == null ? null : ServerName.singleFlag(current.name);
    final narrow = smallWidth || largeText;
    final stackedActions = mobile && smallWidth && largeText;
    final separateFlag = !narrow || mobile && !smallWidth || stackedActions;
    Widget pingValue(Widget child) {
      if (!mobile || narrow) return child;
      return DecoratedBox(
        decoration: ShapeDecoration(
          color: c.onSurface.withValues(alpha: .065),
          shape: const StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: child,
        ),
      );
    }

    Widget picker(VoidCallback? open, VoidCallback? ping) => Frost(
      radius: 24,
      tint: mobile ? c.secondary.withValues(alpha: .12) : null,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: const Key('server-picker'),
              onTap:
                  open ??
                  (current == null
                      ? null
                      : () => card.inspect(context, ref, current)),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: mobile && !short ? 72 : 68,
                ),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    narrow ? 12 : 16,
                    8,
                    4,
                    8,
                  ),
                  child: Row(
                    children: [
                      if (separateFlag || current == null) ...[
                        if (flag == null)
                          Icon(Icons.public_rounded, color: c.secondary)
                        else
                          ClipOval(
                            child: SizedBox.square(
                              dimension: stackedActions
                                  ? 24
                                  : mobile
                                  ? 36
                                  : 32,
                              child: FittedBox(
                                fit: BoxFit.cover,
                                child: ServerFlag(flag),
                              ),
                            ),
                          ),
                        SizedBox(width: stackedActions ? 6 : 12),
                      ],
                      Flexible(
                        fit: mobile ? FlexFit.loose : FlexFit.tight,
                        child: DefaultTextStyle(
                          style: theme.textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: mobile && !narrow ? 17 : null,
                            letterSpacing: mobile ? -.2 : null,
                          ),
                          child: current == null
                              ? Text(l.chooseServer)
                              : ServerName(
                                  current.name,
                                  maxLines: largeText ? 3 : 2,
                                  separateFlag: separateFlag,
                                ),
                        ),
                      ),
                      if (mobile) const SizedBox(width: 4),
                      if (phone || current != null)
                        Icon(
                          mobile
                              ? Icons.keyboard_arrow_down_rounded
                              : phone
                              ? Icons.chevron_right_rounded
                              : Icons.more_horiz_rounded,
                          size: 20,
                          color: c.onSurfaceVariant,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (current != null)
            Flex(
              direction: stackedActions ? Axis.vertical : Axis.horizontal,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: stackedActions
                      ? 84
                      : mobile && !smallWidth
                      ? 76
                      : narrow
                      ? 48
                      : 72,
                  child: TextButton(
                    key: const Key('ping-current'),
                    onPressed: ping,
                    style: TextButton.styleFrom(
                      minimumSize: const Size.square(48),
                      padding: EdgeInsets.symmetric(
                        horizontal: stackedActions ? 10 : 4,
                      ),
                      foregroundColor: c.onSurfaceVariant,
                    ),
                    child: pingValue(
                      !card.testingCurrent &&
                              card.delay == null &&
                              current.lastDelayAt == null
                          ? Icon(
                              Icons.replay_rounded,
                              size: 19,
                              semanticLabel: l.quickPing,
                            )
                          : LatencyIndicator(
                              card.delay,
                              lastDelayAt: current.lastDelayAt,
                              estimated: isEstimatedSample(ref, current),
                              subscriptionId: current.subscriptionId,
                              testing: card.testingCurrent,
                              longPress: true,
                              label: l.pingNode(current.name),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: _homeInk(theme, signal),
                                fontSize: mobile ? 14 : null,
                                fontWeight: mobile ? FontWeight.w600 : null,
                              ),
                            ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: stackedActions ? 0 : 4,
                  ),
                  child: IconButton(
                    key: const Key('favorite-current'),
                    icon: Icon(
                      current.isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: current.isFavorite
                          ? c.secondary
                          : c.onSurfaceVariant,
                      size: 24,
                      semanticLabel: l.favoriteAction,
                    ),
                    isSelected: current.isFavorite,
                    onPressed: () => toggleFavorite(context, ref, current),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
    final keep =
        sub != null &&
        style['subscription'] != 'off' &&
        homeOption(ref, 'ui.keepExpanded', sub.id) == 'on';
    final summary = sub == null || style['subscription'] == 'off'
        ? null
        : _AuraSummary(
            key: ValueKey(sub.id),
            sub: sub,
            keep: keep,
            traffic: style['traffic'] != 'off',
            previewLines: inline || lowWindow
                ? 1
                : short
                ? 2
                : 3,
          );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 510),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: gap),
            child: hero,
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (card.quickBar != null) ...[
                card.quickBar!,
                if (mobile) const SizedBox(height: 8),
              ],
              if (!phone || card.hasPendingAction || current == null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: card.actions,
                ),
              if (mobile)
                _AndroidPanels(
                  card: card,
                  picker: picker,
                  summary: summary,
                  inputs: (
                    theme,
                    l,
                    short,
                    smallWidth,
                    largeText,
                    current,
                    card.delay,
                    card.testingCurrent,
                    card.pingCurrent != null,
                    current != null && isEstimatedSample(ref, current),
                    LatencySample(
                      card.delay,
                      current?.lastDelayAt,
                      testing: card.testingCurrent,
                    ).status(DateTime.now()),
                    summary?.sub,
                    summary?.keep,
                    summary?.traffic,
                    summary?.previewLines,
                    summary?.sub.expiresAt?.isBefore(DateTime.now()),
                  ),
                )
              else ...[
                picker(card.openServers, card.pingCurrent),
                if (summary != null) ...[const SizedBox(height: 12), summary],
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Переключение сеанса обновляет верхнюю часть экрана, но само по себе
/// не меняет ни сервер, ни сводку. Обработчики всегда берём из новой карточки.
class _AndroidPanels extends StatefulWidget {
  const _AndroidPanels({
    required this.card,
    required this.picker,
    required this.summary,
    required this.inputs,
  });
  final ConnectionCard card;
  final Widget Function(VoidCallback?, VoidCallback?) picker;
  final Widget? summary;
  final Record inputs;
  @override
  State<_AndroidPanels> createState() => _AndroidPanelsState();
}

class _AndroidPanelsState extends State<_AndroidPanels> {
  Widget? _content;
  @override
  void didUpdateWidget(_AndroidPanels old) {
    super.didUpdateWidget(old);
    if (widget.inputs != old.inputs) _content = null;
  }

  void _open() => widget.card.openServers?.call();
  void _ping() => widget.card.pingCurrent?.call();

  @override
  Widget build(BuildContext context) => _content ??= Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      widget.picker(_open, widget.card.pingCurrent == null ? null : _ping),
      if (widget.summary case final summary?) ...[
        const SizedBox(height: 12),
        summary,
      ],
    ],
  );
}

class _AuraSummary extends StatefulWidget {
  const _AuraSummary({
    required this.sub,
    required this.traffic,
    required this.previewLines,
    required this.keep,
    super.key,
  });
  final SubscriptionRow sub;
  final bool traffic;
  final int previewLines;
  final bool keep;
  @override
  State<_AuraSummary> createState() => _AuraSummaryState();
}

class _AuraSummaryState extends State<_AuraSummary> {
  bool _folded = false;
  bool full = false;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final sub = widget.sub;
    final message = sub.announce?.trim() ?? '';
    final usage = TrafficUsage.of(context, sub);
    final expiry = sub.expiresAt?.toLocal();
    final expired = expiry?.isBefore(DateTime.now()) ?? false;
    // У некоторых провайдеров нет срока, объявлений и даты сброса.
    // Для них заголовок сразу открывает параметры именно этой подписки.
    final canFold =
        !widget.keep &&
        (message.isNotEmpty ||
            expiry != null ||
            sub.neverExpires ||
            (widget.traffic && sub.refillAt != null));
    final collapsed = canFold && _folded;
    final mobile = theme.platform == TargetPlatform.android;
    final warningInk = _homeInk(theme, c.error);
    final small = theme.textTheme.bodySmall?.copyWith(
      letterSpacing: mobile ? 0 : .73,
      fontSize: mobile ? 13 : 12.5,
      height: mobile ? 1.3 : 1.22,
    );
    Widget detail(
      IconData icon,
      String name,
      String value, {
      bool warning = false,
      VoidCallback? onTap,
    }) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: 9),
            Flexible(
              fit: mobile ? FlexFit.tight : FlexFit.loose,
              child: Wrap(
                alignment: mobile
                    ? WrapAlignment.spaceBetween
                    : WrapAlignment.start,
                spacing: 8,
                children: [
                  Text(
                    name,
                    style: mobile
                        ? small?.copyWith(color: c.onSurfaceVariant)
                        : small,
                  ),
                  Text(
                    value,
                    style: small?.copyWith(
                      color: warning ? warningInk : c.onSurface,
                      fontWeight: mobile ? FontWeight.w500 : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Frost(
      radius: mobile ? 24 : 27,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: MotionSize(
        duration: const Duration(milliseconds: 290),
        child: DefaultTextStyle(
          style: small!.copyWith(color: c.onSurface),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                expanded: canFold ? !collapsed : null,
                label: canFold ? null : l.subDetails,
                child: InkWell(
                  onTap: canFold
                      ? () => setState(() => _folded = !collapsed)
                      : () => showSubscriptionAction(
                          context,
                          [sub],
                          removing: false,
                          selected: sub.id,
                        ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: canFold ? 8 : 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.sourceName(sub.name),
                            maxLines:
                                mobile &&
                                    MediaQuery.textScalerOf(context).scale(14) >
                                        18
                                ? 2
                                : 1,
                            overflow: TextOverflow.ellipsis,
                            style: mobile
                                ? small.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: c.onSurface,
                                  )
                                : null,
                          ),
                        ),
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: c.onSurface.withValues(alpha: .09),
                          child: Icon(
                            !canFold
                                ? Icons.chevron_right_rounded
                                : collapsed
                                ? Icons.expand_more
                                : Icons.expand_less,
                            color: c.onSurfaceVariant,
                            size: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (sub.lastError != null)
                Text(
                  l.refreshWarning,
                  style: small.copyWith(color: warningInk),
                ),
              if (!collapsed) ProviderBannerTile(sub),
              if (!collapsed && message.isNotEmpty) ...[
                LayoutBuilder(
                  builder: (ctx, box) {
                    final measure = TextPainter(
                      text: TextSpan(
                        text: message,
                        style: DefaultTextStyle.of(ctx).style,
                      ),
                      textScaler: MediaQuery.textScalerOf(ctx),
                      textDirection: Directionality.of(ctx),
                      maxLines: widget.previewLines,
                    )..layout(maxWidth: box.maxWidth);
                    final longer = measure.didExceedMaxLines;
                    measure.dispose();
                    if (!longer || widget.keep) return Text(message);
                    return Semantics(
                      button: true,
                      expanded: full,
                      label: full ? l.foldAnnouncement : l.showAnnouncement,
                      child: InkWell(
                        onTap: () => setState(() => full = !full),
                        child: Text(
                          message,
                          maxLines: full ? null : widget.previewLines,
                          overflow: full ? null : TextOverflow.ellipsis,
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 18),
              ],
              if (!collapsed && (sub.neverExpires || expiry != null))
                detail(
                  Icons.calendar_today_outlined,
                  expired ? l.expiryEnded : l.expiryCaption,
                  sub.neverExpires
                      ? l.neverExpires
                      : DateFormat.yMMMMd(l.localeName).format(expiry!),
                  warning: expired,
                ),
              if (widget.traffic && usage.label != null)
                detail(
                  Icons.bar_chart_rounded,
                  l.trafficCaption,
                  usage.label!,
                  warning: usage.full,
                  onTap: () => usage.show(context),
                ),
              if (usage.full)
                Text(
                  l.trafficExhausted,
                  style: small.copyWith(color: warningInk),
                ),
              if (!collapsed && widget.traffic && sub.refillAt != null)
                Text(
                  l.trafficReset(
                    MaterialLocalizations.of(context)
                        .formatCompactDate(sub.refillAt!.toLocal()),
                  ),
                  style: small,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
