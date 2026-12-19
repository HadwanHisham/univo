import 'package:beyond_word/utils/icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class MainLayout extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final Widget body;
  final VoidCallback?
      onCreatePost; // Callback for post creation (optional for admin)
  final bool isAdmin; // Flag to identify admin
  final bool
      showLogoutButton; // Flag to determine if the logout button should be shown

  const MainLayout({
    required this.selectedIndex,
    required this.onItemTapped,
    required this.body,
    this.onCreatePost,
    this.isAdmin = false, // Default is user mode
    this.showLogoutButton = false, // Default: no logout button
    Key? key,
  }) : super(key: key);

  @override
  _MainLayoutState createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Set Scaffold background color to white
      appBar: AppBar(
        title: Center(
          child: Image.asset(
            'assets/logo.png', // Path to the logo image
            height: 40, // Adjust height as needed
          ),
        ),
        backgroundColor:
            const Color(0xFF00928F), // Set app bar background color
        elevation: 0, // Remove app bar shadow
      ),
      body: widget.body, // Your screen content
      floatingActionButton: (!widget.isAdmin && widget.selectedIndex == 0)
          ? FloatingActionButton(
              onPressed: widget.onCreatePost,
              backgroundColor: const Color(0xFF00928F),
              elevation: 0, // Remove FloatingActionButton shadow
              child: Image.asset(
                'assets/feather.png', // Path to your quill image
                height: 24, // Adjust height as needed
                width: 24, // Adjust width as needed
              ),
            )
          : null, // Show FAB only on the Home screen
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: widget.selectedIndex,
        onTap: widget.onItemTapped,
        backgroundColor:
            Colors.white, // Explicitly set background color to white
        selectedItemColor:
            const Color(0xFF00928F), // Active icon color matches the app bar
        unselectedItemColor: Colors.grey, // Inactive icon color
        showSelectedLabels: false, // Hide selected labels
        showUnselectedLabels: false, // Hide unselected labels
        elevation: 0, // Remove shadow
        items: [
          BottomNavigationBarItem(
            icon: SvgPicture.string(
              widget.selectedIndex == 0
                  ? AppIcons.homeFilled // Active Home icon
                  : AppIcons.homeOutline, // Inactive Home icon
              color: widget.selectedIndex == 0 // Check if Home is selected
                  ? const Color(0xFF00928F) // Active color
                  : Colors.grey, // Inactive color
            ),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.search,
              color: widget.selectedIndex == 1 // Check if Search is selected
                  ? const Color(0xFF00928F) // Active color
                  : Colors.grey, // Inactive color
            ),
            label: "",
          ),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.person,
              color: widget.selectedIndex == 2 // Check if Profile is selected
                  ? const Color(0xFF00928F) // Active color
                  : Colors.grey, // Inactive color
            ),
            label: "",
          ),
        ],
      ),
    );
  }
}
