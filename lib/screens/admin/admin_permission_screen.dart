import 'package:flutter/material.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/services/post_service.dart';
import '../../utils/navigator_key.dart';
import '../shared/media_full_view.dart';
import 'package:beyond_word/utils/post_image.dart';

class AdminPermissionScreen extends StatelessWidget {
  const AdminPermissionScreen({Key? key}) : super(key: key);

  void _approvePost(String postId) async {
    try {
      await PostService().approvePost(postId);
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(content: Text("Post approved successfully.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        SnackBar(content: Text("Error approving post: $e")),
      );
    }
  }

  void _rejectPost(String postId) async {
    try {
      await PostService().rejectPost(postId);
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(content: Text("Post rejected successfully.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        SnackBar(content: Text("Error rejecting post: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Pending Approvals",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true, // Center the title
        backgroundColor: const Color.fromARGB(255, 15, 15, 15), // Black color
      ),
      backgroundColor: Colors.white, // Set scaffold background color to white
      body: StreamBuilder<List<Post>>(
        stream: PostService().fetchPendingPosts(), // Fetch only pending posts
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                "Error loading pending posts: ${snapshot.error}",
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          final pendingPosts = snapshot.data ?? [];
          if (pendingPosts.isEmpty) {
            return const Center(
              child: Text(
                "No pending posts.",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            itemCount: pendingPosts.length,
            itemBuilder: (context, index) {
              final post = pendingPosts[index];
              return Card(
                margin: const EdgeInsets.all(10.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.content,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 10),
                      post.mediaUrl != null && post.mediaUrl!.isNotEmpty
                          ? GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        ViewFullImage(mediaUrl: post.mediaUrl!),
                                  ),
                                );
                              },
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: PostImage(
                                  post.mediaUrl!,
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Colors.green, // Approve button color
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.check),
                            label: const Text("Approve"),
                            onPressed: () => _approvePost(post.id),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Colors.red, // Reject button color
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.close),
                            label: const Text("Reject"),
                            onPressed: () => _rejectPost(post.id),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
