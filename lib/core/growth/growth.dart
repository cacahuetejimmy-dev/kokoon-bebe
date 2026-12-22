import 'dart:math' as math;

import '../models/child.dart';
import '../models/measurement.dart';
import '../models/pediatric.dart';
import 'who_tables.dart';

enum GrowthMeasure { weight, length, head }

extension GrowthMeasureInfo on GrowthMeasure {
  String get label => switch (this) {
    GrowthMeasure.weight => 'Poids',
    GrowthMeasure.length => 'Taille',
    GrowthMeasure.head => 'Périmètre crânien',
  };
  String get unit => this == GrowthMeasure.weight ? 'kg' : 'cm';
  int get decimals => this == GrowthMeasure.weight ? 2 : 1;

  /// Sans sexe renseigné, on prend la moyenne fille/garçon.
  List<Lms> table(Sex sex) => switch ((this, sex)) {
    (GrowthMeasure.weight, Sex.fille) => weightGirls,
    (GrowthMeasure.weight, _) => weightBoys,
    (GrowthMeasure.length, Sex.fille) => lengthGirls,
    (GrowthMeasure.length, _) => lengthBoys,
    (GrowthMeasure.head, Sex.fille) => headGirls,
    (GrowthMeasure.head, _) => headBoys,
  };
}

/// Âge en mois (décimal) à une date.
double ageInMonths(DateTime birth, DateTime at) =>
    at.difference(birth).inHours / 24 / 30.4375;

Lms _lmsAt(List<Lms> t, double months) {
  final m = months.clamp(0, t.length - 1).toDouble();
  final i = m.floor();
  if (i >= t.length - 1) return t.last;
  final f = m - i;
  final a = t[i], b = t[i + 1];
  return (
    a.$1 + (b.$1 - a.$1) * f,
    a.$2 + (b.$2 - a.$2) * f,
    a.$3 + (b.$3 - a.$3) * f,
  );
}

/// Valeur de la courbe OMS pour un z-score donné (0 = médiane).
double whoValue(GrowthMeasure g, Sex sex, double months, double z) {
  final (l, m, s) = _lmsAt(g.table(sex), months);
  if (l.abs() < 1e-6) return m * math.exp(s * z);
  return m * math.pow(1 + l * s * z, 1 / l).toDouble();
}

/// Z-score OMS d'une mesure.
double whoZ(GrowthMeasure g, Sex sex, double months, double value) {
  final (l, m, s) = _lmsAt(g.table(sex), months);
  if (l.abs() < 1e-6) return math.log(value / m) / s;
  return (math.pow(value / m, l) - 1) / (l * s);
}

/// Percentile (0–100) à partir d'un z-score.
double percentileOf(double z) {
  // Approximation d'Abramowitz et Stegun de la fonction de répartition normale.
  final t = 1 / (1 + 0.2316419 * z.abs());
  final d = 0.3989423 * math.exp(-z * z / 2);
  final p =
      d *
      t *
      (0.3193815 +
          t * (-0.3565638 + t * (1.781478 + t * (-1.821256 + t * 1.330274))));
  return (z >= 0 ? 1 - p : p) * 100;
}

/// Lecture prudente, jamais un diagnostic.
String percentileLabel(double z) {
  final p = percentileOf(z).round().clamp(1, 99);
  if (z < -2 || z > 2) return '${p}e percentile · à regarder avec le pédiatre';
  return '${p}e percentile';
}

class GrowthPoint {
  const GrowthPoint(
    this.at,
    this.value, {
    this.fromConsultation = false,
    this.sourceId,
  });
  final DateTime at;
  final double value;
  final bool fromConsultation;

  /// Compte-rendu ou mesure maison d'où vient le point (pour le corriger).
  final String? sourceId;
}

/// Toutes les mesures d'un enfant (consultations + mesures maison), triées.
List<GrowthPoint> growthPoints(
  GrowthMeasure g, {
  required String childId,
  required List<ConsultationReport> reports,
  required List<Measurement> measures,
  required Map<String, DateTime> appointmentDates,
}) {
  double? pick(double? w, double? h, double? c) => switch (g) {
    GrowthMeasure.weight => w,
    GrowthMeasure.length => h,
    GrowthMeasure.head => c,
  };
  final out = <GrowthPoint>[
    for (final r in reports)
      if (r.childId == childId)
        if (pick(r.weightKg, r.heightCm, r.headCm) case final v?)
          GrowthPoint(
            r.startedAt ??
                appointmentDates[r.appointmentId] ??
                r.meta.createdAt,
            v,
            fromConsultation: true,
            sourceId: r.id,
          ),
    for (final m in measures)
      if (m.childId == childId)
        if (pick(m.weightKg, m.heightCm, m.headCm) case final v?)
          GrowthPoint(m.takenAt, v, sourceId: m.id),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return out;
}
