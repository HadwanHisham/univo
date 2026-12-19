import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminMainLayout extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final Widget body;

  const AdminMainLayout({
    Key? key,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.body,
  }) : super(key: key);

  void _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      Navigator.of(context).pushReplacementNamed('/login'); // Redirect to login
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Logged out successfully.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to log out: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 15, 15, 15),
        title: Stack(
          children: [
            Align(
              alignment: Alignment.center, // Center the logo
              child: Image.asset(
                'assets/logo.png',
                height: 40,
              ),
            ),
            Positioned(
              right: 0, // Position logout icon on the right
              child: IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: () => _logout(context),
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: body,
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color.fromARGB(255, 15, 15, 15),
        currentIndex: selectedIndex,
        onTap: onItemTapped,
        selectedItemColor: const Color(0xFFdea510), // Highlight color
        unselectedItemColor: Colors.white, // White for unselected icons
        showSelectedLabels: false, // Hide labels
        showUnselectedLabels: false, // Hide labels
        items: [
          BottomNavigationBarItem(
            icon: Icon(
              Icons.home,
              color:
                  selectedIndex == 0 ? const Color(0xFFdea510) : Colors.white,
            ),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.post_add,
              color:
                  selectedIndex == 1 ? const Color(0xFFdea510) : Colors.white,
            ),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.notifications,
              color:
                  selectedIndex == 2 ? const Color(0xFFdea510) : Colors.white,
            ),
            label: "",
          ),
        ],
      ),
    );
  }
}
