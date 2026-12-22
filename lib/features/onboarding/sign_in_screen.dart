import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/data/auth_gateway.dart';
import '../../app/koko_snack.dart';

/// Connexion ou création de compte (e-mail et mot de passe).
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.auth});
  final AuthGateway auth;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _create = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pw = _password.text;
    if (!email.contains('@')) {
      setState(() => _error = 'Entrez votre adresse e-mail.');
      return;
    }
    if (_create && pw.length < 8) {
      setState(
        () => _error = 'Mot de passe trop court : 8 caractères minimum.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_create) {
        await widget.auth.signUp(email, pw);
      } else {
        await widget.auth.signIn(email, pw);
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Entrez d’abord votre adresse e-mail.');
      return;
    }
    try {
      await widget.auth.sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        KokoSnackBar(
          content: Text('E-mail de réinitialisation envoyé à $email.'),
        ),
      );
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.child_care, size: 56, color: KColors.sage),
                  const SizedBox(height: 8),
                  const Text(
                    'Kokoon Bébé',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Ne rien oublier pour le pédiatre',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: KColors.muted),
                  ),
                  const SizedBox(height: 28),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Se connecter')),
                      ButtonSegment(
                        value: true,
                        label: Text('Créer un compte'),
                      ),
                    ],
                    selected: {_create},
                    onSelectionChanged: (v) => setState(() {
                      _create = v.first;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(
                      labelText: 'Adresse e-mail',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: KColors.card,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: _hide,
                    autofillHints: [
                      _create
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: _create
                          ? 'Mot de passe (8 caractères minimum)'
                          : 'Mot de passe',
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: KColors.card,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _hide ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () => setState(() => _hide = !_hide),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: KColors.alert,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_create ? 'Créer mon compte' : 'Se connecter'),
                    ),
                  ),
                  if (!_create)
                    TextButton(
                      onPressed: _reset,
                      child: const Text('Mot de passe oublié ?'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
