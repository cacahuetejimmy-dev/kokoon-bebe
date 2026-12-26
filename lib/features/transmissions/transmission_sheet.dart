import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../../core/models/transmission.dart';
import '../evidence/evidence_service.dart';
import '../../app/koko_snack.dart';

/// Envoyer une transmission aux parents (nounou, mamie, crèche).
Future<void> showTransmissionSheet(
  BuildContext context, {
  required List<Child> children,
  String? childId,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: KColors.cream,
  builder: (_) => _TransmissionSheet(children: children, childId: childId),
);

/// Phrases rapides, pour écrire le moins possible.
const _quick = {
  TransmissionKind.repas: ['A tout fini', 'A peu mangé', 'Biberon de 180 ml'],
  TransmissionKind.sieste: ['Sieste de 1 h', 'Sieste de 2 h', 'Pas dormi'],
  TransmissionKind.change: [
    'Selles normales',
    'Selles liquides',
    'Rougeurs aux fesses',
  ],
  TransmissionKind.humeur: ['Très joyeux', 'Grognon', 'A beaucoup pleuré'],
  TransmissionKind.sante: ['Un peu chaud', 'Nez qui coule', 'Tousse'],
  TransmissionKind.message: [],
};

class _TransmissionSheet extends StatefulWidget {
  const _TransmissionSheet({required this.children, this.childId});
  final List<Child> children;
  final String? childId;
  @override
  State<_TransmissionSheet> createState() => _TransmissionSheetState();
}

class _TransmissionSheetState extends State<_TransmissionSheet> {
  late String? _child = widget.childId ?? widget.children.firstOrNull?.id;
  TransmissionKind _kind = TransmissionKind.repas;
  final _text = TextEditingController();
  bool _important = false;
  Uint8List? _photo;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final s = SessionScope.of(context);
    final text = _text.text.trim().isEmpty && _photo != null
        ? 'Photo'
        : _text.text.trim();
    if (_child == null || text.isEmpty) return;
    String? photoId;
    if (_photo != null) {
      photoId = s.blobs.newId();
      s.blobs.put(photoId, _photo!, mime: 'image/jpeg').ignore();
    }
    s.transmissions.create(
      Transmission(
        s.transmissions.newMeta(),
        childId: _child!,
        kind: _kind,
        text: text,
        byName: s.me.label,
        important: _important || _kind == TransmissionKind.sante,
        photoId: photoId,
      ),
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(KokoSnackBar(content: Text('Envoyé aux parents.')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Transmettre aux parents',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            if (widget.children.length > 1) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final c in widget.children)
                    ChoiceChip(
                      label: Text(c.firstName),
                      selected: _child == c.id,
                      onSelected: (_) => setState(() => _child = c.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final k in TransmissionKind.values)
                  ChoiceChip(
                    avatar: KBadge(k.glyph, size: 26),
                    showCheckmark: false,
                    label: Text(k.label),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final q in _quick[_kind]!)
                  ActionChip(
                    label: Text(q),
                    onPressed: () => setState(() {
                      _text.text = _text.text.isEmpty ? q : '${_text.text}. $q';
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _text,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Ex. Il a bien mangé, sieste de 13h à 15h',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: KColors.card,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final r = await pickMedia(
                      context,
                      video: false,
                      camera: true,
                    );
                    if (r != null) setState(() => _photo = r.$1);
                  },
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(
                    _photo == null ? 'Joindre une photo' : 'Changer la photo',
                  ),
                ),
                if (_photo != null) ...[
                  const SizedBox(width: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _photo!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Important (à lire vite)'),
              value: _important,
              onChanged: (v) => setState(() => _important = v),
            ),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _send,
                icon: const Icon(Icons.send),
                label: const Text('Envoyer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
