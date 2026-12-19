import 'package:flutter/material.dart';

import '../../data/repositories/auth_repository.dart';
import '../intro/intro_screen.dart';
import '../widgets/google_logo.dart';
import '../widgets/motion.dart';
import '../widgets/states.dart';
import '../widgets/univo_logo.dart';
import 'email_auth_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _googleBusy = false;

  Future<void> _google() async {
    setState(() => _googleBusy = true);
    try {
      await AuthRepository.instance.signInWithGoogle();
    } on AuthFailure catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, "Couldn't sign in with Google.");
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 3),
              _in(0,
                  child: const Center(
                    child: SizedBox(
                      height: 150,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          BrandGlow(size: 240),
                          Floating(child: UnivoMark(size: 92)),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 4),
              _in(1,
                  child: Text(
                    'univo',
                    textAlign: TextAlign.center,
                    style: text.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.5,
                    ),
                  )),
              const SizedBox(height: 8),
              _in(2,
                  child: Text(
                    'Your campus, anonymously.',
                    textAlign: TextAlign.center,
                    style: text.titleMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  )),
              const Spacer(flex: 2),
              _in(3,
                  child: const _Point(
                    icon: Icons.forum_outlined,
                    text:
                        'Share confessions, questions, campus news and cat photos',
                  )),
              _in(4,
                  child: const _Point(
                    icon: Icons.masks_outlined,
                    text:
                        'Everyone sees a random nickname, never your name or email',
                  )),
              _in(5,
                  child: const _Point(
                    icon: Icons.shield_outlined,
                    text: 'Student moderators keep it kind and safe',
                  )),
              const Spacer(flex: 2),
              _in(6,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const EmailAuthScreen())),
                    child: const Text('Continue with email'),
                  )),
              const SizedBox(height: 12),
              _in(7,
                  child: OutlinedButton.icon(
                    onPressed: _googleBusy ? null : _google,
                    icon: _googleBusy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const GoogleLogo(),
                    label: const Text('Continue with Google'),
                  )),
              const SizedBox(height: 20),
              _in(8,
                  child: Text(
                    'A student project, not an official IIUM app.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  )),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  /// Staggers the entrance: each step comes in a little after the last.
  Widget _in(int step, {required Widget child}) => FadeSlideIn(
        delay: Duration(milliseconds: 70 * step),
        duration: const Duration(milliseconds: 560),
        child: child,
      );
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }
}
