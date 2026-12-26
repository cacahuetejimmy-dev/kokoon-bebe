import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../core/growth/growth.dart';
import '../../core/models/child.dart';
import '../../core/models/treatment.dart';
import '../dossier/growth_chart.dart';
import 'fiche_data.dart';

const _ink = Color(0xFF12302F);
const _muted = Color(0xFF4B5D63);
const _teal = Color(0xFF0E6E6B);
const _red = Color(0xFFA3261C);

TextStyle _t(double size, {FontWeight w = FontWeight.w400, Color c = _ink}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      height: 1.35,
      fontWeight: w,
      color: c,
      letterSpacing: 0,
      decoration: TextDecoration.none,
    );

TextStyle _title(double size, {Color c = _ink}) => TextStyle(
  fontFamily: 'Jakarta',
  fontSize: size,
  height: 1.15,
  fontWeight: FontWeight.w800,
  color: c,
  decoration: TextDecoration.none,
);

/// Une page A4 (595 x 842 points), toujours sur fond blanc. Si la famille a
/// beaucoup noté, tout rétrécit pour tenir sur la page.
class FichePage extends StatelessWidget {
  const FichePage(this.d, {super.key});
  static const size = Size(595, 842);
  final FicheData d;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: SizedBox.fromSize(
      size: size,
      child: ColoredBox(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 28, 32, 22),
          child: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topCenter,
                    child: SizedBox(width: 531, child: _Medical(d)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Informations notées par la famille dans Kokoon Bébé, le '
                '${frDate(d.now)} à ${frTime(d.now)}. Ce document ne contient '
                'aucun avis médical.',
                textAlign: TextAlign.center,
                style: _t(8.5, c: _muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ----- Contenus communs -----

String _identity(FicheData d) => [
  switch (d.child.sex) {
    Sex.fille => 'Née le ${frDate(d.child.birthDate)}',
    Sex.garcon => 'Né le ${frDate(d.child.birthDate)}',
    Sex.nonPrecise => 'Naissance : ${frDate(d.child.birthDate)}',
  },
  d.child.ageLabel(d.now),
  if (d.child.bloodGroup != null) 'groupe ${d.child.bloodGroup}',
].join(' · ');

String? _visit(FicheData d) {
  final a = d.next;
  return a == null
      ? null
      : 'RDV du ${frDate(a.scheduledAt)} à ${frTime(a.scheduledAt)}\n'
            '${d.nextWho} · ${d.nextReason}';
}

String _num(double v, int decimals) =>
    v.toStringAsFixed(decimals).replaceAll('.', ',');

/// Dernière mesure de chaque sorte, avec sa date.
List<(String, String, String)> _measures(FicheData d) => [
  for (final (g, p) in [
    (GrowthMeasure.weight, d.weights),
    (GrowthMeasure.length, d.lengths),
    (GrowthMeasure.head, d.heads),
  ])
    if (p.isNotEmpty)
      (
        g.label,
        '${_num(p.last.value, g.decimals)} ${g.unit}',
        'le ${frDayShort(p.last.at)}',
      ),
];

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.children, this.color = _teal});
  final String title;
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: _title(13, c: color)),
      const SizedBox(height: 5),
      ...children,
    ],
  );
}

List<Widget> _allergies(FicheData d) => [
  Text(
    d.child.allergies.isEmpty
        ? 'Aucune allergie notée'
        : d.child.allergies.join(', '),
    style: d.child.allergies.isEmpty
        ? _t(11)
        : _t(13, w: FontWeight.w700, c: _red),
  ),
  if (d.child.medicalHistory?.trim().isNotEmpty ?? false) ...[
    const SizedBox(height: 4),
    Text('Antécédents : ${d.child.medicalHistory}', style: _t(11)),
  ],
];

List<Widget> _treatments(FicheData d) => [
  if (d.treatments.isEmpty)
    Text('Aucun traitement en cours noté', style: _t(11)),
  for (final t in d.treatments)
    Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${t.medication}, ${t.dose}\n',
              style: _t(11.5, w: FontWeight.w700),
            ),
            TextSpan(
              text:
                  '${t.plans.map((p) => p.slot.label.toLowerCase()).join(', ')}'
                  ' · depuis le ${frDayShort(t.startDate)}'
                  '${t.endDate == null ? '' : ', jusqu’au ${frDayShort(t.endDate!)}'}',
              style: _t(10.5, c: _muted),
            ),
          ],
        ),
      ),
    ),
];

List<Widget> _week(FicheData d) => [
  if (d.week.isEmpty) Text('Rien de noté ces 7 derniers jours', style: _t(11)),
  for (final (t, lines) in d.week)
    Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$t : ',
              style: _t(10.5, w: FontWeight.w700),
            ),
            TextSpan(text: lines.join(' ; '), style: _t(10.5)),
          ],
        ),
      ),
    ),
];

Widget _chart(FicheData d, double ratio) => d.weights.isEmpty
    ? Text('Pas encore de poids noté', style: _t(11))
    : Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GrowthChart(
            measure: GrowthMeasure.weight,
            child: d.child,
            points: d.weights,
            now: d.now,
            paper: true,
            aspectRatio: ratio,
          ),
          Text(
            'Poids en kg. Bande : 3e au 97e percentile OMS.',
            style: _t(8.5, c: _muted),
          ),
        ],
      );

const _maxQuestions = 9;

List<Widget> _questions(FicheData d) => [
  if (d.questions.isEmpty) Text('Pas de question notée', style: _t(11)),
  for (final q in d.questions.take(_maxQuestions))
    Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 13,
            height: 13,
            margin: const EdgeInsets.only(top: 1, right: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: _teal, width: 1.4),
            ),
          ),
          Expanded(
            child: Text(
              '${q.text}${q.important ? '  (important)' : ''}',
              style: _t(
                11.5,
                w: q.important ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    ),
  if (d.questions.length > _maxQuestions)
    Text(
      'et ${d.questions.length - _maxQuestions} autres dans l’application',
      style: _t(10.5, c: _muted),
    ),
];

Widget _measureRow(FicheData d) => Row(
  children: [
    for (final (name, value, at) in _measures(d))
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: _t(9.5, c: _muted)),
            Text(value, style: _title(16)),
            Text(at, style: _t(9.5, c: _muted)),
          ],
        ),
      ),
  ],
);

Widget _last(FicheData d) => _Section(
  'Dernière consultation',
  children: [
    Text(
      '${frDate(d.lastConclusion!.$1)} : ${d.lastConclusion!.$2}',
      style: _t(11),
    ),
  ],
);

/// Sobre, deux colonnes, comme un document médical.
class _Medical extends StatelessWidget {
  const _Medical(this.d);
  final FicheData d;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.child.firstName, style: _title(26)),
                  const SizedBox(height: 3),
                  Text(_identity(d), style: _t(11.5)),
                ],
              ),
            ),
            if (_visit(d) case final v?)
              Text(
                v,
                textAlign: TextAlign.right,
                style: _t(10.5, c: _muted),
              ),
          ],
        ),
        Container(
          height: 2,
          margin: const EdgeInsets.symmetric(vertical: 13),
          color: _teal,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Section('Questions à poser', children: _questions(d)),
                  gap,
                  _Section('Ces 7 derniers jours', children: _week(d)),
                  if (d.lastConclusion != null) ...[gap, _last(d)],
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Section('Allergies', color: _red, children: _allergies(d)),
                  gap,
                  _Section('Traitements en cours', children: _treatments(d)),
                  gap,
                  _Section(
                    'Croissance',
                    children: [
                      _measureRow(d),
                      const SizedBox(height: 8),
                      _chart(d, 1.15),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
