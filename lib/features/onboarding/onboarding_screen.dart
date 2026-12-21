import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/data/family_service.dart';
import '../../core/data/pending_write.dart';
import '../../core/data/entity_repository.dart';
import '../../core/models/child.dart';
import '../../core/models/family.dart';

/// Premier lancement : créer la famille (et le premier enfant) ou rejoindre
/// celle de l'autre parent avec un code.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.firestore,
    required this.uid,
    required this.onDone,
    required this.onSignOut,
  });
  final FirebaseFirestore firestore;
  final String uid;
  final Future<void> Function() onDone;
  final Future<void> Function() onSignOut;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _join = false;
  final _myName = TextEditingController();
  ParentRole _role = ParentRole.maman;
  final _childName = TextEditingController();
  DateTime? _birth;
  Sex _sex = Sex.nonPrecise;
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  late final _errors = WriteErrorReporter();
  late final _family = FamilyService(
    firestore: widget.firestore,
    uid: widget.uid,
    errors: _errors,
  );

  @override
  void dispose() {
    _myName.dispose();
    _childName.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final me = _myName.text.trim();
    final child = _childName.text.trim();
    if (me.isEmpty || child.isEmpty || _birth == null) {
      setState(
        () => _error = 'Il manque votre prénom, celui de l’enfant ou sa date de naissance.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final created = _family.createFamily(
        name: 'Famille de $child',
        displayName: me,
        role: _role,
      );
      await created.serverAck;
      final children = EntityRepository<Child>(
        firestore: widget.firestore,
        familyId: created.value,
        collection: 'children',
        decode: Child.fromMap,
        currentUid: widget.uid,
        errors: _errors,
      );
      await children
          .create(
            Child(
              children.newMeta(),
              firstName: child,
              birthDate: _birth!,
              sex: _sex,
            ),
          )
          .serverAck;
      await widget.onDone();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'La famille n’a pas pu être créée. Vérifiez la connexion internet et réessayez.';
        });
      }
    }
  }

  Future<void> _joinFamily() async {
    final me = _myName.text.trim();
    if (me.isEmpty || _code.text.trim().length < 6) {
      setState(() => _error = 'Entrez votre prénom et le code à 6 caractères.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _family.join(code: _code.text, displayName: me, role: _role);
      await widget.onDone();
    } on JoinException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Impossible de vérifier le code. Il faut être connecté à internet.';
        });
      }
    }
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birth ?? now,
      firstDate: DateTime(now.year - 18),
      lastDate: now.add(const Duration(days: 270)),
      helpText: 'Date de naissance',
    );
    if (d != null) setState(() => _birth = d);
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    filled: true,
    fillColor: Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bienvenue'),
        actions: [
          TextButton(
            onPressed: widget.onSignOut,
            child: const Text('Déconnexion'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Créer la famille')),
              ButtonSegment(value: true, label: Text('J’ai un code')),
            ],
            selected: {_join},
            onSelectionChanged: (v) => setState(() {
              _join = v.first;
              _error = null;
            }),
          ),
          const SizedBox(height: 8),
          Text(
            _join
                ? 'L’autre parent (ou la famille) vous a donné un code à 6 caractères depuis l’écran Famille.'
                : 'Vous créez l’espace de la famille. Vous inviterez ensuite l’autre parent avec un code.',
            style: const TextStyle(color: KColors.muted, height: 1.4),
          ),
          const SizedBox(height: 18),
          const SectionLabel('Vous'),
          TextField(
            controller: _myName,
            textCapitalization: TextCapitalization.words,
            decoration: _dec('Votre prénom'),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: [
              for (final r in [
                ParentRole.maman,
                ParentRole.papa,
                ParentRole.parent,
              ])
                ChoiceChip(
                  label: Text(r.label),
                  selected: _role == r,
                  onSelected: (_) => setState(() => _role = r),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (_join) ...[
            const SectionLabel('Code d’invitation'),
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(
                fontSize: 24,
                letterSpacing: 4,
                fontWeight: FontWeight.w800,
              ),
              decoration: _dec('Ex. K7M 2QX'),
            ),
          ] else ...[
            const SectionLabel('Votre enfant'),
            TextField(
              controller: _childName,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Prénom de l’enfant'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _pickBirth,
              icon: const Icon(Icons.cake_outlined),
              label: Text(
                _birth == null
                    ? 'Date de naissance'
                    : 'Né(e) le ${frDay(_birth!)} ${_birth!.year}',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final (s, l) in [
                  (Sex.fille, 'Fille'),
                  (Sex.garcon, 'Garçon'),
                  (Sex.nonPrecise, 'Non précisé'),
                ])
                  ChoiceChip(
                    label: Text(l),
                    selected: _sex == s,
                    onSelected: (_) => setState(() => _sex = s),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Un autre enfant ? Vous pourrez l’ajouter ensuite.',
              style: TextStyle(color: KColors.muted, fontSize: 13),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                color: KColors.alert,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _busy ? null : (_join ? _joinFamily : _create),
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_join ? 'Rejoindre la famille' : 'Créer la famille'),
            ),
          ),
        ],
      ),
    );
  }
}
