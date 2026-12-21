part of 'connection_card.dart';

class _AuraConnection extends ConsumerWidget {
  const _AuraConnection({
    required this.card,
    required this.proxyOnly,
    required this.phase,
    required this.label,
    required this.mode,
    required this.toggle,
  });
  final ConnectionCard card;
  final bool proxyOnly;
  final VpnPhase phase;
  final String label;
  final String mode;
  final VoidCallback? toggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final style = ref.watch(studioProvider);
    final connected = phase == VpnPhase.connected;
    final running = connected || phase == VpnPhase.connecting;
    final phone = card.openServers != null;
    final available = MediaQuery.sizeOf(context).height;
    final short = available < 740 || !phone;
    final lowWindow = !phone && available < 740;
    final gap = lowWindow ? 8.0 : (short ? 14.0 : 31.0);
    final diameter = lowWindow ? 120.0 : (short ? 132.0 : 153.0);
    final normal = theme.textTheme.bodySmall?.copyWith(letterSpacing: .68);
    final current = card.node;
    final sub = card.subscription;
    final surface = panelColor(style, c.surface, .29);
    final accent = card.waitingForReply
        ? c.error
        : connected
        ? studioColor(
            style,
            'statusColor',
            studioColor(style, 'onColor', PvColors.signal),
          )
        : phase == VpnPhase.error
        ? c.error
        : c.onSurfaceVariant;
    final radius = BorderRadius.circular(studioRadius(style, 26));
    final power = PowerEffect(
      phase: phase,
      label: proxyOnly && current != null
          ? (running ? l.proxyStop : l.proxyStart)
          : running
          ? l.disconnectAction
          : current == null && phone
          ? l.chooseServer
          : l.connectAction,
      onPressed: toggle,
    );
    final button = Frost(
      radius: 26,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: phone ? 68 : 66),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const Key('server-picker'),
            onTap: card.openServers,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  if (current != null &&
                      ServerName.singleFlag(current.name) != null)
                    ClipOval(
                      child: SizedBox.square(
                        dimension: phone ? 32 : 30,
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: ServerFlag(
                            ServerName.singleFlag(current.name)!,
                          ),
                        ),
                      ),
                    )
                  else
                    Icon(Icons.public_rounded, color: c.secondary),
                  const SizedBox(width: 11),
                  Expanded(
                    child: DefaultTextStyle(
                      style: theme.textTheme.titleSmall!.copyWith(
                        letterSpacing: .75,
                        fontWeight: FontWeight.w500,
                      ),
                      child: current == null
                          ? Text(l.chooseServer)
                          : ServerName(
                              current.name,
                              maxLines: 2,
                              separateFlag: true,
                            ),
                    ),
                  ),
                  if (phone)
                    const Icon(
                      Icons.keyboard_double_arrow_right_rounded,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 510),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: short ? 6 : 28),
              if (style['timer'] != 'off')
                const FittedBox(fit: BoxFit.scaleDown, child: _SessionClock()),
              SizedBox(height: lowWindow ? 8 : 16),
              if (proxyOnly ||
                  style['status'] != 'off' ||
                  phase == VpnPhase.error ||
                  card.waitingForReply)
                Semantics(
                  liveRegion: true,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        connected && !card.waitingForReply
                            ? Icons.check_circle
                            : Icons.info,
                        size: 16,
                        color: connected
                            ? accent
                            : phase == VpnPhase.error
                            ? c.error
                            : const Color(0xfffedd55),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          label,
                          style: normal?.copyWith(color: accent),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: short ? gap : 28),
              SizedBox.square(
                dimension: diameter * buttonSize(style),
                child: PressFeedback(child: FittedBox(child: power)),
              ),
              SizedBox(height: short ? gap : 40),
              if (connected)
                _LiveRates(compact: phone || lowWindow)
              else if (style['hint'] != 'off' &&
                  phase != VpnPhase.disconnecting)
                Text(
                  current == null
                      ? l.chooseServer
                      : running
                      ? l.tapStop
                      : l.tapConnect,
                  textAlign: TextAlign.center,
                  style: normal?.copyWith(color: c.onSurface),
                ),
              const SizedBox(height: 8),
              if (proxyOnly && connected)
                const ProxyAccessButton()
              else
                card.recoveryAction(
                  context,
                  fallback:
                      !phone ||
                          connected ||
                          ref.read(vpnEngineProvider) is! SessionEngine
                      ? Text(mode, textAlign: TextAlign.center, style: normal)
                      : null,
                ),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (!phone || card.hasPendingAction || current == null)
                    card.actions,
                  const Spacer(),
                  if (current != null)
                    OutlinedButton(
                      key: const Key('ping-current'),
                      onPressed: card.pingCurrent,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 28),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        backgroundColor: surface,
                        side: BorderSide(
                          color: c.onSurfaceVariant.withValues(alpha: .34),
                        ),
                      ),
                      child: card.delay == null
                          ? Icon(
                              Icons.replay_rounded,
                              size: 17,
                              semanticLabel: l.quickPing,
                              color: c.onSurfaceVariant,
                            )
                          : Text(
                              l.delayValue(card.delay!),
                              style: normal?.copyWith(
                                color: theme.brightness == Brightness.dark
                                    ? PvColors.signal
                                    : PvLightColors.signal,
                              ),
                            ),
                    ),
                ],
              ),
              if (sub != null && style['subscription'] != 'off') ...[
                if (!phone) const SizedBox(height: 10),
                _AuraSummary(
                  key: ValueKey(sub.id),
                  sub: sub,
                  traffic: style['traffic'] != 'off',
                  previewLines: lowWindow
                      ? (connected ? 1 : 2)
                      : short
                      ? 4
                      : 6,
                ),
                SizedBox(height: short ? 12 : 26),
              ],
              Row(
                children: [
                  Expanded(child: PressFeedback(child: button)),
                  if (current != null) ...[
                    const SizedBox(width: 8),
                    SizedBox.square(
                      dimension: phone ? 68 : 66,
                      child: PressFeedback(
                        child: Frost(
                          radius: 28,
                          child: IconButton(
                            key: const Key('favorite-current'),
                            icon: Icon(
                              current.isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: current.isFavorite
                                  ? c.secondary
                                  : c.onSurfaceVariant,
                              size: 27,
                              semanticLabel: l.favoriteAction,
                            ),
                            isSelected: current.isFavorite,
                            onPressed: () =>
                                toggleFavorite(context, ref, current),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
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
    super.key,
  });
  final SubscriptionRow sub;
  final bool traffic;
  final int previewLines;
  @override
  State<_AuraSummary> createState() => _AuraSummaryState();
}

class _AuraSummaryState extends State<_AuraSummary> {
  bool collapsed = false;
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
              InkWell(
                onTap: () => setState(() => collapsed = !collapsed),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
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
                          collapsed ? Icons.expand_more : Icons.expand_less,
                          color: c.onSurfaceVariant,
                          size: 17,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (sub.lastError != null)
                Text(l.refreshWarning, style: small.copyWith(color: c.error)),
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
                    if (!longer) return Text(message);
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
