import 'package:material_ui/material_ui.dart';

import '../../app/prefs.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../ai/consultation_ai.dart';

/// Discussion avec l'assistant (Gemini). Organisation et repères, jamais de
/// diagnostic : il renvoie vers le pédiatre ou le 15.
Future<void> openKokoChat(
  BuildContext context, {
  required String familyContext,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: KColors.cream,
  builder: (_) => _KokoChat(familyContext: familyContext),
);

class _KokoChat extends StatefulWidget {
  const _KokoChat({required this.familyContext});
  final String familyContext;
  @override
  State<_KokoChat> createState() => _KokoChatState();
}

class _KokoChatState extends State<_KokoChat> {
  final _c = TextEditingController();
  final _msgs = <(bool, String)>[];
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final s = SessionScope.of(context);
    final q = (preset ?? _c.text).trim();
    if (q.isEmpty || _busy || s.ai == null) return;
    _c.clear();
    setState(() {
      _msgs.add((true, q));
      _busy = true;
    });
    String answer;
    try {
      answer = await s.ai!.ask(
        q,
        context: widget.familyContext,
        tone: s.prefs.kokoTone.label.toLowerCase(),
        name: s.prefs.kokoName,
      );
    } catch (e) {
      answer = aiErrorText(e);
    }
    if (!mounted) return;
    setState(() {
      _msgs.add((false, answer));
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = SessionScope.of(context).prefs;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Text(
              'Demander à ${p.kokoName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Pour s’organiser et préparer les RDV. Pas un avis médical : en cas d’inquiétude, pédiatre ou 15.',
                textAlign: TextAlign.center,
                style: TextStyle(color: KColors.muted, fontSize: 12),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_msgs.isEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final q in [
                          'Quelles questions poser au prochain RDV ?',
                          'Résume la semaine de mon bébé',
                          'Que dois-je emporter au RDV ?',
                        ])
                          ActionChip(label: Text(q), onPressed: () => _send(q)),
                      ],
                    ),
                  for (final (mine, text) in _msgs)
                    Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 320),
                        decoration: BoxDecoration(
                          color: mine ? KColors.soft : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(text),
                      ),
                    ),
                  if (_busy) const LinearProgressIndicator(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _c,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Votre question',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                    tooltip: 'Envoyer',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
