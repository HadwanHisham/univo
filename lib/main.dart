import 'package:beyond_word/screens/shared/main_screen_navigation.dart';
import 'package:beyond_word/services/auth_service.dart';
import 'package:beyond_word/utils/navigator_key.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/admin/admin_main_screen.dart';
import 'screens/shared/login.dart';
import 'utils/firebase_options.dart'; // Your Firebase configuration
import 'utils/adminstate.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() async {
  WidgetsFlutterBinding
      .ensureInitialized(); // Ensures everything is initialized before the app runs
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => AdminState()), // Provide AdminState
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Beyond Word',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: AuthCheck(), // Use AuthCheck to determine the initial screen
      routes: {
        '/login': (context) => LoginScreen(), // Login route
        '/admin': (context) => AdminMainScreen(), // Admin main screen route
        '/main': (context) => MainScreen(), // User main screen route
      },
    );
  }
}

class AuthCheck extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasData) {
          return FutureBuilder<bool>(
            future: AuthService().isAdmin(),
            builder: (context, isAdminSnapshot) {
              if (isAdminSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (isAdminSnapshot.hasData && isAdminSnapshot.data!) {
                return AdminMainScreen(); // Navigate to admin main screen
              }
              return MainScreen(); // Navigate to user main screen
            },
          );
        } else {
          return LoginScreen(); // Navigate to login screen
        }
      },
    );
  }
}
