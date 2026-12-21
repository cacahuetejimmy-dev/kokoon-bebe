import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/transmission.dart';

/// Transmissions reçues (parents) ou envoyées (invité), les plus récentes
/// d'abord.
class TransmissionsFeed extends StatelessWidget {
  const TransmissionsFeed({
    super.key,
    this.childId,
    this.limit = 5,
    this.title,
  });
  final String? childId;
  final int limit;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final stream = s.me.isParent
        ? s.transmissions.watchItems()
        : s.transmissions
              .watch(query: (q) => q.where('createdBy', isEqualTo: s.me.uid))
              .map((e) => e.items);
    return StreamBuilder<List<Transmission>>(
      stream: stream,
      builder: (context, snap) {
        final now = s.clock();
        final since = now.subtract(const Duration(hours: 36));
        final items =
            (snap.data ?? const <Transmission>[])
                .where(
                  (t) =>
                      (childId == null || t.childId == childId) &&
                      t.meta.createdAt.isAfter(since),
                )
                .toList()
              ..sort((a, b) => b.meta.createdAt.compareTo(a.meta.createdAt));
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              shape: const Border(),
              initiallyExpanded: items.any((t) => t.important),
              leading: const Icon(
                Icons.forum_outlined,
                color: KColors.sageDark,
              ),
              title: Text(
                title ?? 'Transmissions (${items.length})',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${items.first.byName} · ${items.first.kind.label} · ${frTime(items.first.meta.createdAt)}',
              ),
              children: [
                for (final t in items.take(limit))
                  ListTile(
                    dense: true,
                    leading: Text(
                      t.kind.emoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                    trailing: t.photoId == null ? null : _Photo(id: t.photoId!),
                    title: Text(
                      t.text,
                      style: TextStyle(
                        fontWeight: t.important
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: t.important ? KColors.alert : KColors.ink,
                      ),
                    ),
                    subtitle: Text(
                      '${t.byName} · ${relativeDay(t.meta.createdAt, now) == 'aujourd’hui' ? '' : '${relativeDay(t.meta.createdAt, now)} '}${frTime(t.meta.createdAt)}',
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return FutureBuilder<Uint8List?>(
      future: s.blobs.get(id),
      builder: (context, b) {
        final bytes = b.data;
        if (bytes == null) return const Icon(Icons.image_outlined);
        return GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) =>
                Dialog(child: InteractiveViewer(child: Image.memory(bytes))),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              bytes,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
            ),
          ),
        );
      },
    );
  }
}
