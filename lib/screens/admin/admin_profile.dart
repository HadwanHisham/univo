import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'package:beyond_word/services/auth_service.dart'; // Import AuthService
import 'package:beyond_word/utils/adminstate.dart'; // Import AdminState
import 'package:beyond_word/screens/shared/login.dart'; // Import LoginScreen

class AdminProfile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final adminState = Provider.of<AdminState>(context); // Access AdminState
    final String? currentUserId = authService.getCurrentUser()?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Profile'),
        backgroundColor: const Color(0xFF00928F),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Admin Details Section
            const Text(
              'Admin Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.person, size: 36),
              title: const Text('Admin ID'),
              subtitle: Text(currentUserId ?? 'Unknown'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.admin_panel_settings, size: 36),
              title: const Text('Admin Status'),
              subtitle: Text(adminState.isAdmin ? 'Active Admin' : 'Not Admin'),
            ),
            const Divider(),

            // Manage Features Section
            const Text(
              'Manage Features',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Manage Users'),
              onTap: () {
                // Navigate to the user management screen
                // TODO: Implement user management feature
              },
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Activity Logs'),
              onTap: () {
                // Navigate to the activity logs screen
                // TODO: Implement activity logs feature
              },
            ),
            const Divider(),

            // Logout Section
            Center(
              child: ElevatedButton(
                onPressed: () async {
                  await authService.logout(context); // Pass the context here
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => LoginScreen()),
                    (route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32.0, vertical: 12.0),
                ),
                child: const Text(
                  'Log Out',
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
