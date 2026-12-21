import 'dart:async';

/// Résultat d'une écriture Firestore.
///
/// Avec la persistance hors connexion, l'écriture est appliquée tout de suite
/// dans le cache local (l'écran se met à jour immédiatement), mais l'accusé
/// de réception du serveur peut n'arriver que bien plus tard, quand le réseau
/// revient. L'interface ne doit donc JAMAIS attendre [serverAck] pour
/// confirmer une saisie : les erreurs éventuelles remontent par
/// [WriteErrorReporter].
class PendingWrite<T> {
  PendingWrite(this.value, this.serverAck);

  /// La valeur telle qu'elle vient d'être écrite localement.
  final T value;

  /// Se termine quand le serveur a accepté l'écriture.
  final Future<void> serverAck;
}

/// Erreur d'écriture à afficher clairement à l'utilisateur.
class WriteError {
  const WriteError(this.message, this.cause);
  final String message;
  final Object cause;

  @override
  String toString() => message;
}

/// Canal unique des erreurs d'écriture, écouté par l'interface.
class WriteErrorReporter {
  final _controller = StreamController<WriteError>.broadcast();
  WriteError? _last;

  Stream<WriteError> get errors => _controller.stream;
  WriteError? get last => _last;

  void report(String message, Object cause) {
    final e = WriteError(message, cause);
    _last = e;
    _controller.add(e);
  }

  void dispose() => _controller.close();
}
