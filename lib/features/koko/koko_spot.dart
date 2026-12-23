import 'package:material_ui/material_ui.dart';

/// Zone de l'écran dont Koko sait parler : quand on le pose dessus,
/// il donne un conseil sur ce qu'il y a dessous (journal, vaccins…).
class KokoSpot extends StatefulWidget {
  const KokoSpot({super.key, required this.topic, required this.child});

  /// Sujet : journal, prochain-rdv, garde, traitements, questions, vaccins,
  /// croissance, preuves, consultations, sos, avant-rdv.
  final String topic;
  final Widget child;

  static final _mounted = <_KokoSpotState>{};

  /// Sujet de la plus petite zone visible sous ce point de l'écran.
  static String? topicAt(Offset global) {
    String? best;
    var bestArea = double.infinity;
    for (final s in _mounted) {
      if (!s.mounted) continue;
      final box = s.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      // Ignore les onglets cachés (IndexedStack, TabBarView).
      if (!TickerMode.valuesOf(s.context).enabled) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (!rect.contains(global)) continue;
      final area = rect.width * rect.height;
      if (area < bestArea) {
        bestArea = area;
        best = s.widget.topic;
      }
    }
    return best;
  }

  @override
  State<KokoSpot> createState() => _KokoSpotState();
}

class _KokoSpotState extends State<KokoSpot> {
  @override
  void initState() {
    super.initState();
    KokoSpot._mounted.add(this);
  }

  @override
  void dispose() {
    KokoSpot._mounted.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
