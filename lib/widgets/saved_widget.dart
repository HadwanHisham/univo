import 'package:flutter/material.dart';
import 'package:beyond_word/services/post_service.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/widgets/post_card.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SavedPostsWidget extends StatelessWidget {
  const SavedPostsWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      return Center(
        child: Text(
          "You must be logged in to view saved posts.",
          style: TextStyle(fontSize: 16),
        ),
      );
    }

    return StreamBuilder<List<Post>>(
      stream: PostService().fetchSavedPosts(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              "Error: ${snapshot.error}",
              style: TextStyle(color: Colors.red),
            ),
          );
        }

        final savedPosts = snapshot.data;

        if (savedPosts == null || savedPosts.isEmpty) {
          return const Center(
            child: Text(
              "You have no saved posts.",
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          itemCount: savedPosts.length,
          itemBuilder: (context, index) {
            return PostCard(
              post: savedPosts[index],
              isAdmin: false, // No admin privileges on saved posts
            );
          },
        );
      },
    );
  }
}
