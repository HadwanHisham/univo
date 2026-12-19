import 'package:flutter/material.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/services/post_service.dart';

class DeleteWidget extends StatelessWidget {
  final Post post;

  const DeleteWidget({Key? key, required this.post}) : super(key: key);

  Future<void> _confirmDeletePost(BuildContext context) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Delete Post"),
          content: const Text("Are you sure you want to delete this post?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false), // Cancel
              child: const Text("No"),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true), // Confirm
              child: const Text("Yes"),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      try {
        await PostService().deletePost(post.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Post deleted successfully")),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error deleting post: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.delete, color: Colors.red), // Dustbin icon
      onPressed: () => _confirmDeletePost(context),
    );
  }
}
