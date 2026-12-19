import 'package:beyond_word/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/services/post_service.dart';
import 'package:beyond_word/widgets/post_card.dart';

// The main screen for admins to view, manage, and delete approved posts.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({Key? key}) : super(key: key);

  @override
  _AdminHomeScreenState createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  @override
  Widget build(BuildContext context) {
    // Ensure the current user ID is fetched.
    getCurrentUserId();

    return Scaffold(
      appBar: AppBar(
        backgroundColor:
            const Color.fromARGB(255, 15, 15, 15), // Black background color
        title: const Text(
          "Confession",
          style: TextStyle(color: Colors.white), // White text color
        ),
        centerTitle: true, // Center-align the app bar title.
      ),
      backgroundColor:
          const Color.fromARGB(255, 15, 15, 15), // Screen background color.

      // StreamBuilder to fetch and display a list of approved posts.
      body: StreamBuilder<List<Post>>(
        stream: PostService().fetchApprovedPosts(
            currentUserId:
                getCurrentUserId()), // Fetch posts for the current user.
        builder: (context, snapshot) {
          // Display a loading indicator while waiting for data.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Display an error message if there's an error in fetching data.
          if (snapshot.hasError) {
            return Center(
              child: Text("Error: ${snapshot.error}"),
            );
          }

          // Get the list of posts; if empty, display a placeholder message.
          final posts = snapshot.data ?? [];
          if (posts.isEmpty) {
            return const Center(
              child: Text(
                "There are no approved posts at the moment. Please check back later.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          // Display the list of posts using a ListView.
          return ListView.builder(
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];

              // Render each post using a PostCard widget with admin-specific actions.
              return PostCard(
                post: post,
                isAdmin: true, // Enables admin functionalities.
                onDelete: () async {
                  // Show a confirmation dialog before deleting a post.
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) {
                      return AlertDialog(
                        title: const Text("Delete Post"),
                        content: const Text(
                            "Are you sure you want to delete this post?"),
                        actions: [
                          TextButton(
                            child: const Text("Cancel"),
                            onPressed: () => Navigator.of(context).pop(false),
                          ),
                          TextButton(
                            child: const Text("Delete"),
                            onPressed: () => Navigator.of(context).pop(true),
                          ),
                        ],
                      );
                    },
                  );

                  // If confirmed, delete the post and handle success or error.
                  if (confirm == true) {
                    try {
                      await PostService().deletePost(post.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Post deleted successfully")),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error deleting post: $e")),
                      );
                    }
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
