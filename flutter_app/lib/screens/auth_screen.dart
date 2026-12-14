import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// From supabase.env.json (flutter run --dart-define-from-file=supabase.env.json)
const _googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
const _googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

// GoogleSignIn may only be set up once per app run.
Future<void>? _googleReady;

/// Email + password sign in, with a switch to create an account.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final auth = Supabase.instance.client.auth;
    try {
      if (_creatingAccount) {
        final result = await auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
        );
        // With "Confirm email" on, there's no session until the link is clicked.
        if (result.session == null) {
          _showMessage(
            'Check your email to confirm your account, then sign in.',
          );
          setState(() => _creatingAccount = false);
        }
      } else {
        await auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      // On success, AuthGate in main.dart switches to the home screen.
    } on AuthException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Something went wrong: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (kIsWeb) {
        // Web (Chrome): the browser flow still works fine there.
        await Supabase.instance.client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: Uri.base.origin,
        );
      } else {
        await _nativeGoogleSignIn();
      }
      // On success, AuthGate in main.dart switches to the home screen.
    } on GoogleSignInException catch (error) {
      // Closing the Google sheet is not an error.
      if (error.code != GoogleSignInExceptionCode.canceled) {
        _showMessage('Google sign-in failed: ${error.description ?? error.code.name}');
      }
    } on AuthException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage('Something went wrong: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// iPhone / Android: Google's own sign-in sheet, no browser, no QR code.
  Future<void> _nativeGoogleSignIn() async {
    const scopes = ['email', 'profile'];
    final google = GoogleSignIn.instance;
    // Empty = not in supabase.env.json; then iOS reads GIDClientID /
    // GIDServerClientID from Info.plist instead.
    await (_googleReady ??= google.initialize(
      clientId: _googleIosClientId.isEmpty ? null : _googleIosClientId,
      serverClientId: _googleWebClientId.isEmpty ? null : _googleWebClientId,
    ));

    final account = await google.authenticate(scopeHint: scopes);
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const AuthException('Google did not return an ID token.');
    }
    final authorization =
        await account.authorizationClient.authorizationForScopes(scopes);

    await Supabase.instance.client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: authorization?.accessToken,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _creatingAccount
                        ? 'Create your account'
                        : 'Welcome to Talenook',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) => (value ?? '').contains('@')
                        ? null
                        : 'Enter a valid email address.',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: (value) => (value ?? '').length >= 6
                        ? null
                        : 'Use at least 6 characters.',
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(
                      _creatingAccount ? 'Create account' : 'Sign in',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _signInWithGoogle,
                    icon: const Icon(Icons.login),
                    label: const Text('Continue with Google'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(
                            () => _creatingAccount = !_creatingAccount,
                          ),
                    child: Text(
                      _creatingAccount
                          ? 'Already have an account? Sign in'
                          : 'New here? Create an account',
                    ),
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
