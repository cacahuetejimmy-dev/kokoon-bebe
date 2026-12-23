import 'package:material_ui/material_ui.dart';

import '../coach/coach.dart';
import '../help/help_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app.dart';
import '../../app/haptics.dart';
import '../../app/person_pill.dart';
import '../../app/prefs.dart';
import '../../demo/demo_session.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../dossier/child_sheet.dart';
import '../reminders/reminder_service.dart';
import '../widgets/home_widget_sync.dart';

import 'package:home_widget/home_widget.dart';

import '../welcome/welcome.dart';
import '../../app/koko_snack.dart';

/// Réglages de la personne : couleur, taille du texte, menu, assistant.
/// Chaque parent a les siens, sur son téléphone.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = SessionScope.of(context).prefs;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Réglages'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Apparence'),
                Tab(text: 'Menu'),
                Tab(text: 'Rappels et assistant'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _LookPreview(prefs: p),
                  const SizedBox(height: 18),
                  const SectionLabel('Ambiance'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final e in [
                        ...palettes.entries.map((e) => (e.key, e.value.label)),
                        ('auto', 'Auto (jour/nuit)'),
                      ])
                        ChoiceChip(
                          avatar: _Swatch(
                            palette:
                                palettes[e.$1 == 'auto' ? 'sombre' : e.$1]!,
                            half: e.$1 == 'auto',
                          ),
                          label: Text(e.$2),
                          selected: p.palette == e.$1,
                          onSelected: (_) => p.palette = e.$1,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const SectionLabel('Couleur principale'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ChoiceChip(
                        label: const Text('Selon l’ambiance'),
                        selected: p.accent < 0,
                        onSelected: (_) => p.accent = -1,
                      ),
                      for (final (i, (label, color)) in accentChoices.indexed)
                        ChoiceChip(
                          avatar: CircleAvatar(
                            backgroundColor: color,
                            radius: 9,
                          ),
                          label: Text(label),
                          selected: p.accent == i,
                          onSelected: (_) => p.accent = i,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const SectionLabel('Police'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ChoiceChip(
                        label: const Text('Selon l’ambiance'),
                        selected: p.font < 0,
                        onSelected: (_) => p.font = -1,
                      ),
                      for (final f in KFont.values)
                        ChoiceChip(
                          label: Text(
                            f.label,
                            style: TextStyle(fontFamily: f.family),
                          ),
                          selected: p.font == f.index,
                          onSelected: (_) => p.font = f.index,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const SectionLabel('Taille du texte'),
                  const SizedBox(height: 8),
                  SegmentedButton<double>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 1.0, label: Text('Normale')),
                      ButtonSegment(value: 1.15, label: Text('Grande')),
                      ButtonSegment(value: 1.3, label: Text('Très grande')),
                    ],
                    selected: {p.textScale},
                    onSelectionChanged: (v) => p.textScale = v.first,
                  ),
                  const SizedBox(height: 18),
                  const SectionLabel('Formes'),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Arrondies')),
                      ButtonSegment(value: true, label: Text('Nettes')),
                    ],
                    selected: {p.sharpCorners},
                    onSelectionChanged: (v) => p.sharpCorners = v.first,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Cartes en relief'),
                    subtitle: const Text('Ombre douce sous chaque carte'),
                    value: p.depth,
                    onChanged: (v) => p.depth = v,
                  ),
                  const SizedBox(height: 8),
                  const SectionLabel('Vibrations'),
                  const SizedBox(height: 6),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Aucune')),
                      ButtonSegment(value: 1, label: Text('Légères')),
                      ButtonSegment(value: 2, label: Text('Marquées')),
                    ],
                    selected: {p.haptics},
                    onSelectionChanged: (v) {
                      p.haptics = v.first;
                      Haptics.success(context);
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Text(
                      'Le téléphone vibre quand une action est validée : '
                      'prise cochée, repas noté, RDV terminé…',
                      style: TextStyle(color: KColors.muted, fontSize: 12),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Animations'),
                    subtitle: const Text(
                      'Koko qui bouge, confettis, transitions',
                    ),
                    value: p.animations,
                    onChanged: (v) => p.animations = v,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Ces réglages ne changent que votre téléphone.',
                          style: TextStyle(color: KColors.muted),
                        ),
                      ),
                      TextButton(
                        onPressed: p.resetLook,
                        child: const Text('Par défaut'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const SectionLabel('Découvrir'),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.school_outlined,
                        color: KColors.sageDark,
                      ),
                      title: const Text('Visite guidée pas à pas'),
                      subtitle: const Text(
                        'Koko vous montre l’appli en 8 étapes, sur vos vraies pages.',
                      ),
                      onTap: () => startTour(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.quiz_outlined,
                        color: KColors.sageDark,
                      ),
                      title: const Text('Aide : questions-réponses'),
                      subtitle: const Text(
                        'Comment faire ? Tétée, RDV, vaccins, garde, widgets…',
                      ),
                      onTap: () => openHelp(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.play_circle_outline,
                        color: KColors.sageDark,
                      ),
                      title: const Text('Essayer la version démo'),
                      subtitle: const Text(
                        'Lou et Emma, avec RDV, traitements, preuves, nounou… Vos vraies données ne bougent pas.',
                      ),
                      onTap: () => openDemo(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _IntroAtLaunchSwitch(),
                  const SizedBox(height: 10),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.sticky_note_2_outlined,
                        color: KColors.sageDark,
                      ),
                      title: const Text('Revoir la présentation'),
                      subtitle: const Text(
                        'Les questions des parents, en post-it animés.',
                      ),
                      onTap: () =>
                          Navigator.of(context, rootNavigator: true).push(
                            MaterialPageRoute<void>(
                              fullscreenDialog: true,
                              builder: (c) => Theme(
                                data: kokoonTheme(),
                                child: IntroView(
                                  onDone: () => Navigator.of(c).pop(),
                                ),
                              ),
                            ),
                          ),
                    ),
                  ),
                ],
              ),
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Accueil, Consulter et SOS restent toujours dans la barre du bas.',
                    style: TextStyle(color: KColors.muted),
                  ),
                  SwitchListTile(
                    title: const Text('Questions'),
                    value: p.showQuestions,
                    onChanged: (v) => p.showQuestions = v,
                  ),
                  SwitchListTile(
                    title: const Text('RDV et calendrier'),
                    subtitle: const Text(
                      'Toujours accessible depuis l’accueil',
                    ),
                    value: p.showAgenda,
                    onChanged: (v) => p.showAgenda = v,
                  ),
                  SwitchListTile(
                    title: const Text('Dossier'),
                    value: p.showDossier,
                    onChanged: (v) => p.showDossier = v,
                  ),
                  const SizedBox(height: 12),
                  const SectionLabel('Enfants'),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.child_care_outlined),
                    title: const Text('Ajouter un enfant'),
                    subtitle: const Text(
                      'Aussi possible depuis l’onglet Dossier',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showChildSheet(context),
                  ),
                ],
              ),
              _AssistantTab(prefs: p),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssistantTab extends StatefulWidget {
  const _AssistantTab({required this.prefs});
  final AppPrefs prefs;
  @override
  State<_AssistantTab> createState() => _AssistantTabState();
}

class _AssistantTabState extends State<_AssistantTab> {
  late final _name = TextEditingController(text: widget.prefs.kokoName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.prefs;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionLabel('Rappels sur ce téléphone'),
        if (!ReminderService.supported)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Les rappels sonnent sur l’appli Android. Sur iPhone (version '
              'web), ils restent affichés sur l’accueil.',
              style: TextStyle(color: KColors.muted),
            ),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Partir du travail'),
          subtitle: const Text(
            'Sonne comme une alarme, selon la garde et le délai choisi',
          ),
          value: p.remindLeave,
          onChanged: (v) => p.remindLeave = v,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Prises de traitement'),
          subtitle: const Text('Celles données par les parents'),
          value: p.remindDoses,
          onChanged: (v) => p.remindDoses = v,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Rendez-vous'),
          subtitle: const Text('La veille à 20 h et 1 h avant'),
          value: p.remindRdv,
          onChanged: (v) => p.remindRdv = v,
        ),
        if (ReminderService.supported)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final ok = await ReminderService.instance.test();
                messenger.showSnackBar(
                  KokoSnackBar(
                    content: Text(
                      ok
                          ? 'Notification d’essai dans 5 secondes.'
                          : 'Rappels indisponibles sur cet appareil.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Tester une notification'),
            ),
          ),
        if (HomeWidgetSync.supported) ...[
          const SizedBox(height: 16),
          const SectionLabel('Widgets écran d’accueil (3 au choix)'),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Text(
              'Garde du jour (qui dépose, qui récupère, heure de départ), '
              'prochain RDV et prises, sans ouvrir l’appli.',
              style: TextStyle(color: KColors.muted),
            ),
          ),
          for (final (cls, emoji, title, sub) in const [
            (
              'KokoonWidget',
              '🚼',
              'Aujourd’hui',
              'Garde, heure de départ, RDV, prises + bouton Consulter',
            ),
            (
              'KokoonQuickWidget',
              '🩺',
              'Raccourcis',
              'Consulter, Repas, Dodo, Change en un geste',
            ),
            (
              'KokoonBabyWidget',
              '👶',
              'Le mot de bébé',
              '« Ce soir, c’est Papa qui vient me chercher ! »',
            ),
          ])
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Text(emoji, style: const TextStyle(fontSize: 28)),
                title: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(sub),
                trailing: const Icon(Icons.add_to_home_screen),
                onTap: () async {
                  Haptics.tap(context);
                  final ok = await HomeWidget.isRequestPinWidgetSupported();
                  if (ok == true) {
                    await HomeWidget.requestPinWidget(
                      qualifiedAndroidName: 'fr.kokoonbebe.kokoon_bebe.$cls',
                    );
                  } else if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      KokoSnackBar(
                        content: Text(
                          'Appui long sur l’écran d’accueil > Widgets > Kokoon.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
        ],
        const Divider(height: 28),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Afficher l’assistant sur l’accueil'),
          value: p.kokoOnHome,
          onChanged: (v) => p.kokoOnHome = v,
        ),
        const SizedBox(height: 8),
        Text(
          'Présence sur les pages',
          style: TextStyle(fontWeight: FontWeight.w700, color: KColors.ink),
        ),
        const SizedBox(height: 6),
        SegmentedButton<KokoLevel>(
          showSelectedIcon: false,
          segments: [
            for (final l in KokoLevel.values)
              ButtonSegment(
                value: l,
                label: Text(l.label, style: const TextStyle(fontSize: 12)),
              ),
          ],
          selected: {p.kokoLevel},
          onSelectionChanged: (v) => p.kokoLevel = v.first,
        ),
        const SizedBox(height: 6),
        Text(p.kokoLevel.help, style: TextStyle(color: KColors.muted)),
        const SizedBox(height: 8),
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Son prénom'),
          onChanged: (v) => p.kokoName = v,
        ),
        const SizedBox(height: 16),
        const SectionLabel('Ton'),
        SegmentedButton<KokoTone>(
          showSelectedIcon: false,
          segments: [
            for (final t in KokoTone.values)
              ButtonSegment(value: t, label: Text(t.label)),
          ],
          selected: {p.kokoTone},
          onSelectionChanged: (v) => p.kokoTone = v.first,
        ),
        const SizedBox(height: 16),
        Text(
          'L’assistant aide à s’organiser (questions, prises, mesures). '
          'Il ne donne jamais d’avis médical.',
          style: TextStyle(color: KColors.muted),
        ),
      ],
    );
  }
}

/// Ouvre l'app remplie d'exemples, par-dessus la vraie.
Future<void> openDemo(BuildContext context, {Lesson? lesson}) async {
  final nav = Navigator.of(context, rootNavigator: true);
  final demo = await createDemoSession();
  await nav.push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => DemoHost(first: demo, onExit: nav.pop, lesson: lesson),
    ),
  );
}

/// Tient la démo et permet de passer de Maman à Papa ou à la nounou, sur les
/// mêmes données partagées.
class DemoHost extends StatefulWidget {
  const DemoHost({super.key, required this.first, this.onExit, this.lesson});
  final AppSession first;
  final VoidCallback? onExit;
  final Lesson? lesson;

  @override
  State<DemoHost> createState() => _DemoHostState();
}

class _DemoHostState extends State<DemoHost> {
  late AppSession _s = widget.first;

  Future<void> _switch(String uid) async {
    final next = await demoSessionAs(widget.first, uid);
    if (mounted) setState(() => _s = next);
  }

  @override
  Widget build(BuildContext context) => PersonSwitch(
    onSwitch: _switch,
    child: KokoonApp(
      key: ValueKey(_s.me.uid),
      session: _s,
      onExitDemo: widget.onExit,
      lesson: _s == widget.first ? widget.lesson : null,
    ),
  );
}

/// Pastille d'ambiance (moitié sombre pour « Auto »).
class _Swatch extends StatelessWidget {
  const _Swatch({required this.palette, this.half = false});
  final KPalette palette;
  final bool half;
  @override
  Widget build(BuildContext context) => Container(
    width: 18,
    height: 18,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: KColors.line),
      gradient: LinearGradient(
        colors: half
            ? [palettes['pro']!.bg, palettes['pro']!.bg, palette.bg, palette.bg]
            : [
                palette.bg,
                palette.bg,
                palette.defaultAccent,
                palette.defaultAccent,
              ],
        stops: const [0, 0.5, 0.5, 1],
      ),
    ),
  );
}

/// Aperçu en direct de l'apparence choisie.
class _LookPreview extends StatelessWidget {
  const _LookPreview({required this.prefs});
  final AppPrefs prefs;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KColors.sand,
        borderRadius: BorderRadius.circular(prefs.sharpCorners ? 10 : 20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Aperçu', style: TextStyle(color: KColors.muted, fontSize: 12)),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: KColors.accent,
                      borderRadius: BorderRadius.circular(
                        prefs.sharpCorners ? 8 : 14,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const KokoonLogo(size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pédiatre · samedi 10 h',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '4 questions prêtes',
                          style: TextStyle(color: KColors.sageDark),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(onPressed: () {}, child: const Text('Démarrer')),
        ],
      ),
    );
  }
}

/// Présentation à chaque ouverture (réglage du téléphone).
class _IntroAtLaunchSwitch extends StatefulWidget {
  const _IntroAtLaunchSwitch();
  @override
  State<_IntroAtLaunchSwitch> createState() => _IntroAtLaunchSwitchState();
}

class _IntroAtLaunchSwitchState extends State<_IntroAtLaunchSwitch> {
  SharedPreferences? _p;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _p = p);
    });
  }

  @override
  Widget build(BuildContext context) => Card(
    child: SwitchListTile(
      title: const Text('Présentation à chaque ouverture'),
      subtitle: const Text('Un toucher sur l’écran la passe.'),
      value: _p?.getBool(introAtLaunchKey) ?? true,
      onChanged: _p == null
          ? null
          : (v) {
              _p!.setBool(introAtLaunchKey, v);
              setState(() {});
            },
    ),
  );
}
