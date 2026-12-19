import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/appearance.dart';
import 'core/theme.dart';
import 'data/models/session.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/user_repository.dart';
import 'ui/auth/welcome_screen.dart';
import 'ui/home/home_shell.dart';
import 'ui/intro/intro_screen.dart';
import 'ui/widgets/univo_logo.dart';

/// Plays the intro once, then fades into the app.
class UnivoApp extends StatefulWidget {
  const UnivoApp({super.key});

  @override
  State<UnivoApp> createState() => _UnivoAppState();
}

class _UnivoAppState extends State<UnivoApp> {
  bool _intro = true;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      child: _intro
          ? _UnivoMaterialApp(
              key: const ValueKey('intro'),
              home: IntroScreen(onDone: () => setState(() => _intro = false)),
            )
          : const _AuthGate(key: ValueKey('app')),
    );
  }
}

/// Signed out: the welcome flow. Signed in: the app, with a [Session]
/// provided above the navigator so every screen can read it.
/// Signing in or out swaps the whole app, which also clears navigation.
class _AuthGate extends StatelessWidget {
  const _AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthRepository.instance.authChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _UnivoMaterialApp(home: _Splash());
        }
        final user = snapshot.data;
        if (user == null) {
          return const _UnivoMaterialApp(home: WelcomeScreen());
        }
        return _SessionScope(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

class _UnivoMaterialApp extends StatelessWidget {
  const _UnivoMaterialApp({super.key, required this.home});
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: Appearance.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Univo',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        home: home,
      ),
    );
  }
}

/// Makes sure the account exists, then keeps the [Session] up to date.
class _SessionScope extends StatefulWidget {
  const _SessionScope({super.key, required this.uid});
  final String uid;

  @override
  State<_SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<_SessionScope> {
  final _users = UserRepository.instance;
  late Future<void> _ready = _users.ensureAccount(widget.uid);
  // Created once: a new stream on every build would resubscribe each time.
  late final _nickname = _users.nickname(widget.uid);
  late final _account = _users.account(widget.uid);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, ready) {
        if (ready.hasError) {
          return _UnivoMaterialApp(
            home: _SetupError(
              onRetry: () =>
                  setState(() => _ready = _users.ensureAccount(widget.uid)),
            ),
          );
        }
        if (ready.connectionState != ConnectionState.done) {
          return const _UnivoMaterialApp(home: _Splash());
        }
        return StreamBuilder<String?>(
          stream: _nickname,
          builder: (context, nickname) => StreamBuilder(
            stream: _account,
            builder: (context, account) {
              final session = (nickname.data == null || account.data == null)
                  ? null
                  : Session(
                      uid: widget.uid,
                      nickname: nickname.data!,
                      isAdmin: account.data!.isAdmin,
                      savedPostIds: account.data!.saved,
                    );
              if (session == null) {
                return const _UnivoMaterialApp(home: _Splash());
              }
              return Provider<Session>.value(
                value: session,
                child: const _UnivoMaterialApp(home: HomeShell()),
              );
            },
          ),
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: UnivoMark(size: 64)));
}

class _SetupError extends StatelessWidget {
  const _SetupError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48),
            const SizedBox(height: 16),
            const Text("Couldn't set up your account. Check your connection.",
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
            TextButton(
              onPressed: AuthRepository.instance.signOut,
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}
