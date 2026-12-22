import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';
import '../family_data/family_data.dart';
import '../../app/haptics.dart';

/// Question toute prête, conseillée pour une tranche d'âge (en mois).
class FrequentQuestion {
  const FrequentQuestion(
    this.text,
    this.category, {
    this.fromMonths = 0,
    this.toMonths = 72,
  });
  final String text;
  final QuestionCategory category;
  final int fromMonths;
  final int toMonths;

  bool fitsAge(int months) => months >= fromMonths && months <= toMonths;
}

/// Les questions que les parents posent le plus souvent au pédiatre.
const frequentQuestions = <FrequentQuestion>[
  // Alimentation
  FrequentQuestion(
    'Boit-il assez ? Quelle quantité par biberon à son âge ?',
    QuestionCategory.alimentation,
    toMonths: 12,
  ),
  FrequentQuestion(
    'Combien de tétées ou de biberons par jour, et faut-il le réveiller pour manger ?',
    QuestionCategory.alimentation,
    toMonths: 6,
  ),
  FrequentQuestion(
    'Quand et comment commencer la diversification ?',
    QuestionCategory.alimentation,
    fromMonths: 3,
    toMonths: 8,
  ),
  FrequentQuestion(
    'Quels aliments introduire en premier, et lesquels éviter (allergènes) ?',
    QuestionCategory.alimentation,
    fromMonths: 4,
    toMonths: 12,
  ),
  FrequentQuestion(
    'Quel lait choisir, et quand passer au lait 2e âge ou de croissance ?',
    QuestionCategory.alimentation,
    fromMonths: 4,
    toMonths: 24,
  ),
  FrequentQuestion(
    'Faut-il lui donner de l’eau entre les repas ?',
    QuestionCategory.alimentation,
    toMonths: 12,
  ),
  // Digestion
  FrequentQuestion(
    'Il régurgite souvent : est-ce normal ou un reflux ?',
    QuestionCategory.digestion,
    toMonths: 12,
  ),
  FrequentQuestion(
    'Ses selles sont-elles normales (couleur, fréquence) ?',
    QuestionCategory.digestion,
  ),
  FrequentQuestion(
    'Que faire en cas de constipation ?',
    QuestionCategory.digestion,
  ),
  FrequentQuestion(
    'Il pleure beaucoup le soir : coliques ? Que peut-on faire ?',
    QuestionCategory.digestion,
    toMonths: 5,
  ),
  // Sommeil
  FrequentQuestion(
    'Combien d’heures doit-il dormir à son âge ?',
    QuestionCategory.sommeil,
  ),
  FrequentQuestion(
    'Il se réveille souvent la nuit : comment l’aider à faire ses nuits ?',
    QuestionCategory.sommeil,
  ),
  FrequentQuestion(
    'Comment le coucher en sécurité (position, gigoteuse, tétine) ?',
    QuestionCategory.sommeil,
    toMonths: 12,
  ),
  // Peau
  FrequentQuestion(
    'Il a des plaques rouges ou sèches : eczéma ? Quelle crème ?',
    QuestionCategory.peau,
  ),
  FrequentQuestion(
    'Comment soigner l’érythème fessier ?',
    QuestionCategory.peau,
    toMonths: 36,
  ),
  FrequentQuestion(
    'Croûtes de lait sur la tête : que faire ?',
    QuestionCategory.peau,
    toMonths: 12,
  ),
  // Respiration
  FrequentQuestion(
    'Il a le nez bouché : comment et à quelle fréquence faire les lavages de nez ?',
    QuestionCategory.respiration,
  ),
  FrequentQuestion(
    'Il respire bruyamment ou tousse la nuit : est-ce inquiétant ?',
    QuestionCategory.respiration,
  ),
  FrequentQuestion(
    'À partir de quand la fièvre doit-elle nous faire consulter ?',
    QuestionCategory.respiration,
  ),
  // Croissance et développement
  FrequentQuestion(
    'Sa courbe de poids et de taille est-elle normale ?',
    QuestionCategory.croissance,
  ),
  FrequentQuestion(
    'Son développement est-il normal pour son âge (tenir sa tête, s’asseoir, marcher) ?',
    QuestionCategory.croissance,
  ),
  FrequentQuestion(
    'Faut-il donner de la vitamine D, et jusqu’à quand ?',
    QuestionCategory.croissance,
  ),
  FrequentQuestion(
    'Les poussées dentaires : comment le soulager ?',
    QuestionCategory.croissance,
    fromMonths: 3,
    toMonths: 30,
  ),
  // Comportement
  FrequentQuestion(
    'Il pleure beaucoup : comment savoir ce qu’il a ?',
    QuestionCategory.comportement,
    toMonths: 12,
  ),
  FrequentQuestion(
    'Les écrans : à partir de quel âge et combien de temps ?',
    QuestionCategory.comportement,
    fromMonths: 6,
  ),
  FrequentQuestion(
    'Il ne parle pas encore beaucoup : est-ce normal ?',
    QuestionCategory.comportement,
    fromMonths: 15,
  ),
  // Vaccins
  FrequentQuestion(
    'Quels vaccins sont prévus aujourd’hui et quels effets surveiller ?',
    QuestionCategory.vaccins,
  ),
  FrequentQuestion(
    'Peut-on donner du paracétamol après le vaccin, à quelle dose ?',
    QuestionCategory.vaccins,
  ),
  FrequentQuestion(
    'Quel est le prochain vaccin et quand ?',
    QuestionCategory.vaccins,
  ),
  // Traitement
  FrequentQuestion(
    'Quelle dose de paracétamol pour son poids actuel ?',
    QuestionCategory.traitement,
  ),
  FrequentQuestion(
    'Peut-on renouveler l’ordonnance en cours ?',
    QuestionCategory.traitement,
  ),
  FrequentQuestion(
    'Que mettre dans la trousse à pharmacie pour bébé ?',
    QuestionCategory.traitement,
  ),
  // Autre
  FrequentQuestion(
    'Peut-il aller à la crèche ou chez la nounou avec ces symptômes ?',
    QuestionCategory.autre,
  ),
  FrequentQuestion(
    'Pouvez-vous remplir le certificat ou le carnet de santé ?',
    QuestionCategory.autre,
  ),
];

int ageInMonths(DateTime birth, DateTime now) {
  var m = (now.year - birth.year) * 12 + now.month - birth.month;
  if (now.day < birth.day) m--;
  return m < 0 ? 0 : m;
}

/// Feuille « Questions fréquentes » : on coche, on ajoute tout d'un coup.
Future<int?> showFrequentQuestions(
  BuildContext context, {
  required String childId,
  required List<PediatricQuestion> existing,
}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: KColors.cream,
  builder: (_) => FamilyDataBuilder(
    builder: (context, data) {
      final child = data.children.where((c) => c.id == childId).firstOrNull;
      return _FrequentSheet(
        childId: childId,
        months: child == null ? null : ageInMonths(child.birthDate, data.now),
        firstName: child?.firstName,
        existing: {
          for (final q in existing)
            if (q.childId == childId) q.text.trim().toLowerCase(),
        },
      );
    },
  ),
);

class _FrequentSheet extends StatefulWidget {
  const _FrequentSheet({
    required this.childId,
    required this.months,
    required this.firstName,
    required this.existing,
  });
  final String childId;
  final int? months;
  final String? firstName;
  final Set<String> existing;

  @override
  State<_FrequentSheet> createState() => _FrequentSheetState();
}

class _FrequentSheetState extends State<_FrequentSheet> {
  final _picked = <FrequentQuestion>{};
  QuestionCategory? _cat;
  bool _forAge = true;

  bool _already(FrequentQuestion q) =>
      widget.existing.contains(q.text.trim().toLowerCase());

  void _add() {
    final s = SessionScope.of(context);
    for (final q in _picked) {
      s.questions.create(
        PediatricQuestion(
          s.questions.newMeta(),
          childId: widget.childId,
          text: q.text,
          category: q.category,
        ),
      );
    }
    Haptics.success(context);
    Navigator.pop(context, _picked.length);
  }

  @override
  Widget build(BuildContext context) {
    final months = widget.months;
    final list = frequentQuestions
        .where((q) => _cat == null || q.category == _cat)
        .where((q) => !_forAge || months == null || q.fitsAge(months))
        .toList();
    final cats = {for (final q in frequentQuestions) q.category}.toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              'Questions fréquentes',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Cochez celles qui vous concernent, elles rejoignent la boîte à questions.',
              style: TextStyle(color: KColors.muted),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                if (months != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(
                        'Pour ${widget.firstName ?? 'son âge'} (${months < 24 ? '$months mois' : '${months ~/ 12} ans'})',
                      ),
                      selected: _forAge,
                      onSelected: (v) => setState(() => _forAge = v),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: const Text('Tous les thèmes'),
                    selected: _cat == null,
                    onSelected: (_) => setState(() => _cat = null),
                  ),
                ),
                for (final c in cats)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(c.label),
                      selected: _cat == c,
                      onSelected: (_) => setState(() => _cat = c),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              children: [
                for (final q in list)
                  CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _already(q) || _picked.contains(q),
                    onChanged: _already(q)
                        ? null
                        : (v) => setState(
                            () =>
                                v == true ? _picked.add(q) : _picked.remove(q),
                          ),
                    title: Text(q.text),
                    subtitle: Text(
                      _already(q)
                          ? '${q.category.label} · déjà dans vos questions'
                          : q.category.label,
                    ),
                  ),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Aucune question de ce thème pour son âge.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: KColors.muted),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _picked.isEmpty ? null : _add,
                  child: Text(
                    _picked.isEmpty
                        ? 'Cochez une ou plusieurs questions'
                        : 'Ajouter ${_picked.length} question${_picked.length > 1 ? 's' : ''}',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
