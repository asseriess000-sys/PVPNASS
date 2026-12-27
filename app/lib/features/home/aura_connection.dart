part of 'connection_card.dart';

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
    final diameter = condensed
        ? 76.0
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
    final status = Semantics(
      liveRegion: true,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: condensed ? 0 : 12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: condensed ? Colors.transparent : accent.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!condensed) ...[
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
                  color: problem ? c.error : c.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: condensed ? TextAlign.start : TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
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
        else ...[
          if (style['timer'] != 'off') ...[
            const FittedBox(fit: BoxFit.scaleDown, child: _SessionClock()),
            SizedBox(height: short ? 4 : 8),
          ],
          if (showStatus) status,
          SizedBox(height: gap),
          power,
        ],
        SizedBox(height: gap),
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
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    final narrow = MediaQuery.sizeOf(context).width < 350 || largeText;
    final picker = Frost(
      radius: 24,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: const Key('server-picker'),
              onTap:
                  card.openServers ??
                  (current == null
                      ? null
                      : () => card.inspect(context, ref, current)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 68),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    narrow ? 12 : 16,
                    8,
                    4,
                    8,
                  ),
                  child: Row(
                    children: [
                      if (!narrow || current == null) ...[
                        if (flag == null)
                          Icon(Icons.public_rounded, color: c.secondary)
                        else
                          ClipOval(
                            child: SizedBox.square(
                              dimension: 32,
                              child: FittedBox(
                                fit: BoxFit.cover,
                                child: ServerFlag(flag),
                              ),
                            ),
                          ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: DefaultTextStyle(
                          style: theme.textTheme.titleMedium!.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          child: current == null
                              ? Text(l.chooseServer)
                              : ServerName(
                                  current.name,
                                  maxLines: largeText ? 3 : 2,
                                  separateFlag: !narrow,
                                ),
                        ),
                      ),
                      if (phone || current != null)
                        Icon(
                          phone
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
          if (current != null) ...[
            SizedBox(
              width: narrow ? 48 : 72,
              child: TextButton(
                key: const Key('ping-current'),
                onPressed: card.pingCurrent,
                style: TextButton.styleFrom(
                  minimumSize: const Size.square(48),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  foregroundColor: c.onSurfaceVariant,
                ),
                child:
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
                        subscriptionId: current.subscriptionId,
                        testing: card.testingCurrent,
                        longPress: true,
                        label: l.pingNode(current.name),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: signal,
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: IconButton(
                key: const Key('favorite-current'),
                icon: Icon(
                  current.isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: current.isFavorite ? c.secondary : c.onSurfaceVariant,
                  size: 24,
                  semanticLabel: l.favoriteAction,
                ),
                isSelected: current.isFavorite,
                onPressed: () => toggleFavorite(context, ref, current),
              ),
            ),
          ],
        ],
      ),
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
              if (card.quickBar != null) card.quickBar!,
              if (!phone || card.hasPendingAction || current == null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: card.actions,
                ),
              picker,
              if (sub != null && style['subscription'] != 'off') ...[
                const SizedBox(height: 12),
                _AuraSummary(
                  key: ValueKey(sub.id),
                  sub: sub,
                  keep: homeOption(ref, 'ui.keepExpanded', sub.id) == 'on',
                  traffic: style['traffic'] != 'off',
                  previewLines: inline || lowWindow
                      ? 1
                      : short
                      ? 2
                      : 3,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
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
    final small = theme.textTheme.bodySmall?.copyWith(
      letterSpacing: .73,
      fontSize: 12.5,
      height: 1.22,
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
              child: Wrap(
                spacing: 8,
                children: [
                  Text(name, style: small),
                  Text(
                    value,
                    style: small?.copyWith(
                      color: warning ? c.error : c.onSurface,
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
      radius: 27,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                Text(l.refreshWarning, style: small.copyWith(color: c.error)),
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
                Text(l.trafficExhausted, style: small.copyWith(color: c.error)),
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
