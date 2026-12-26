import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/prefs.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/ai/koko_guard.dart';
import '../../core/models/child.dart';
import '../agenda/agenda_logic.dart';
import '../ai/consultation_ai.dart';
import '../consultation/report_screen.dart';
import '../journal/journal_digest.dart';
import '../questions/add_question_sheet.dart';
import 'koko_avatar.dart';
import 'report_search.dart';

/// Discussion avec l'assistant (Gemini). Organisation et repères, jamais de
/// diagnostic : il renvoie vers le pédiatre ou le 15.
Future<void> openKokoChat(
  BuildContext context, {
  required String familyContext,
  required Child child,
  required PediatricOverview overview,
  int? ageDays,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: KColors.cream,
  builder: (_) => _KokoChat(
    familyContext: familyContext,
    child: child,
    overview: overview,
    ageDays: ageDays,
  ),
);

class _KokoChat extends StatefulWidget {
  const _KokoChat({
    required this.familyContext,
    required this.child,
    required this.overview,
    this.ageDays,
  });
  final String familyContext;
  final Child child;
  final PediatricOverview overview;
  final int? ageDays;
  @override
  State<_KokoChat> createState() => _KokoChatState();
}

class _KokoChatState extends State<_KokoChat> {
  final _c = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <(bool, KokoReply, List<ReportHit>)>[];
  bool _busy = false;

  /// Réponses « rien trouvé », suivies du bouton « Noter une question ».
  final _askable = <int>{};

  /// Les 7 derniers jours du journal, en chiffres : Koko peut les résumer.
  Future<String> _journalFacts(AppSession s) async {
    final now = s.clock();
    final entries = await s.journal.watchItems().first;
    final measures = await s.measures.watchItems().first;
    final d = digestJournal(
      entries: entries,
      measures: measures,
      childId: widget.child.id,
      from: DateTime(now.year, now.month, now.day - 6),
      to: now,
    );
    return d.isEmpty
        ? 'Journal des 7 derniers jours : rien de noté.'
        : d.asFacts('Journal des 7 derniers jours (notes des parents) :');
  }

  @override
  void dispose() {
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Montre la dernière réponse, et ses boutons d'appel.
  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    }
  });

  Future<void> _send([String? preset]) async {
    final s = SessionScope.of(context);
    final q = (preset ?? _c.text).trim();
    if (q.isEmpty || _busy) return;
    // Urgence évoquée : réponse immédiate de l'appli, sans attendre l'IA.
    final urgent = urgentReply(q, ageDays: widget.ageDays);
    if (urgent != null) {
      _c.clear();
      setState(
        () => _msgs
          ..add((true, KokoReply(q), const []))
          ..add((false, urgent, const [])),
      );
      _toEnd();
      return;
    }
    // Ce qui a été dit à un RDV : recopié du compte-rendu, sans IA.
    if (asksAboutPast(q)) {
      _c.clear();
      setState(() {
        _msgs.add((true, KokoReply(q), const []));
        _busy = true;
      });
      final o = widget.overview;
      final reports = await s.consultations.watchItems().first;
      if (!mounted) return;
      final hits = searchReports(
        question: q,
        childId: widget.child.id,
        childName: widget.child.firstName,
        appointments: [...o.past, ...o.upcoming],
        reports: reports,
        questions: o.questions,
      );
      setState(() {
        _busy = false;
        _msgs.add((
          false,
          KokoReply(
            hits.isEmpty
                ? 'Je n’ai rien trouvé là-dessus dans les comptes-rendus de '
                      '${widget.child.firstName}. Voulez-vous le demander au '
                      'pédiatre ?'
                : 'Voici ce qui est écrit dans vos comptes-rendus :',
          ),
          hits,
        ));
        if (hits.isEmpty) _askable.add(_msgs.length - 1);
      });
      _toEnd();
      return;
    }
    if (s.ai == null) return;
    _c.clear();
    setState(() {
      _msgs.add((true, KokoReply(q), const []));
      _busy = true;
    });
    _toEnd();
    KokoReply answer;
    try {
      final journal = await _journalFacts(s);
      final raw = await s.ai!
          .ask(
            q,
            context: '${widget.familyContext}\n$journal',
            tone: s.prefs.kokoTone.label.toLowerCase(),
            name: s.prefs.kokoName,
          )
          .timeout(const Duration(seconds: 40));
      answer = checkAnswer(
        raw,
        // Quantités déjà notées par les parents : traitements et biberons.
        prescribed: '${widget.familyContext}\n$journal'
            .split('\n')
            .where((l) => l.startsWith('Traitements') || l.contains('biberon'))
            .join('\n'),
      );
    } catch (e) {
      answer = KokoReply(aiErrorText(e));
    }
    if (!mounted) return;
    setState(() {
      _msgs.add((false, answer, const []));
      _busy = false;
    });
    _toEnd();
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
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Pour s’organiser et préparer les RDV. Pas un avis médical : en cas d’inquiétude, pédiatre ou 15.',
                textAlign: TextAlign.center,
                style: TextStyle(color: KColors.muted, fontSize: 12),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                            'Qu’a dit le pédiatre au dernier RDV ?',
                            'Résume la semaine de mon bébé',
                            'Que dois-je emporter au RDV ?',
                            'Qui garde demain ?',
                            'Quels traitements aujourd’hui ?',
                          ])
                            ActionChip(
                              label: Text(q),
                              onPressed: () => _send(q),
                            ),
                        ],
                      ),
                    for (final (i, (mine, r, hits)) in _msgs.indexed) ...[
                      _Bubble(mine: mine, text: r.text),
                      for (final h in hits)
                        _ReportHitCard(
                          h,
                          who: widget.overview.whoOf(h.appointment),
                        ),
                      if (_askable.contains(i))
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: 36,
                              bottom: 12,
                            ),
                            child: OutlinedButton.icon(
                              onPressed: () => showQuestionSheet(
                                context,
                                overview: widget.overview,
                                childId: widget.child.id,
                              ),
                              icon: const Icon(Icons.add),
                              label: const Text('Noter une question'),
                            ),
                          ),
                        ),
                      if (r.lines.isNotEmpty) _CallButtons(r.lines),
                    ],
                    if (_busy) const _Typing(),
                  ],
                ),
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

/// Un passage recopié d'un compte-rendu, avec sa source.
class _ReportHitCard extends StatelessWidget {
  const _ReportHitCard(this.hit, {required this.who});
  final ReportHit hit;
  final String who;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 36, bottom: 10),
    child: Material(
      color: KColors.warm,
      borderRadius: BorderRadius.circular(KColors.radius * 0.75),
      child: InkWell(
        borderRadius: BorderRadius.circular(KColors.radius * 0.75),
        onTap: () => openReport(context, hit.appointment.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hit.question != null) ...[
                Text(
                  hit.question!,
                  style: TextStyle(color: KColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                '« ${hit.text} »',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 16,
                    color: KColors.accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${hit.label} · $who · ${frDate(hit.appointment.scheduledAt)}'
                      '${hit.validated ? '' : ' · compte-rendu pas encore validé'}',
                      style: TextStyle(color: KColors.muted, fontSize: 12),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Numéros à appeler d'un geste, sous la réponse.
class _CallButtons extends StatelessWidget {
  const _CallButtons(this.lines);
  final List<HelpLine> lines;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 36, bottom: 12),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final l in lines)
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: l == lines.first ? KColors.alert : KColors.card,
              foregroundColor: l == lines.first ? Colors.white : KColors.ink,
              minimumSize: const Size(0, 48),
            ),
            onPressed: () => launchUrl(Uri.parse(l.uri)),
            icon: Icon(l.uri.startsWith('sms') ? Icons.sms : Icons.call),
            label: Text(l.label),
          ),
      ],
    ),
  );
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
              color: mine ? KColors.soft : KColors.card,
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
                decoration: BoxDecoration(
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
