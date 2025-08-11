
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:accounting_app/theme/theme.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/utils/notifications.dart';

/// A login screen that provides username/email and password authentication.
/// Users can toggle password visibility and request a password reset.
/// No self-sign up is provided.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  // Controller for the username field. Users can enter either a username
  // or an email. When signing in, if the input looks like an email it
  // will be used directly, otherwise we attempt to look up the user's
  // email in Firestore by their username.
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscureText = true;
  bool _loading = false;

  void _toggleObscure() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  Future<void> _login() async {
    // Validate the form before attempting login. This ensures the
    // username and password fields meet the required criteria.
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final auth = ref.read(firebaseAuthProvider);
      final input = _usernameController.text.trim();
      // Always treat the input as a username and append the domain
      // used by the backend. The user should enter only their username.
      final email = '${input}@GTMB.com';
      await auth.signInWithEmailAndPassword(
        email: email,
        password: _passwordController.text,
      );
      // On success, the router will automatically redirect via auth state.
    } on FirebaseAuthException catch (e) {
      // Map Firebase error codes to human‑readable messages. These
      // messages appear in a Flushbar at the top of the screen.
      String message;
      switch (e.code) {
        case 'invalid-email':
          message = 'Invalid username format.';
          break;
        case 'user-not-found':
          message = 'User not found.';
          break;
        case 'wrong-password':
          message = 'Incorrect password.';
          break;
        case 'too-many-requests':
          message = 'Too many requests. Please try again later.';
          break;
        case 'network-request-failed':
          message = 'Network error. Check your connection.';
          break;
        default:
          message = e.message ?? 'Authentication failed.';
      }
      showErrorFlushbar(context, message);
    } catch (_) {
      showErrorFlushbar(context, 'An unknown error occurred.');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _sendPasswordReset() async {
    // Require the user to enter their username before attempting a
    // password reset. The username will be converted to the
    // corresponding email by appending the domain.
    final input = _usernameController.text.trim();
    if (input.isEmpty) {
      showErrorFlushbar(
        context,
        'Please enter your username to reset the password.',
      );
      return;
    }
    final email = '${input}@GTMB.com';
    try {
      await ref
          .read(firebaseAuthProvider)
          .sendPasswordResetEmail(email: email);
      showSuccessFlushbar(
        context,
        'Password reset link sent to your email.',
      );
    } on FirebaseAuthException catch (e) {
      // Show the error returned by Firebase, or a generic message
      showErrorFlushbar(
        context,
        e.message ?? 'Error sending reset email.',
      );
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Capture the current theme so we can style text appropriately.
    final theme = Theme.of(context);
    // The login page uses a gradient background with a centered card.
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 8,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 32, horizontal: 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Login',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            controller: _usernameController,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            keyboardType: TextInputType.text,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Username is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureText
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: _toggleObscure,
                              ),
                            ),
                            obscureText: _obscureText,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Password is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _sendPasswordReset,
                              child: const Text('Forgot Password?'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _loading ? null : _login,
                              child: _loading
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('LOGIN'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
