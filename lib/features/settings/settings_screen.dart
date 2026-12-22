import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/person_pill.dart';
import '../../app/prefs.dart';
import '../../demo/demo_session.dart';
import '../../app/session.dart';
import '../../app/theme.dart';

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
                Tab(text: 'Assistant'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const SectionLabel('Couleur'),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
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
                  const SectionLabel('Taille du texte'),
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
                  const SizedBox(height: 12),
                  const Text(
                    'Ces réglages ne changent que votre téléphone.',
                    style: TextStyle(color: KColors.muted),
                  ),
                  const SizedBox(height: 24),
                  const SectionLabel('Découvrir'),
                  Card(
                    child: ListTile(
                      leading: const Icon(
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
                ],
              ),
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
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
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Afficher l’assistant sur l’accueil'),
          value: p.kokoOnHome,
          onChanged: (v) => p.kokoOnHome = v,
        ),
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
        const Text(
          'L’assistant aide à s’organiser (questions, prises, mesures). '
          'Il ne donne jamais d’avis médical.',
          style: TextStyle(color: KColors.muted),
        ),
      ],
    );
  }
}

/// Ouvre l'app remplie d'exemples, par-dessus la vraie.
Future<void> openDemo(BuildContext context) async {
  final nav = Navigator.of(context, rootNavigator: true);
  final demo = await createDemoSession();
  await nav.push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => DemoHost(first: demo, onExit: nav.pop),
    ),
  );
}

/// Tient la démo et permet de passer de Maman à Papa ou à la nounou, sur les
/// mêmes données partagées.
class DemoHost extends StatefulWidget {
  const DemoHost({super.key, required this.first, required this.onExit});
  final AppSession first;
  final VoidCallback onExit;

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
    ),
  );
}
