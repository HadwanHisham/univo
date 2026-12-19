import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:beyond_word/services/auth_service.dart';
import 'package:beyond_word/screens/users/create_post.dart';
import 'package:beyond_word/screens/users/home.dart';
import 'package:beyond_word/screens/users/search.dart';
import 'package:beyond_word/screens/users/user_profile.dart';
import 'package:beyond_word/screens/users/main_layout.dart';

import '../admin/admin_main_screen.dart';

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  bool _isAdmin = false; // Default to false until role is determined

  // Screens for regular users
  final List<Widget> _userScreens = [
    HomeScreen(),
    SearchScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _checkAdminStatus(); // Determine if the user is an admin
  }

  Future<void> _checkAdminStatus() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId != null) {
        final isAdmin = await AuthService().isAdmin();
        setState(() => _isAdmin = isAdmin);
      }
    } catch (e) {
      print("Error checking admin status: $e");
    }
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  void _onCreatePost() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CreatePost()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isAdmin) {
      // Navigate to AdminMainScreen if the user is an admin
      return AdminMainScreen();
    } else {
      // Regular user navigation
      return MainLayout(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
        body: _userScreens[_selectedIndex],
        onCreatePost: _onCreatePost,
      );
    }
  }
}
