import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/services/post_service.dart';
import 'package:beyond_word/widgets/post_card.dart';
import 'package:beyond_word/utils/adminstate.dart'; // Import AdminState
import 'package:beyond_word/widgets/filter_widget.dart'; // Import FilterButton
import 'package:beyond_word/services/auth_service.dart'; // Import AuthService for user validation

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _filterOption = 'date'; // Default filter is by date

  @override
  Widget build(BuildContext context) {
    final String? currentUserId = AuthService().getCurrentUser()?.uid;

    if (currentUserId == null) {
      return Scaffold(
        backgroundColor: Colors.white, // Set the background color to white
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "You must be logged in to view posts.",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushReplacementNamed(context, '/login');
                },
                child: const Text("Go to Login Page"),
              ),
            ],
          ),
        ),
      );
    }

    // Access admin status using Provider
    final bool isAdmin =
        Provider.of<AdminState>(context, listen: false).isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Confession", // Static text at the center of the AppBar
          style: TextStyle(color: Colors.black),
        ),
        centerTitle: true, // Center the title
        backgroundColor: Colors.white, // Set background color
        elevation: 0, // Remove AppBar shadow
        actions: [
          FilterButton(
            currentFilter: _filterOption,
            onFilterChanged: (newFilter) {
              setState(() {
                _filterOption = newFilter; // Update the filter option
              });
            },
          ),
        ],
      ),
      backgroundColor:
          const Color.fromARGB(255, 255, 255, 255), // Set background color
      body: StreamBuilder<List<Post>>(
        stream: PostService().fetchApprovedPosts(
            currentUserId: currentUserId), // Fetch only approved posts
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text("Error loading posts: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No posts available."));
          }

          // Filter and sort posts based on selected option
          List<Post> posts = snapshot.data!;
          if (_filterOption == 'likes') {
            posts
                .sort((a, b) => b.likes.compareTo(a.likes)); // Most likes first
          } else if (_filterOption == 'date') {
            posts.sort(
                (a, b) => b.createdAt.compareTo(a.createdAt)); // Newest first
          }

          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];
              return PostCard(
                post: post,
                isAdmin: isAdmin, // Pass admin status to PostCard
              );
            },
          );
        },
      ),
    );
  }
}
