import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/haptics.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../koko/koko_avatar.dart';
import '../coach/coach.dart';
import '../koko/koko_nav.dart';
import '../settings/settings_screen.dart' show openDemo;

/// Une question fréquente sur l'utilisation de l'appli.
class HelpEntry {
  const HelpEntry(this.question, this.answer);
  final String question;
  final String answer;
}

/// Questions-réponses par thème. Uniquement l'utilisation de l'appli :
/// jamais d'avis médical (c'est le pédiatre qui décide).
const helpSections = <(String, IconData, List<HelpEntry>)>[
  (
    'Premiers pas',
    Icons.flag_outlined,
    [
      HelpEntry(
        'Par où commencer ?',
        'Ajoutez le prochain RDV (onglet RDV, « + RDV »), puis notez vos '
            'questions dans l’onglet Questions. Le jour J, touchez le bouton '
            'rouge Consulter. Le reste vient au fil de l’eau.',
      ),
      HelpEntry(
        'Et si je tourne le téléphone ?',
        'L’appli passe en plein écran : le menu se range à gauche, les '
            'onglets et boutons de l’écran à droite. L’icône en haut à '
            'droite quitte ou remet le plein écran.',
      ),
      HelpEntry(
        'Comment refaire la visite guidée ?',
        'Ici en haut, « Visite guidée pas à pas », ou dans Réglages > '
            'Apparence > Découvrir. Koko vous montre chaque onglet en 8 étapes.',
      ),
      HelpEntry(
        'Comment essayer sans toucher à mes données ?',
        'Réglages > Apparence > « Essayer la version démo » : une famille '
            'd’exemple (Lou et Emma). Rien n’y est enregistré. « Quitter » '
            'en haut pour revenir.',
      ),
      HelpEntry(
        'Comment ajouter un enfant ?',
        'Dans le Dossier, « + Ajouter un enfant », ou dans Réglages > Menu. '
            'Choisissez ensuite l’enfant en haut de l’accueil.',
      ),
    ],
  ),
  (
    'Journal de bébé',
    Icons.child_care,
    [
      HelpEntry(
        'Comment noter un repas, un dodo ou un change ?',
        'Sur l’accueil, touchez Repas, Dodo, Change ou Temp. '
            'C’est noté en un geste, avec l’heure, et l’autre parent le voit.',
      ),
      HelpEntry(
        'Comment dicter le journal à Koko ?',
        'Sur l’accueil, « Dicter à Koko » : parlez, puis « J’ai fini ». '
            'Vérifiez les heures et les quantités avant d’enregistrer. Une '
            'question dictée va dans la liste du pédiatre. Un médicament '
            'reste à cocher dans Traitements. Il faut Internet : la voix '
            'est envoyée à l’IA de Google.',
      ),
      HelpEntry(
        'Comment lire la frise de la journée ?',
        'Une ligne pour les dodos, une pour les repas, une pour les changes, '
            'de minuit à minuit. Touchez un repère pour le détail. Glissez '
            'vers la droite, ou touchez la flèche, pour revoir les jours '
            'd’avant. Un rond creux est un mot de la nounou, à l’heure où il '
            'a été écrit.',
      ),
      HelpEntry(
        'Pourquoi l’accueil change-t-il dans la journée ?',
        'La carte du haut montre ce qui sert maintenant : qui dépose le '
            'matin, qui récupère, les prises, demain le soir, le dernier '
            'repas la nuit. Un jour de RDV, elle affiche le compte à rebours, '
            '« Consulter » et ce qu’il faut emporter. La nuit, « Voir tout '
            'l’accueil » affiche le reste.',
      ),
      HelpEntry(
        'Comment l’appli choisit-elle la tenue de bébé ?',
        'La carte météo de l’accueil suit la température ressentie là '
            'où vous êtes pendant les trois prochaines heures, et l’âge de '
            'l’enfant. Les accessoires de poussette tiennent compte de '
            'toute la journée : pluie, soleil, froid, brouillard. Après '
            '19 h, elle prépare le lendemain. Ce sont des repères : touchez '
            'la nuque de bébé et adaptez.',
      ),
      HelpEntry(
        'La météo ne correspond pas : que faire ?',
        'Touchez la carte météo de l’accueil, puis le temps que vous voyez '
            'chez vous. Vérifiez aussi le « Lieu » : « Utiliser ma '
            'position », ou tapez votre ville. Le bas de la page dit '
            'l’heure de la dernière mise à jour. Le service météo '
            'Open-Meteo reçoit seulement une position arrondie à 1 km '
            'environ.',
      ),
      HelpEntry(
        'Qu’est-ce que « La journée de… » le soir ?',
        'Un jour de garde, le résumé s’ouvre tout seul autour de l’heure où '
            'l’on récupère bébé : repas, dodos, changes, prises et mots de la '
            'nounou. « Bien reçu » le range, et l’autre parent voit qui l’a '
            'lu. Une prise « pas cochée, à demander » n’est pas forcément '
            'oubliée : vérifiez avec la personne qui gardait.',
      ),
      HelpEntry(
        'Comment fonctionne le chrono de tétée ?',
        'Repas > Tétée, puis touchez le sein gauche ou droit : le chrono '
            'démarre. Touchez à nouveau le sein en cours pour mettre en '
            'pause, l’autre sein pour changer, puis « Terminer ».',
      ),
      HelpEntry(
        'Comment supprimer une note du journal ?',
        'Dans la liste du journal, la corbeille à côté de la note la '
            'supprime, après une confirmation. Notez-la à nouveau si besoin.',
      ),
      HelpEntry(
        'À quoi sert ce journal pour le RDV ?',
        'Avant chaque RDV, Koko fait la synthèse depuis le dernier : repas, '
            'sommeil, couches, températures, et propose des questions à '
            'ajouter. Onglet Questions ou fiche RDV > « Synthèse ».',
      ),
    ],
  ),
  (
    'Questions pour le pédiatre',
    Icons.help_outline,
    [
      HelpEntry(
        'Comment ajouter une question ?',
        'Onglet Questions, bouton « + Question », ou « Noter une question '
            'pour le pédiatre » sur l’accueil. Choisissez le RDV concerné.',
      ),
      HelpEntry(
        'Où sont les questions déjà prêtes ?',
        'Onglet Questions > « Questions fréquentes, prêtes à cocher » : '
            'celles que les parents posent le plus à l’âge de votre enfant.',
      ),
      HelpEntry(
        'Comment mettre une question en premier ?',
        'Cochez « Important : à poser en premier » en l’écrivant : elle '
            'passe en tête le jour du RDV.',
      ),
      HelpEntry(
        'Que deviennent les questions non posées ?',
        'Pendant la consultation, « Reporter au prochain RDV » les garde '
            'pour la suite (onglet Reportées).',
      ),
    ],
  ),
  (
    'RDV et consultation',
    Icons.event,
    [
      HelpEntry(
        'Comment ajouter ou supprimer un RDV ?',
        'Onglet RDV, « + RDV ». Pour supprimer : ouvrez la fiche du RDV, '
            'menu ⋮ > Supprimer, puis confirmez.',
      ),
      HelpEntry(
        'Comment se passe le jour J ?',
        'Touchez Consulter (bouton rouge au centre) : 1) demander au '
            'médecin l’accord pour enregistrer, 2) les questions une à une, '
            '3) le compte-rendu, avec la photo de l’ordonnance.',
      ),
      HelpEntry(
        'Et un RDV imprévu (médecin de garde, urgences) ?',
        'Consulter > « RDV imprévu » : choisissez Pédiatre, Médecin de '
            'garde, Urgences ou Autre, puis « Démarrer maintenant ».',
      ),
      HelpEntry(
        'J’ai validé un RDV avant sa date, que faire ?',
        'Il reste dans vos RDV à venir, avec « Marqué terminé : à vérifier ». '
            'Ouvrez sa fiche et touchez l’encart pour le remettre à venir, '
            'ou pour le ranger à la date où il a vraiment eu lieu.',
      ),
      HelpEntry(
        'Où retrouver les comptes-rendus passés ?',
        'Dossier > Consultations : tous les RDV passés, du plus récent au '
            'plus ancien. Touchez-en un pour le relire ou le compléter.',
      ),
      HelpEntry(
        'Comment retrouver ce qu’a dit le pédiatre ?',
        'Koko > « Demander », par exemple « Qu’a dit le pédiatre pour le '
            'nez ? ». Il recopie vos comptes-rendus mot à mot ; touchez le '
            'passage pour ouvrir le compte-rendu.',
      ),
      HelpEntry(
        'Le mémo vaccin, c’est quoi ?',
        'Pour un RDV avec vaccin, la fiche RDV affiche « Avant de partir » : '
            'patchs, vaccins sortis du frigo, carnet de santé. Coché ici, '
            'c’est coché pour les deux parents.',
      ),
    ],
  ),
  (
    'Garde et calendrier',
    Icons.calendar_month_outlined,
    [
      HelpEntry(
        'Comment régler qui dépose et qui récupère ?',
        'Onglet RDV > Garde : la semaine type, jour par jour. « Comme '
            'lundi » recopie les mêmes horaires.',
      ),
      HelpEntry(
        'Comment ajouter des vacances ou une fermeture de crèche ?',
        'Onglet RDV > Calendrier, ajoutez une période. Les fermetures '
            'comptent seulement du lundi au vendredi.',
      ),
      HelpEntry(
        'Où voir le bilan du mois ?',
        'Onglet RDV, « Bilan du mois » : jours de garde, fermetures, RDV.',
      ),
    ],
  ),
  (
    'Traitements',
    Icons.medication_outlined,
    [
      HelpEntry(
        'Comment ajouter un traitement ?',
        'Après la photo de l’ordonnance, ou depuis la carte Traitements de '
            'l’accueil. L’appli ne donne jamais de dose : c’est '
            'l’ordonnance qui fait foi.',
      ),
      HelpEntry(
        'Comment éviter une double dose ?',
        'Chaque prise cochée l’est pour tout le monde (parents, nounou, '
            'crèche). Chacun voit qui l’a donnée et à quelle heure.',
      ),
    ],
  ),
  (
    'Dossier santé',
    Icons.folder_outlined,
    [
      HelpEntry(
        'Comment cocher un vaccin fait ?',
        'Dossier > Vaccins, touchez le rond : il devient une coche verte. '
            'Touchez-le à nouveau pour modifier ou retirer.',
      ),
      HelpEntry(
        'Comment ajouter une mesure ou corriger la courbe ?',
        'Dossier > Croissance. Touchez un point de la courbe pour le '
            'corriger ou le retirer.',
      ),
      HelpEntry(
        'Comment donner une fiche au médecin ?',
        'Dossier > « Fiche pour le médecin », ou le même bouton dans un RDV : '
            'une page à montrer ou à partager en PDF. Elle ne reprend que ce '
            'que vous avez noté. Relisez-la avant de l’envoyer.',
      ),
      HelpEntry(
        'Où vont mes photos et vidéos ?',
        'Dossier > Preuves. Elles sont datées et rattachées à un RDV, et ne '
            'vont pas dans la galerie du téléphone.',
      ),
    ],
  ),
  (
    'Koko, l’assistant',
    Icons.face_outlined,
    [
      HelpEntry(
        'Koko me gêne, comment le déplacer ?',
        'Faites-le glisser du doigt. Posé sur une carte (journal, vaccins, '
            'garde…), il vous explique ce qu’il y a dessous.',
      ),
      HelpEntry(
        'Comment le ranger ou le faire revenir ?',
        'Appui long sur Koko : il se range au bord de l’écran. Touchez la '
            'languette pour le faire revenir.',
      ),
      HelpEntry(
        'Comment le rendre plus ou moins bavard ?',
        'Réglages > Rappels et assistant : Masqué, Discret, Normal ou Très '
            'présent. Vous pouvez aussi changer son prénom et son ton.',
      ),
      HelpEntry(
        'D’où viennent ses conseils sur bébé ?',
        'Uniquement de sources officielles françaises, citées à chaque fois '
            '(sante.fr, service-public.gouv.fr, ministère de la Santé, '
            'ANSM, Anses). Koko ne fait jamais de diagnostic : en cas de doute, '
            'appelez le pédiatre ou le 15.',
      ),
      HelpEntry(
        'Koko peut-il me donner une dose ou un avis médical ?',
        'Non, même si on insiste. Il vous aide à noter ce qui sera utile au '
            'pédiatre et à préparer la question. S’il repère une urgence dans '
            'votre message, il affiche tout de suite le numéro à appeler.',
      ),
    ],
  ),
  (
    'Famille, widgets et rappels',
    Icons.family_restroom,
    [
      HelpEntry(
        'Comment inviter l’autre parent, la nounou ou mamie ?',
        'Touchez la pastille à votre nom en haut de l’accueil (Famille et '
            'invitations) : un code d’invitation à usage unique. La nounou '
            'ou mamie n’a pas accès au dossier médical.',
      ),
      HelpEntry(
        'Comment ajouter un widget sur Android ?',
        'Réglages > Rappels et assistant > « Widgets écran d’accueil » : '
            'trois widgets au choix, dont un bouton Consulter.',
      ),
      HelpEntry(
        'Comment utiliser Kokoon sur une montre ?',
        'Sur une montre Android (Wear OS), installez l’appli Kokoon de la '
            'montre. Repas, dodo et change notés au poignet arrivent dans le '
            'journal. Ajoutez la tuile Kokoon et un raccourci sur le cadran.',
      ),
      HelpEntry(
        'Quels rappels l’appli envoie-t-elle ?',
        'Partir du travail pour la crèche, prises de traitement, RDV la '
            'veille à 20 h et 1 h avant. À régler dans Réglages.',
      ),
      HelpEntry(
        'Comment l’installer sur iPhone ?',
        'Ouvrez kokoon-bebe.web.app dans Safari, bouton Partager, puis « Sur '
            'l’écran d’accueil ».',
      ),
    ],
  ),
];

/// Ouvre l'aide (questions-réponses + mode apprentissage).
Future<void> openHelp(BuildContext context) {
  Haptics.tap(context);
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const HelpScreen()));
}

/// Lance une leçon « montrez-moi » : retour à l'accueil, puis le doigt
/// montre chaque bouton. Les leçons d'enregistrement se jouent dans la démo.
Future<void> startLesson(BuildContext context, Lesson lesson) async {
  final nav = KokoNav.of(context);
  if (nav == null) return;
  Haptics.tap(context);
  if (lesson.inDemo && !nav.demo) {
    await openDemo(context, lesson: lesson);
    return;
  }
  nav.navigatorKey.currentState?.popUntil((r) => r.isFirst);
  nav.tourRequest.value; // (la visite reste séparée)
  nav.goHome.value++;
  nav.lesson.value = lesson;
}

/// Lance la visite guidée pas à pas dans l'appli.
void startTour(BuildContext context) {
  final nav = KokoNav.of(context);
  if (nav == null) return;
  Haptics.tap(context);
  nav.navigatorKey.currentState?.popUntil((r) => r.isFirst);
  nav.tourRequest.value++;
}

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String _q = '';

  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[àâ]'), 'a')
      .replaceAll(RegExp('[îï]'), 'i')
      .replaceAll(RegExp('[ôö]'), 'o')
      .replaceAll(RegExp('[ùûü]'), 'u')
      .replaceAll('ç', 'c');

  bool _match(HelpEntry e) {
    if (_q.trim().isEmpty) return true;
    final hay = _plain('${e.question} ${e.answer}');
    return _plain(_q)
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 1)
        .every(hay.contains);
  }

  @override
  Widget build(BuildContext context) {
    final p = SessionScope.of(context).prefs;
    final searching = _q.trim().isNotEmpty;
    final sections = [
      for (final (title, icon, entries) in helpSections)
        (title, icon, entries.where(_match).toList()),
    ].where((s) => s.$3.isNotEmpty).toList();
    return KScaffold(
      appBar: AppBar(title: const Text('Aide et apprentissage')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Material(
            color: KColors.hero,
            borderRadius: BorderRadius.circular(KColors.radius),
            child: InkWell(
              borderRadius: BorderRadius.circular(KColors.radius),
              onTap: () => startTour(context),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    KokoAvatar(size: 48, animate: p.animations),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Visite guidée pas à pas',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Koko vous montre l’appli en 8 étapes, onglet par onglet.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.play_circle_fill, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Rechercher : tétée, vaccin, widget, garde…',
              filled: true,
              fillColor: KColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(KColors.radius * 0.75),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
          const SizedBox(height: 12),
          if (!searching) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Row(
                children: [
                  Icon(Icons.touch_app, size: 20, color: KColors.sageDark),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Montrez-moi où appuyer',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: KColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
              child: Text(
                'Choisissez qui vous montre où appuyer :',
                style: TextStyle(color: KColors.muted),
              ),
            ),
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final ptr in CoachPointer.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _PointerChoice(
                        pointer: ptr,
                        selected: p.coachPointer == ptr.index,
                        onTap: () {
                          Haptics.tap(context);
                          setState(() => p.coachPointer = ptr.index);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final l in lessons)
                    ListTile(
                      leading: Icon(l.icon, color: KColors.accent),
                      title: Text(
                        l.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        l.inDemo
                            ? '${l.steps.length} étapes · dans la démo, rien n’est créé chez vous'
                            : '${l.steps.length} étapes, sur vos vraies pages',
                      ),
                      trailing: const Icon(Icons.play_arrow_rounded),
                      onTap: () => startLesson(context, l),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 12),
          if (sections.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Rien trouvé. Essayez un autre mot, ou demandez à '
                '${p.kokoName} depuis l’accueil (« Demander »).',
                textAlign: TextAlign.center,
                style: TextStyle(color: KColors.muted),
              ),
            ),
          for (final (title, icon, entries) in sections) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: KColors.sageDark),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: KColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  for (final e in entries)
                    ExpansionTile(
                      key: ValueKey('${e.question}$searching'),
                      initiallyExpanded: searching && entries.length <= 3,
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: Text(
                        e.question,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      expandedAlignment: Alignment.centerLeft,
                      children: [Text(e.answer)],
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Vignette d'un pointeur à choisir.
class _PointerChoice extends StatelessWidget {
  const _PointerChoice({
    required this.pointer,
    required this.selected,
    required this.onTap,
  });
  final CoachPointer pointer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: pointer.label,
    child: Material(
      color: selected ? KColors.soft : KColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KColors.radius * 0.75),
        side: BorderSide(
          color: selected ? KColors.accent : KColors.line,
          width: selected ? 2.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(KColors.radius * 0.75),
        onTap: onTap,
        child: SizedBox(
          width: 84,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PointerGraphic(pointer: pointer, scale: 0.6),
              Text(
                pointer.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
