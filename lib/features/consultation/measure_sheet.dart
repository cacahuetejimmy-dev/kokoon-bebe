import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Une mesure saisie à la roue (pas de clavier), comme dans la maquette.
class MeasureSpec {
  const MeasureSpec({
    required this.field,
    required this.label,
    required this.unit,
    required this.min,
    required this.max,
    required this.step,
    required this.decimals,
    required this.fallback,
  });
  final String field;
  final String label;
  final String unit;
  final double min;
  final double max;
  final double step;
  final int decimals;
  final double fallback;

  int get count => ((max - min) / step).round() + 1;
  double valueAt(int i) => min + i * step;
  int indexOf(double v) => ((v - min) / step).round().clamp(0, count - 1);

  String format(double v) =>
      '${v.toStringAsFixed(decimals).replaceAll('.', ',')} $unit';

  String formatDiff(double d) {
    final sign = d > 0 ? '+' : (d < 0 ? '−' : '');
    return '$sign${d.abs().toStringAsFixed(decimals).replaceAll('.', ',')} $unit';
  }
}

const measureSpecs = [
  MeasureSpec(
    field: 'weightKg',
    label: 'Poids',
    unit: 'kg',
    min: 1.5,
    max: 25,
    step: 0.01,
    decimals: 2,
    fallback: 5,
  ),
  MeasureSpec(
    field: 'heightCm',
    label: 'Taille',
    unit: 'cm',
    min: 40,
    max: 120,
    step: 0.5,
    decimals: 1,
    fallback: 60,
  ),
  MeasureSpec(
    field: 'headCm',
    label: 'Périmètre crânien',
    unit: 'cm',
    min: 30,
    max: 56,
    step: 0.5,
    decimals: 1,
    fallback: 40,
  ),
];

/// Renvoie la valeur choisie, ou null si on ferme sans enregistrer.
Future<double?> showMeasureSheet(
  BuildContext context, {
  required MeasureSpec spec,
  required double start,
  double? previous,
}) => showModalBottomSheet<double>(
  context: context,
  showDragHandle: true,
  backgroundColor: KColors.cream,
  builder: (_) => _MeasureSheet(spec: spec, start: start, previous: previous),
);

class _MeasureSheet extends StatefulWidget {
  const _MeasureSheet({required this.spec, required this.start, this.previous});
  final MeasureSpec spec;
  final double start;
  final double? previous;

  @override
  State<_MeasureSheet> createState() => _MeasureSheetState();
}

class _MeasureSheetState extends State<_MeasureSheet> {
  late int _index = widget.spec.indexOf(widget.start);
  late final _wheel = FixedExtentScrollController(initialItem: _index);

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  void _nudge(int by) {
    final i = (_index + by).clamp(0, widget.spec.count - 1);
    _wheel.animateToItem(
      i,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final v = spec.valueAt(_index);
    final prev = widget.previous;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            spec.label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          if (prev != null)
            Text(
              'Dernière mesure : ${spec.format(prev)} · écart ${spec.formatDiff(v - prev)}',
              style: const TextStyle(color: KColors.muted),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              _StepButton(icon: Icons.remove, onTap: () => _nudge(-1)),
              Expanded(
                child: SizedBox(
                  height: 170,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: KColors.soft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      ListWheelScrollView.useDelegate(
                        controller: _wheel,
                        itemExtent: 46,
                        diameterRatio: 1.6,
                        physics: const FixedExtentScrollPhysics(),
                        onSelectedItemChanged: (i) =>
                            setState(() => _index = i),
                        childDelegate: ListWheelChildBuilderDelegate(
                          childCount: spec.count,
                          builder: (context, i) => Center(
                            child: Text(
                              spec.format(spec.valueAt(i)),
                              style: TextStyle(
                                fontSize: i == _index ? 24 : 18,
                                fontWeight: i == _index
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: i == _index
                                    ? KColors.ink
                                    : KColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _StepButton(icon: Icons.add, onTap: () => _nudge(1)),
            ],
          ),
          Text(
            'Faites tourner la roue, ou ± ${spec.format(spec.step)} avec les boutons.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: KColors.muted),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, v),
              child: Text('Enregistrer ${spec.format(v)}'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    iconSize: 28,
    style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
    onPressed: onTap,
    icon: Icon(icon),
  );
}
