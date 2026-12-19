import 'package:beyond_word/screens/admin/admin_main_layout.dart';
import 'package:flutter/material.dart';
import 'package:beyond_word/screens/admin/admin_home_screen.dart';
import 'package:beyond_word/screens/admin/admin_permission_screen.dart';
import 'package:beyond_word/screens/admin/admin_report_screen.dart';

class AdminMainScreen extends StatefulWidget {
  @override
  _AdminMainScreenState createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  int _selectedIndex = 0;

  // Admin-specific screens
  final List<Widget> _adminScreens = [
    AdminHomeScreen(), // Admin home showing all posts
    AdminPermissionScreen(), // Pending posts approval screen
    AdminReportScreen(), // Report management screen
  ];

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return AdminMainLayout(
      selectedIndex: _selectedIndex,
      onItemTapped: _onItemTapped,
      body: _adminScreens[_selectedIndex],
    );
  }
}
