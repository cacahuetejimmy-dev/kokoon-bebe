import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/haptics.dart';
import '../../app/koko_snack.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/ai/demo_ai.dart';
import '../../core/ai/dictation.dart';
import '../../core/ai/koko_guard.dart';
import '../../core/media/sound_recorder.dart';
import '../../core/models/child.dart';
import '../../core/models/journal.dart';
import '../ai/consultation_ai.dart' show aiErrorText;
import '../koko/koko_avatar.dart';
import '../treatments/treatments_screen.dart';
import 'dictation_save.dart';

/// Trois présentations proposées ; une seule sera gardée.
enum DictationStyle { discussion, immersive, inline }

const _styleName = String.fromEnvironment('DICTEE', defaultValue: 'discussion');
final dictationStyle = DictationStyle.values.firstWhere(
  // En démo web, ?dictee=inline permet de comparer les trois.
  (s) =>
      s.name ==
      (const bool.fromEnvironment('DEMO')
          ? Uri.base.queryParameters['dictee'] ?? _styleName
          : _styleName),
  orElse: () => DictationStyle.discussion,
);

/// Ouvre la dictée (feuille ou plein écran). La version « sur place »
/// s'affiche directement dans la carte du journal.
Future<void> openDictation(BuildContext context, String childId) =>
    dictationStyle == DictationStyle.immersive
    ? Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => DictationScreen(childId: childId),
        ),
      )
    : showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: KColors.cream,
        builder: (c) => DictationPanel(
          childId: childId,
          style: DictationStyle.discussion,
          onClose: () => Navigator.of(c).pop(),
        ),
      );

/// Dictée en plein écran. Koko y est déjà : le Koko flottant s'efface.
class DictationScreen extends StatelessWidget {
  const DictationScreen({super.key, required this.childId});
  final String childId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dicter à Koko')),
    body: SafeArea(
      child: DictationPanel(
        childId: childId,
        style: DictationStyle.immersive,
        onClose: () => Navigator.of(context).pop(),
      ),
    ),
  );
}

enum _Phase { listening, thinking, review, failed }

/// Écoute, montre ce qui a été compris, et n'enregistre qu'après validation.
class DictationPanel extends StatefulWidget {
  const DictationPanel({
    super.key,
    required this.childId,
    required this.style,
    required this.onClose,
  });
  final String childId;
  final DictationStyle style;
  final VoidCallback onClose;

  @override
  State<DictationPanel> createState() => _DictationPanelState();
}

class _DictationPanelState extends State<DictationPanel> {
  static const _maxSeconds = 60;
  _Phase _phase = _Phase.listening;
  SoundRecorder? _rec;
  StreamSubscription<double>? _levels;
  Timer? _tick;
  int _seconds = 0;
  double _level = 0.35;
  Uint8List? _audio;
  String _mime = 'audio/mp4';
  String? _error;
  Dictation? _result;
  KokoReply? _urgent;
  List<DictatedItem> _items = const [];
  final _off = <int>{};
  late String _childId = widget.childId;
  bool _started = false;
  bool _stopping = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _listen();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _levels?.cancel();
    final r = _rec;
    if (r != null) r.cancel().whenComplete(r.dispose).ignore();
    super.dispose();
  }

  bool get _demo => SessionScope.of(context).ai is DemoAi;

  Future<void> _listen() async {
    _stopping = false;
    _audio = null;
    _seconds = 0;
    _phase = _Phase.listening;
    if (!_demo) {
      final r = _rec ??= SoundRecorder();
      try {
        final ok = await r.start();
        if (!mounted) return;
        if (!ok) {
          _fail(
            'Le micro est refusé. Autorisez-le pour Kokoon Bébé dans les réglages du téléphone.',
          );
          return;
        }
        _mime = r.mime;
        await _levels?.cancel();
        _levels = r.levels().listen((v) {
          if (mounted) setState(() => _level = v);
        });
      } catch (_) {
        if (mounted) _fail('Le micro n’a pas pu démarrer. Réessayez.');
        return;
      }
    }
    _tick?.cancel();
    var beats = 0;
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      beats++;
      setState(() {
        _seconds = beats ~/ 4;
        if (_demo) _level = 0.35 + 0.6 * math.sin(beats * 1.3).abs();
      });
      if (_seconds >= _maxSeconds) _stop();
    });
    if (mounted) setState(() {});
  }

  void _fail(String text) => setState(() {
    _tick?.cancel();
    _phase = _Phase.failed;
    _error = text;
  });

  Future<void> _stop() async {
    if (_stopping || _phase != _Phase.listening) return;
    _stopping = true;
    Haptics.tap(context);
    _tick?.cancel();
    final demo = _demo;
    setState(() => _phase = _Phase.thinking);
    try {
      _audio = demo ? Uint8List(1) : await _rec?.stop();
    } catch (_) {
      _audio = null;
    }
    await _levels?.cancel();
    if (!mounted) return;
    if (_audio == null || _audio!.isEmpty) {
      _fail('Je n’ai rien entendu. Réessayez, plus près du téléphone.');
      return;
    }
    await _understand();
  }

  Future<void> _understand() async {
    final s = SessionScope.of(context);
    setState(() => _phase = _Phase.thinking);
    try {
      final now = s.clock();
      final d = await s.ai!
          .hearJournal(audio: _audio!, mime: _mime, now: now)
          .timeout(const Duration(seconds: 45));
      final kids = await s.children.watchItems().first;
      if (!mounted) return;
      final kid = kids.where((c) => c.id == _childId).firstOrNull;
      setState(() {
        _result = d;
        _items = d.items;
        _off.clear();
        // Une urgence dite à voix haute passe avant tout le reste.
        _urgent = urgentReply(
          d.heard,
          ageDays: kid == null ? null : now.difference(kid.birthDate).inDays,
        );
        _phase = _Phase.review;
      });
    } catch (e) {
      if (mounted) _fail(aiErrorText(e));
    }
  }

  Future<void> _save() async {
    final s = SessionScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final chosen = [
      for (final (i, x) in _items.indexed)
        if (!_off.contains(i) && x.canSave) x,
    ];
    final existing = await s.journal.watchItems().first;
    if (!mounted) return;
    final r = saveDictation(
      s,
      childId: _childId,
      items: chosen,
      existing: existing,
    );
    Haptics.success(context);
    final hot = chosen.any((i) => (i.celsius ?? 0) >= 38);
    final parts = [
      if (r.journal > 0)
        '${r.journal} ligne${r.journal > 1 ? 's' : ''} dans le journal',
      if (r.questions > 0)
        '${r.questions} question${r.questions > 1 ? 's' : ''} pour le pédiatre',
      if (r.skipped > 0) 'dodo déjà en cours, non répété',
    ];
    messenger.showSnackBar(
      KokoSnackBar(
        duration: Duration(seconds: hot ? 8 : 4),
        content: Text(
          'C’est noté : ${parts.join(', ')}.'
          '${hot ? '\nAvant 3 mois, une fièvre se signale toujours au pédiatre, ou au 15 s’il est injoignable.' : ''}',
        ),
      ),
    );
    widget.onClose();
  }

  Future<void> _pickTime(int i) async {
    final now = SessionScope.of(context).clock();
    final x = _items[i];
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(x.start),
      helpText: 'Heure',
    );
    if (t == null || !mounted) return;
    var at = DateTime(
      x.start.year,
      x.start.month,
      x.start.day,
      t.hour,
      t.minute,
    );
    // Jamais dans le futur : c'était la veille.
    if (at.isAfter(now)) {
      at = DateTime(at.year, at.month, at.day - 1, t.hour, t.minute);
    }
    setState(() => _items = [..._items]..[i] = x.movedTo(at));
  }

  void _step(int i, int dir) {
    final x = _items[i];
    setState(
      () => _items = [..._items]
        ..[i] = x.kind == DictatedKind.bottle
            ? x.withMl((x.ml ?? 100) + 10 * dir)
            : x.withCelsius(x.celsius! + 0.1 * dir),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_phase) {
      _Phase.listening || _Phase.thinking => _listening(),
      _Phase.failed => _failed(),
      _Phase.review => _review(),
    };
    final pad = widget.style == DictationStyle.inline
        ? const EdgeInsets.fromLTRB(12, 12, 12, 12)
        : const EdgeInsets.fromLTRB(20, 4, 20, 20);
    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Padding(padding: pad, child: body),
    );
  }

  // ----- Écoute -----

  Widget _listening() {
    final thinking = _phase == _Phase.thinking;
    final title = thinking ? 'Je range tout ça…' : 'Je vous écoute';
    final time = '0:${_seconds.toString().padLeft(2, '0')}';
    const hint =
        'Repas, dodos, changes, température, observations, '
        'ou une question pour le pédiatre.';
    final stop = FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
      onPressed: thinking ? null : _stop,
      icon: const Icon(Icons.check),
      label: const Text('J’ai fini'),
    );
    final cancel = TextButton(
      onPressed: widget.onClose,
      child: const Text('Annuler'),
    );

    if (widget.style == DictationStyle.inline) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KokoAvatar(size: 40, happy: !thinking),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!thinking) Text(time, style: TextStyle(color: KColors.muted)),
            ],
          ),
          const SizedBox(height: 10),
          if (thinking)
            const LinearProgressIndicator()
          else
            _Wave(level: _level, height: 40),
          const SizedBox(height: 10),
          Row(
            children: [
              cancel,
              const SizedBox(width: 8),
              Expanded(child: stop),
            ],
          ),
        ],
      );
    }

    if (widget.style == DictationStyle.immersive) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Center(child: _Halo(level: thinking ? 0.1 : _level)),
          const SizedBox(height: 28),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            thinking ? 'Quelques secondes.' : hint,
            textAlign: TextAlign.center,
            style: TextStyle(color: KColors.muted, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 14),
          Text(
            thinking ? '' : time,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const Spacer(),
          stop,
          cancel,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _KokoSays(title, big: true),
        const SizedBox(height: 12),
        if (thinking)
          const LinearProgressIndicator()
        else ...[
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 250,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                color: KColors.soft,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(child: _Wave(level: _level, height: 34)),
                  const SizedBox(width: 10),
                  Text(time),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(hint, style: TextStyle(color: KColors.muted, fontSize: 13)),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            cancel,
            const SizedBox(width: 8),
            Expanded(child: stop),
          ],
        ),
      ],
    );
  }

  Widget _failed() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _KokoSays(_error ?? 'Réessayez.'),
      const SizedBox(height: 14),
      Row(
        children: [
          TextButton(onPressed: widget.onClose, child: const Text('Fermer')),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: _audio?.isNotEmpty == true ? _understand : _listen,
              child: const Text('Réessayer'),
            ),
          ),
        ],
      ),
      if (_audio?.isNotEmpty == true)
        TextButton(onPressed: _listen, child: const Text('Dicter à nouveau')),
    ],
  );

  // ----- Vérification -----

  Widget _review() {
    final n = _items.indexed
        .where((x) => !_off.contains(x.$1) && x.$2.canSave)
        .length;
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_urgent case final u?) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: KColors.alertSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.text, style: const TextStyle(height: 1.35)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final l in u.lines)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KColors.alert,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => launchUrl(Uri.parse(l.uri)),
                        icon: const Icon(Icons.call),
                        label: Text(l.label),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_result!.heard.isNotEmpty) ...[
          if (widget.style == DictationStyle.discussion)
            _Mine(_result!.heard)
          else
            Text(
              '« ${_result!.heard} »',
              style: TextStyle(
                color: KColors.muted,
                fontStyle: FontStyle.italic,
                height: 1.35,
              ),
            ),
          const SizedBox(height: 12),
        ],
        if (widget.style == DictationStyle.discussion || _items.isEmpty)
          _KokoSays(
            _items.isEmpty
                ? 'Je n’ai rien trouvé à noter. On réessaie ?'
                : 'Voici ce que j’ai compris. C’est bien ça ?',
          )
        else
          Text(
            'À vérifier',
            style: TextStyle(
              fontSize: widget.style == DictationStyle.immersive ? 22 : 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        const SizedBox(height: 10),
        if (_items.isNotEmpty)
          _KidPicker(
            selected: _childId,
            onPick: (id) => setState(() => _childId = id),
          ),
        for (final (i, x) in _items.indexed) _row(i, x),
      ],
    );
    final actions = Row(
      children: [
        TextButton(onPressed: _listen, child: const Text('Redicter')),
        const SizedBox(width: 8),
        Expanded(
          child: _items.isEmpty
              ? FilledButton(
                  onPressed: widget.onClose,
                  child: const Text('Fermer'),
                )
              : FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                  onPressed: n == 0 ? null : _save,
                  icon: const Icon(Icons.check),
                  label: Text(n > 1 ? 'Enregistrer les $n' : 'Enregistrer'),
                ),
        ),
      ],
    );
    if (widget.style == DictationStyle.inline) {
      return Column(children: [list, const SizedBox(height: 10), actions]);
    }
    return Column(
      mainAxisSize: widget.style == DictationStyle.immersive
          ? MainAxisSize.max
          : MainAxisSize.min,
      children: [
        Flexible(
          fit: widget.style == DictationStyle.immersive
              ? FlexFit.tight
              : FlexFit.loose,
          child: SingleChildScrollView(child: list),
        ),
        const SizedBox(height: 10),
        actions,
      ],
    );
  }

  Widget _row(int i, DictatedItem x) {
    final now = SessionScope.of(context).clock();
    final on = !_off.contains(i) && x.canSave;
    final (emoji, label) = describeDictated(x);
    final step =
        x.kind == DictatedKind.bottle || x.kind == DictatedKind.temperature;
    final showTime =
        x.kind != DictatedKind.question && x.kind != DictatedKind.medication;
    final yesterday = x.start.day != now.day;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      decoration: BoxDecoration(
        color: x.toCheck ? KColors.warm : KColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (x.canSave)
                Checkbox(
                  value: on,
                  semanticLabel: label,
                  onChanged: (_) => setState(
                    () => _off.contains(i) ? _off.remove(i) : _off.add(i),
                  ),
                )
              else
                const SizedBox(width: 12, height: 48),
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: on || !x.canSave ? KColors.ink : KColors.muted,
                  ),
                ),
              ),
              if (showTime)
                TextButton(
                  onPressed: () => _pickTime(i),
                  child: Text(
                    '${yesterday ? 'hier ' : ''}${frTime(x.start)}'
                    '${x.kind == DictatedKind.sleep && x.end != null ? ' à ${frTime(x.end!)}' : ''}',
                  ),
                ),
            ],
          ),
          if (step && on)
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Moins',
                    onPressed: () => _step(i, -1),
                    icon: const Icon(Icons.remove, size: 18),
                  ),
                  const SizedBox(width: 6),
                  IconButton.outlined(
                    tooltip: 'Plus',
                    onPressed: () => _step(i, 1),
                    icon: const Icon(Icons.add, size: 18),
                  ),
                  const SizedBox(width: 8),
                  if (x.toCheck)
                    Expanded(
                      child: Text(
                        'À vérifier',
                        style: TextStyle(color: KColors.important),
                      ),
                    ),
                ],
              ),
            )
          else if (x.toCheck && on)
            Padding(
              padding: const EdgeInsets.fromLTRB(52, 0, 0, 6),
              child: Text(
                'Heure à vérifier',
                style: TextStyle(color: KColors.important, fontSize: 13),
              ),
            ),
          if (x.kind == DictatedKind.medication)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => openTreatments(context),
                child: const Text('À cocher dans Traitements'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Emoji et texte d'une ligne dictée.
(String, String) describeDictated(DictatedItem x) => switch (x.kind) {
  DictatedKind.bottle => (
    '🍼',
    x.ml == null ? 'Biberon, quantité ?' : 'Biberon ${x.ml} ml',
  ),
  DictatedKind.breast => (
    '🍼',
    [
      'Tétée',
      if (x.leftMin > 0) 'G ${x.leftMin} min',
      if (x.rightMin > 0) 'D ${x.rightMin} min',
      if (x.leftMin + x.rightMin == 0 && x.minutes > 0) '${x.minutes} min',
    ].join(' · '),
  ),
  DictatedKind.meal => (
    '🥣',
    '${x.text ?? 'Repas'}${x.amount == null ? '' : ' (${x.amount})'}',
  ),
  DictatedKind.sleep => ('😴', x.end == null ? 'Dodo en cours' : 'Dodo'),
  DictatedKind.wake => ('🌞', 'Réveil'),
  DictatedKind.diaper => (
    '🧷',
    [
      if (x.pee) 'Pipi',
      if (x.stool)
        'Selles${x.aspect == null || x.aspect == StoolAspect.normal ? '' : ' (${x.aspect!.name})'}',
      if (!x.pee && !x.stool) 'Change',
    ].join(' + '),
  ),
  DictatedKind.temperature => (
    '🌡️',
    '${x.celsius!.toStringAsFixed(1).replaceAll('.', ',')} °C',
  ),
  DictatedKind.note => ('📝', x.text ?? ''),
  DictatedKind.question => ('❓', 'Pour le pédiatre : ${x.text}'),
  DictatedKind.medication => ('💊', x.text ?? 'Médicament'),
};

/// Pour quel enfant noter (affiché seulement s'il y en a plusieurs).
class _KidPicker extends StatelessWidget {
  const _KidPicker({required this.selected, required this.onPick});
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Child>>(
    stream: SessionScope.of(context).children.watchItems(),
    builder: (context, snap) {
      final kids = snap.data ?? const <Child>[];
      if (kids.length < 2) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Wrap(
          spacing: 6,
          children: [
            for (final k in kids)
              ChoiceChip(
                label: Text(k.firstName),
                selected: k.id == selected,
                onSelected: (_) => onPick(k.id),
              ),
          ],
        ),
      );
    },
  );
}

class _KokoSays extends StatelessWidget {
  const _KokoSays(this.text, {this.big = false});
  final String text;
  final bool big;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      KokoAvatar(size: big ? 48 : 36, happy: true),
      const SizedBox(width: 8),
      Flexible(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: KColors.card,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              height: 1.35,
              fontSize: big ? 18 : 15,
              fontWeight: big ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
      ),
    ],
  );
}

class _Mine extends StatelessWidget {
  const _Mine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 40),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: KColors.soft,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(18),
        topRight: Radius.circular(18),
        bottomLeft: Radius.circular(18),
        bottomRight: Radius.circular(4),
      ),
    ),
    child: Text(text, style: const TextStyle(height: 1.35)),
  );
}

/// Barres qui suivent la voix.
class _Wave extends StatelessWidget {
  const _Wave({required this.level, required this.height});
  final double level;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 18; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            width: 4,
            height:
                5 +
                (height - 5) *
                    (level *
                            (0.35 + 0.65 * math.sin(i * 1.7 + level * 9).abs()))
                        .clamp(0.0, 1.0),
            decoration: BoxDecoration(
              color: KColors.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    ),
  );
}

/// Koko en grand, entouré d'un halo qui suit la voix.
class _Halo extends StatelessWidget {
  const _Halo({required this.level});
  final double level;

  @override
  Widget build(BuildContext context) {
    Widget ring(double size, double alpha) => AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: KColors.accent.withValues(alpha: alpha),
      ),
    );
    return SizedBox(
      width: 270,
      height: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(170 + 100 * level, 0.08),
          ring(150 + 60 * level, 0.12),
          const KokoAvatar(size: 120, happy: true),
        ],
      ),
    );
  }
}
