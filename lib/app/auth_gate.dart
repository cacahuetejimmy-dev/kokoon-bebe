import 'dart:async';

import '../core/ai/kokoon_ai.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/data/auth_gateway.dart';
import '../core/data/draft_service.dart';
import '../core/data/family_service.dart';
import '../core/data/pending_write.dart';
import '../core/models/family.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/sign_in_screen.dart';
import 'app.dart';
import 'session.dart';

/// Racine de la vraie app : connexion → famille (créer ou rejoindre) → app.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.auth,
    required this.firestore,
    this.prefs,
    this.ai,
  });
  final AuthGateway auth;
  final KokoonAi? ai;
  final FirebaseFirestore firestore;
  final SharedPreferences? prefs;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

enum _Stage { loading, signedOut, noFamily, ready, error }

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<String?>? _sub;
  _Stage _stage = _Stage.loading;
  String? _uid;
  AppSession? _session;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sub = widget.auth.uidChanges.listen(_onUid);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _onUid(String? uid) {
    if (uid == _uid && _stage != _Stage.loading) return;
    _uid = uid;
    _session = null;
    if (uid == null) {
      setState(() => _stage = _Stage.signedOut);
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) return;
    setState(() => _stage = _Stage.loading);
    try {
      final errors = WriteErrorReporter();
      final family = FamilyService(
        firestore: widget.firestore,
        uid: uid,
        errors: errors,
      );
      final familyId = await family.currentFamilyId();
      if (familyId == null) {
        if (mounted) setState(() => _stage = _Stage.noFamily);
        return;
      }
      final doc = await widget.firestore
          .collection('families')
          .doc(familyId)
          .collection('members')
          .doc(uid)
          .get();
      final me = Member.fromMap(uid, doc.data()?.cast<String, Object?>() ?? {});
      final prefs = widget.prefs ?? await SharedPreferences.getInstance();
      final session = AppSession(
        firestore: widget.firestore,
        familyId: familyId,
        me: me,
        drafts: DraftService(prefs),
        errors: errors,
        signOut: widget.auth.signOut,
        ai: widget.ai,
      );
      if (me.isParent) {
        final kids = await session.children.watchItems().first;
        session.selectedChildId.value = kids.firstOrNull?.id;
      } else {
        session.selectedChildId.value = me.scope?.childIds.firstOrNull;
      }
      if (!mounted || uid != _uid) return;
      setState(() {
        _session = session;
        _stage = _Stage.ready;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.error;
        _error = 'Impossible de charger la famille. Vérifiez la connexion internet (la toute première ouverture en a besoin).';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _Stage.ready && _session != null) {
      return KokoonApp(key: ValueKey(_session), session: _session!);
    }
    return kokoonMaterialApp(
      home: switch (_stage) {
        _Stage.signedOut => SignInScreen(auth: widget.auth),
        _Stage.noFamily => OnboardingScreen(
          firestore: widget.firestore,
          uid: _uid!,
          onDone: _load,
          onSignOut: widget.auth.signOut,
        ),
        _Stage.error => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error ?? '', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Réessayer'),
                  ),
                  TextButton(
                    onPressed: widget.auth.signOut,
                    child: const Text('Se déconnecter'),
                  ),
                ],
              ),
            ),
          ),
        ),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      },
    );
  }
}
