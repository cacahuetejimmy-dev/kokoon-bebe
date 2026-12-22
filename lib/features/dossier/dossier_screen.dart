import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/growth/growth.dart';
import '../../core/models/child.dart';
import '../../core/models/measurement.dart';
import '../../core/models/pediatric.dart';
import '../consultation/measure_sheet.dart';
import '../evidence/evidence_tab.dart';
import 'child_sheet.dart';
import 'documents_tab.dart';
import 'vaccines_tab.dart';
import 'growth_chart.dart';

/// Dossier de l'enfant : fiche et croissance. Onglets internes pour éviter
/// de faire défiler.
class DossierScreen extends StatelessWidget {
  const DossierScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<Child>>(
      stream: s.children.watchItems(),
      builder: (context, snap) {
        final kids = snap.data ?? const <Child>[];
        return ValueListenableBuilder<String?>(
          valueListenable: s.selectedChildId,
          builder: (context, id, _) {
            final child =
                kids.where((k) => k.id == id).firstOrNull ?? kids.firstOrNull;
            return DefaultTabController(
              length: 5,
              child: Scaffold(
                appBar: AppBar(
                  title: Text(
                    child == null ? 'Dossier' : 'Dossier de ${child.firstName}',
                  ),
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(96),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 48,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            children: [
                              for (final k in kids)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(k.firstName),
                                    selected: k.id == child?.id,
                                    onSelected: (_) =>
                                        s.selectedChildId.value = k.id,
                                  ),
                                ),
                              ActionChip(
                                avatar: const Icon(Icons.add, size: 18),
                                label: const Text('Ajouter un enfant'),
                                onPressed: () => showChildSheet(context),
                              ),
                            ],
                          ),
                        ),
                        const TabBar(
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          tabs: [
                            Tab(text: 'Fiche'),
                            Tab(text: 'Croissance'),
                            Tab(text: 'Vaccins'),
                            Tab(text: 'Documents'),
                            Tab(text: 'Preuves'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                body: child == null
                    ? const SizedBox.shrink()
                    : TabBarView(
                        children: [
                          _ChildCard(child: child),
                          _GrowthTab(child: child),
                          VaccinesTab(child: child),
                          DocumentsTab(child: child),
                          EvidenceTab(child: child),
                        ],
                      ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.child});
  final Child child;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final c = child;
    Widget row(IconData icon, String title, String value) => ListTile(
      leading: Icon(icon, color: KColors.sageDark),
      title: Text(
        title,
        style: const TextStyle(color: KColors.muted, fontSize: 13),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          color: KColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              row(
                Icons.cake_outlined,
                'Naissance',
                '${frDate(c.birthDate)} · ${c.ageLabel(s.clock())}',
              ),
              row(Icons.wc_outlined, 'Sexe', switch (c.sex) {
                Sex.fille => 'Fille',
                Sex.garcon => 'Garçon',
                Sex.nonPrecise => 'Non précisé',
              }),
              row(
                Icons.bloodtype_outlined,
                'Groupe sanguin',
                c.bloodGroup ?? 'Inconnu',
              ),
              row(
                Icons.warning_amber_outlined,
                'Allergies',
                c.allergies.isEmpty ? 'Aucune connue' : c.allergies.join(', '),
              ),
              if (c.medicalHistory != null)
                row(Icons.notes_outlined, 'Antécédents', c.medicalHistory!),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => showChildSheet(context, child: c),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Modifier la fiche'),
        ),
      ],
    );
  }
}

class _GrowthTab extends StatefulWidget {
  const _GrowthTab({required this.child});
  final Child child;
  @override
  State<_GrowthTab> createState() => _GrowthTabState();
}

class _GrowthTabState extends State<_GrowthTab> {
  GrowthMeasure _m = GrowthMeasure.weight;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final c = widget.child;
    return StreamBuilder<List<ConsultationReport>>(
      stream: s.consultations.watchItems(),
      builder: (context, reports) => StreamBuilder<List<Measurement>>(
        stream: s.measures.watchItems(),
        builder: (context, measures) => StreamBuilder<List<Appointment>>(
          stream: s.appointments.watchItems(),
          builder: (context, appts) {
            final dates = {
              for (final a in appts.data ?? const <Appointment>[])
                a.id: a.scheduledAt,
            };
            final pts = growthPoints(
              _m,
              childId: c.id,
              reports: reports.data ?? const [],
              measures: measures.data ?? const [],
              appointmentDates: dates,
            );
            final last = pts.lastOrNull;
            final now = s.clock();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                SegmentedButton<GrowthMeasure>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: GrowthMeasure.weight,
                      label: Text('Poids'),
                    ),
                    ButtonSegment(
                      value: GrowthMeasure.length,
                      label: Text('Taille'),
                    ),
                    ButtonSegment(
                      value: GrowthMeasure.head,
                      label: Text('Crâne'),
                    ),
                  ],
                  selected: {_m},
                  onSelectionChanged: (v) => setState(() => _m = v.first),
                ),
                const SizedBox(height: 10),
                if (last != null)
                  Text(
                    '${_fmt(last.value)} le ${frDayShort(last.at)} · ${percentileLabel(whoZ(_m, c.sex, ageInMonths(c.birthDate, last.at), last.value))}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  )
                else
                  const Text(
                    'Pas encore de mesure.',
                    style: TextStyle(color: KColors.muted),
                  ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: GrowthChart(
                      measure: _m,
                      child: c,
                      points: pts,
                      now: now,
                    ),
                  ),
                ),
                const Text(
                  'Zone verte : du 3e au 97e percentile (courbes OMS). '
                  'Une courbe se lit dans la durée, avec le pédiatre.',
                  style: TextStyle(color: KColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () => _add(context, last?.value),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter une mesure'),
                  ),
                ),
                const SizedBox(height: 8),
                for (final p in pts.reversed.take(6))
                  ListTile(
                    dense: true,
                    leading: Icon(
                      p.fromConsultation
                          ? Icons.medical_services_outlined
                          : Icons.home_outlined,
                      color: KColors.sageDark,
                    ),
                    title: Text(_fmt(p.value)),
                    subtitle: Text(
                      '${frDate(p.at)} · ${p.fromConsultation ? 'consultation' : 'maison'}',
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _fmt(double v) =>
      '${v.toStringAsFixed(_m.decimals).replaceAll('.', ',')} ${_m.unit}';

  Future<void> _add(BuildContext context, double? previous) async {
    final s = SessionScope.of(context);
    final spec = measureSpecs[_m.index];
    final v = await showMeasureSheet(
      context,
      spec: spec,
      start: previous ?? spec.fallback,
      previous: previous,
    );
    if (v == null) return;
    s.measures.create(
      Measurement(
        s.measures.newMeta(),
        childId: widget.child.id,
        takenAt: s.clock(),
        weightKg: _m == GrowthMeasure.weight ? v : null,
        heightCm: _m == GrowthMeasure.length ? v : null,
        headCm: _m == GrowthMeasure.head ? v : null,
      ),
    );
  }
}
