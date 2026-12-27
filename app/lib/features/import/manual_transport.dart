import 'dart:async';

import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';
import 'package:pvpnass/data/import/manual_transport.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/private_display.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

Future<ManualTransportChange?> showManualTransport(
  BuildContext context,
  String raw,
) => showPrivateDialog<ManualTransportChange>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _TransportEditor(raw),
);

String _heading(AppLocalizations l, ManualTransportTarget target) => target.udp
    ? l.manualTransportUdp(target.outbound)
    : l.manualTransportTcp(target.outbound);

String _label(AppLocalizations l, ManualTransportField field, bool udp) =>
    switch (field) {
      ManualTransportField.length => l.fragmentBytes,
      ManualTransportField.delay => udp ? l.manualNoiseDelay : l.fragmentDelay,
      ManualTransportField.maxSplit => l.manualSplitLimit,
      ManualTransportField.reset => l.manualNoiseReset,
    };

/// Показываем только проверенные числа и направление изменения.
class TransportReview extends StatelessWidget {
  const TransportReview(this.change, {super.key});
  final ManualTransportChange change;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final target = change.target;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        Text(
          _heading(l, target),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        for (final entry in change.edits.entries) ...[
          const SizedBox(height: 8),
          Text(_label(l, entry.key, target.udp)),
          Text(
            [
              if (target.values[entry.key]!.isEmpty)
                l.manualTransportUnset
              else
                target.values[entry.key],
              entry.value,
            ].join(' → '),
            textDirection: TextDirection.ltr,
          ),
        ],
      ],
    );
  }
}

class _TransportEditor extends StatefulWidget {
  const _TransportEditor(this.raw);
  final String raw;
  @override
  State<_TransportEditor> createState() => _TransportEditorState();
}

ManualTransportChange _checked(
  (ManualTransport, int, Map<ManualTransportField, String>) request,
) {
  final (draft, index, values) = request;
  return draft.change(draft.targets[index], values);
}

class _TransportEditorState extends State<_TransportEditor> {
  final _inputs = <ManualTransportField, TextEditingController>{};
  final GlobalKey _message = GlobalKey();
  int? _selected;
  ManualTransport? _draft;
  String? _error;
  bool _busy = true;

  // Перепроверка больших документов проходит отдельно от отрисовки.
  bool get _large => widget.raw.length > 64 * 1024;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      _draft = _large
          ? await compute(ManualTransport.read, widget.raw)
          : ManualTransport.read(widget.raw);
    } on Object {
      _draft = null;
    }
    if (mounted) setState(() => _busy = false);
  }

  void _clear() {
    for (final input in _inputs.values) {
      input.dispose();
    }
    _inputs.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  void _choose(int index) {
    if (_selected != null || _busy) return;
    final target = _draft!.targets[index];
    setState(() {
      _selected = index;
      for (final entry in target.values.entries) {
        _inputs[entry.key] = TextEditingController(text: entry.value);
      }
    });
  }

  Future<void> _check() async {
    if (_busy || _selected == null) return;
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final values = {
      for (final entry in _inputs.entries) entry.key: entry.value.text,
    };
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final request = (_draft!, _selected!, values);
      final result = _large
          ? await compute(_checked, request)
          : _checked(request);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, result);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error == ManualTransportProblem.unchanged
            ? l.manualTransportUnchanged
            : l.manualTransportInvalid;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final anchor = _message.currentContext;
        if (mounted && anchor != null) Scrollable.ensureVisible(anchor);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final draft = _draft;
    final target = _selected == null ? null : draft!.targets[_selected!];
    return SurfaceAlert(
      key: ValueKey(_selected),
      title: Text(target == null ? l.manualTransport : _heading(l, target)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (_busy)
            const LinearProgressIndicator()
          else if (draft == null)
            Text(l.wizardBadSource)
          else if (target == null) ...[
            if (draft.targets.isNotEmpty) Text(l.manualTransportIntro),
            for (final (index, option) in draft.targets.indexed)
              OutlinedButton(
                key: Key('transport-target-$index'),
                onPressed: () => _choose(index),
                child: Text(_heading(l, option)),
              ),
            if (draft.skipped || draft.targets.isEmpty)
              Text(l.manualTransportOther),
          ] else ...[
            Text(target.udp ? l.manualNoiseHint : l.fragmentFormat),
            if (target.udp || target.values.containsValue(''))
              Text(l.manualTransportRange),
            for (final entry in _inputs.entries) ...[
              Text(
                _label(l, entry.key, target.udp),
                style: theme.textTheme.titleSmall,
              ),
              Semantics(
                label: _label(l, entry.key, target.udp),
                child: TextField(
                  key: Key('transport-${entry.key.name}'),
                  controller: entry.value,
                  textDirection: TextDirection.ltr,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: target.values[entry.key]!.isEmpty
                        ? l.manualTransportUnset
                        : null,
                  ),
                ),
              ),
            ],
            if (_error case final error?)
              Text(
                error,
                key: _message,
                style: TextStyle(color: theme.colorScheme.error),
              ),
          ],
        ],
      ),
      actions: [
        TextButton(
          key: const Key('transport-cancel'),
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        if (!_busy && target != null)
          FilledButton(
            key: const Key('transport-check'),
            onPressed: _check,
            child: Text(l.wizardCheck),
          ),
      ],
    );
  }
}
