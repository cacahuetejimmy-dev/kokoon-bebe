import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../app/koko_snack.dart';
import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../coach/coach.dart';
import 'fiche_data.dart';
import 'fiche_page.dart';

Future<void> openFiche(
  BuildContext context,
  Child child, {
  String? appointmentId,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => FicheScreen(child: child, appointmentId: appointmentId),
  ),
);

/// Aperçu de la fiche, tel qu'il sera imprimé, puis partage en PDF.
class FicheScreen extends StatefulWidget {
  const FicheScreen({super.key, required this.child, this.appointmentId});
  final Child child;
  final String? appointmentId;

  @override
  State<FicheScreen> createState() => _FicheScreenState();
}

class _FicheScreenState extends State<FicheScreen> {
  final _page = GlobalKey();
  FicheData? _data;
  Uint8List? _pdf;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data != null) return;
    loadFiche(
      SessionScope.of(context),
      widget.child,
      appointmentId: widget.appointmentId,
    ).then((d) {
      if (!mounted) return;
      setState(() => _data = d);
      // Prêt avant le toucher : l'iPhone refuse un partage qui arrive trop
      // longtemps après le geste.
      WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
    });
  }

  Future<void> _prepare() async {
    try {
      // Laisse l'écran finir de s'ouvrir.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      final box =
          _page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 2.8);
      final bytes = await fichePdf(image);
      image.dispose();
      if (mounted) setState(() => _pdf = bytes);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _share() async {
    try {
      final name =
          'fiche-${widget.child.firstName.toLowerCase()}-${_data!.now.year}'
          '-${'${_data!.now.month}'.padLeft(2, '0')}'
          '-${'${_data!.now.day}'.padLeft(2, '0')}.pdf';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(_pdf!, mimeType: 'application/pdf', name: name),
          ],
          fileNameOverrides: [name],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          KokoSnackBar(
            content: const Text(
              'La fiche n’a pas pu être partagée. Réessayez.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _pdf != null;
    final land = Land.of(context);
    return KScaffold(
      appBar: AppBar(title: const Text('Fiche pour le médecin')),
      side: [
        CoachTarget(
          id: 'fiche-share',
          child: SideButton(
            'Partager',
            icon: Icons.ios_share,
            color: KColors.accent,
            onTap: ready ? _share : null,
          ),
        ),
      ],
      body: _data == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: InteractiveViewer(
                      maxScale: 5,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Center(
                          child: FittedBox(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                boxShadow: KColors.shadow,
                              ),
                              child: RepaintBoundary(
                                key: _page,
                                child: FichePage(_data!),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!land)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: CoachTarget(
                        id: 'fiche-share',
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: ready ? _share : null,
                          icon: const Icon(Icons.ios_share),
                          label: Text(
                            _failed
                                ? 'PDF impossible sur cet appareil'
                                : ready
                                ? 'Partager en PDF'
                                : 'Préparation du PDF…',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// La page affichée, posée telle quelle sur une feuille A4.
Future<Uint8List> fichePdf(ui.Image image) async {
  final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final doc = pw.Document(title: 'Fiche pour le médecin')
    ..addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(
          pw.RawImage(
            bytes: raw!.buffer.asUint8List(),
            width: image.width,
            height: image.height,
          ),
          fit: pw.BoxFit.contain,
        ),
      ),
    );
  return doc.save();
}
