import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pvpnass/l10n/gen/app_localizations.dart';
import 'package:pvpnass/ui/widgets/surface_dialog.dart';

class QrCamera extends StatefulWidget {
  const QrCamera({this.title, this.hint, this.offerPair, super.key});
  final String? title;
  final String? hint;
  final VoidCallback? offerPair;
  @override
  State<QrCamera> createState() => _ScanState();
}

class _ScanState extends State<QrCamera> {
  bool _done = false;
  @override
  Widget build(BuildContext context) => SurfaceAlert(
    title: Text(widget.title ?? AppLocalizations.of(context).qrAction),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.hint case final hint?) ...[
          Text(hint),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: 320,
          height: 320,
          child: MobileScanner(
            onDetect: (capture) {
              final text = capture.barcodes
                  .where((barcode) => barcode.format == BarcodeFormat.qrCode)
                  .firstOrNull
                  ?.rawValue;
              if (mounted &&
                  !_done &&
                  text != null &&
                  ModalRoute.of(context)?.isCurrent == true) {
                _done = true;
                Navigator.pop(context, text);
              }
            },
          ),
        ),
      ],
    ),
    actions: [
      if (widget.offerPair case final offerPair?)
        TextButton.icon(
          key: const Key('qr-receive'),
          onPressed: () {
            if (_done) return;
            _done = true;
            offerPair();
            Navigator.pop(context);
          },
          icon: const Icon(Icons.cast_rounded),
          label: Text(AppLocalizations.of(context).pairReceive),
        ),
      TextButton(
        onPressed: () {
          _done = true;
          Navigator.pop(context);
        },
        child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
      ),
    ],
  );
}
