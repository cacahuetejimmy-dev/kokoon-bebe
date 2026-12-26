import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../koko/koko_spot.dart';
import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/growth/growth.dart';
import '../../core/models/child.dart';
import '../../core/models/measurement.dart';
import '../../core/models/pediatric.dart';
import '../consultation/measure_sheet.dart';
import '../evidence/evidence_tab.dart';
import '../fiche/fiche_screen.dart';
import 'child_sheet.dart';
import 'documents_tab.dart';
import 'consultations_tab.dart';
import 'vaccines_tab.dart';
import 'growth_chart.dart';
import '../../app/koko_snack.dart';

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
              length: 6,
              child: KScaffold(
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
                            Tab(text: 'Consultations'),
                            Tab(text: 'Croissance'),
                            CoachTarget(
                              id: 'dtab-vaccins',
                              child: Tab(text: 'Vaccins'),
                            ),
                            CoachTarget(
                              id: 'dtab-documents',
                              child: Tab(text: 'Documents'),
                            ),
                            CoachTarget(
                              id: 'dtab-preuves',
                              child: Tab(text: 'Preuves'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                side: [
                  SideTabs(
                    const [
                      'Fiche',
                      'Consultations',
                      'Croissance',
                      'Vaccins',
                      'Documents',
                      'Preuves',
                    ],
                    wrap: (i, tab) => switch (i) {
                      3 => CoachTarget(id: 'dtab-vaccins', child: tab),
                      4 => CoachTarget(id: 'dtab-documents', child: tab),
                      5 => CoachTarget(id: 'dtab-preuves', child: tab),
                      _ => tab,
                    },
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      if (kids.length > 1)
                        for (final k in kids)
                          ChoiceChip(
                            label: Text(k.firstName),
                            selected: k.id == child?.id,
                            onSelected: (_) => s.selectedChildId.value = k.id,
                          ),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: const Text('Enfant'),
                        onPressed: () => showChildSheet(context),
                      ),
                    ],
                  ),
                ],
                body: child == null
                    ? const SizedBox.shrink()
                    : TabBarView(
                        children: [
                          _ChildCard(child: child),
                          KokoSpot(
                            topic: 'consultations',
                            child: ConsultationsTab(child: child),
                          ),
                          KokoSpot(
                            topic: 'croissance',
                            child: _GrowthTab(child: child),
                          ),
                          KokoSpot(
                            topic: 'vaccins',
                            child: VaccinesTab(child: child),
                          ),
                          KokoSpot(
                            topic: 'documents',
                            child: DocumentsTab(child: child),
                          ),
                          KokoSpot(
                            topic: 'preuves',
                            child: EvidenceTab(child: child),
                          ),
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
      title: Text(title, style: TextStyle(color: KColors.muted, fontSize: 13)),
      subtitle: Text(
        value,
        style: TextStyle(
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
        CoachTarget(
          id: 'dossier-fiche',
          child: Card(
            color: KColors.soft,
            child: ListTile(
              leading: Icon(
                Icons.picture_as_pdf_outlined,
                color: KColors.accent,
              ),
              title: const Text(
                'Fiche pour le médecin',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text(
                'Une page à montrer ou à partager en PDF : questions, '
                'traitements, allergies, croissance',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openFiche(context, c),
            ),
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
  bool _showAll = false;

  String get _field => switch (_m) {
    GrowthMeasure.weight => 'weightKg',
    GrowthMeasure.length => 'heightCm',
    GrowthMeasure.head => 'headCm',
  };

  /// Corriger une valeur, sa date, ou la retirer de la courbe (saisie
  /// erronée). Chaque changement reste dans l'historique.
  Future<void> _edit(
    BuildContext context,
    GrowthPoint p,
    List<ConsultationReport> reports,
    List<Measurement> measures,
  ) async {
    final s = SessionScope.of(context);
    final report = p.fromConsultation
        ? reports.where((r) => r.id == p.sourceId).firstOrNull
        : null;
    final measure = p.fromConsultation
        ? null
        : measures.where((m) => m.id == p.sourceId).firstOrNull;
    if (report == null && measure == null) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: KColors.cream,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                '${_fmt(p.value)} · ${frDate(p.at)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Corriger la valeur'),
              onTap: () => Navigator.pop(sheet, 'value'),
            ),
            if (measure != null)
              ListTile(
                leading: const Icon(Icons.event_outlined),
                title: const Text('Corriger la date'),
                onTap: () => Navigator.pop(sheet, 'date'),
              ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: KColors.alert),
              title: Text(
                'Retirer de la courbe (erreur de saisie)',
                style: TextStyle(color: KColors.alert),
              ),
              onTap: () => Navigator.pop(sheet, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'value':
        final spec = measureSpecs[_m.index];
        final v = await showMeasureSheet(context, spec: spec, start: p.value);
        if (v == null) return;
        if (report != null) s.consultations.update(report, {_field: v});
        if (measure != null) s.measures.update(measure, {_field: v});
      case 'date':
        final d = await showDatePicker(
          context: context,
          initialDate: p.at,
          firstDate: widget.child.birthDate,
          lastDate: s.clock(),
        );
        if (d == null || measure == null) return;
        s.measures.update(measure, {
          'takenAt': DateTime(d.year, d.month, d.day, p.at.hour, p.at.minute),
        });
      case 'delete':
        if (report != null) {
          s.consultations.update(report, {_field: null});
        } else if (measure != null) {
          final others = [
            'weightKg',
            'heightCm',
            'headCm',
          ].where((f) => f != _field).any((f) => measure.toFields()[f] != null);
          if (others) {
            s.measures.update(measure, {_field: null});
          } else {
            s.measures.softDelete(measure);
          }
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            KokoSnackBar(content: Text('Mesure retirée de la courbe.')),
          );
        }
    }
  }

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
                  Text(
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
                Text(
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SectionLabel('Toutes les mesures (${pts.length})'),
                    ),
                    Text(
                      'Touchez pour corriger',
                      style: TextStyle(color: KColors.muted, fontSize: 12),
                    ),
                  ],
                ),
                for (final p in pts.reversed.take(_showAll ? pts.length : 8))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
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
                    trailing: const Icon(Icons.edit_outlined, size: 20),
                    onTap: () => _edit(
                      context,
                      p,
                      reports.data ?? const [],
                      measures.data ?? const [],
                    ),
                  ),
                if (pts.length > 8 && !_showAll)
                  TextButton(
                    onPressed: () => setState(() => _showAll = true),
                    child: Text('Voir les ${pts.length} mesures'),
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
