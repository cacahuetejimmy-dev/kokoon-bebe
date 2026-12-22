import 'package:material_ui/material_ui.dart';

import '../../app/prefs.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../ai/consultation_ai.dart';
import 'koko_avatar.dart';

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
      answer = await s.ai!
          .ask(
            q,
            context: widget.familyContext,
            tone: s.prefs.kokoTone.label.toLowerCase(),
            name: s.prefs.kokoName,
          )
          .timeout(const Duration(seconds: 40));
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
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const KokoAvatar(size: 44),
                const SizedBox(width: 8),
                Text(
                  'Demander à ${p.kokoName}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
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
                  _Bubble(
                    mine: false,
                    text:
                        'Bonjour ! Je suis ${p.kokoName}. Je connais le dossier, les RDV, les traitements et la garde. Que puis-je faire pour vous ?',
                  ),
                  if (_msgs.isEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final q in [
                          'Quelles questions poser au prochain RDV ?',
                          'Résume la semaine de mon bébé',
                          'Que dois-je emporter au RDV ?',
                          'Qui garde demain ?',
                          'Quels traitements aujourd’hui ?',
                        ])
                          ActionChip(label: Text(q), onPressed: () => _send(q)),
                      ],
                    ),
                  for (final (mine, text) in _msgs)
                    _Bubble(mine: mine, text: text),
                  if (_busy) const _Typing(),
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

class _Bubble extends StatelessWidget {
  const _Bubble({required this.mine, required this.text});
  final bool mine;
  final String text;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutBack,
    builder: (_, v, child) => Opacity(
      opacity: v.clamp(0.0, 1.0),
      child: Transform.translate(offset: Offset(0, (1 - v) * 12), child: child),
    ),
    child: Row(
      mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!mine) ...[
          const KokoAvatar(size: 30, animate: false),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(maxWidth: 300),
            decoration: BoxDecoration(
              color: mine ? KColors.soft : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(mine ? 16 : 4),
                bottomRight: Radius.circular(mine ? 4 : 16),
              ),
            ),
            child: Text(text, style: const TextStyle(height: 1.35)),
          ),
        ),
      ],
    ),
  );
}

/// Koko « écrit »… : trois points qui sautillent.
class _Typing extends StatefulWidget {
  const _Typing();
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const KokoAvatar(size: 30, animate: false),
      const SizedBox(width: 8),
      AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Row(
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: 8,
                height: 8,
                transform: Matrix4.translationValues(
                  0,
                  -4 *
                      (((_c.value * 3 - i) % 3) < 1
                          ? 1 - ((_c.value * 3 - i) % 3 - 0.5).abs() * 2
                          : 0),
                  0,
                ),
                decoration: const BoxDecoration(
                  color: KColors.muted,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
