import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/screens/shared/media_full_view.dart';
import 'package:beyond_word/screens/users/post_details.dart';
import 'package:beyond_word/widgets/comment_section.dart';
import 'package:beyond_word/widgets/like_button.dart';
import 'package:beyond_word/widgets/dot_button.dart';
import 'package:beyond_word/services/post_service.dart';
import 'package:beyond_word/utils/post_image.dart';

class PostCard extends StatefulWidget {
  final Post post;
  final bool isAdmin;
  final VoidCallback? onDelete;

  const PostCard({
    Key? key,
    required this.post,
    required this.isAdmin,
    this.onDelete,
  }) : super(key: key);

  @override
  _PostCardState createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final bool isBlurred = widget.post.status == "removed";
    final containerColor = widget.post.userId == currentUserId
        ? const Color(0xFFf2f2f2)
        : const Color(0xFFFFFFFF);

    return Stack(
      children: [
        buildCard(context, containerColor),
        if (isBlurred) buildActionOverlay(),
      ],
    );
  }

  Widget buildCard(BuildContext context, Color containerColor) {
    return Card(
      margin: const EdgeInsets.all(8.0),
      color: containerColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildTitleRow(context),
          buildPostContent(context),
          if (widget.post.mediaUrl != null && widget.post.mediaUrl!.isNotEmpty)
            const SizedBox(height: 15),
          if (widget.post.mediaUrl != null && widget.post.mediaUrl!.isNotEmpty)
            buildMediaRow(context),
          const SizedBox(height: 30),
          buildPostFooter(context),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget buildTitleRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 12.0),
          child: Text(
            "Anonymous User",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        Row(
          children: [
            if (widget.isAdmin) buildDeleteIcon(context),
            if (!widget.isAdmin &&
                widget.post.userId == FirebaseAuth.instance.currentUser?.uid)
              buildDeleteIcon(context),
            if (!widget.isAdmin &&
                widget.post.userId != FirebaseAuth.instance.currentUser?.uid)
              DotButton(postId: widget.post.id),
          ],
        ),
      ],
    );
  }

  Widget buildDeleteIcon(BuildContext context) {
    return IconButton(
      icon: Image.asset(
        'assets/remove.png',
        height: 24,
        width: 24,
      ),
      onPressed: () => _confirmAndDeletePost(context),
    );
  }

  Widget buildPostContent(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PostDetails(postId: widget.post.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 325),
          child: RichText(
            text: TextSpan(
              text: widget.post.content.length > 350
                  ? widget.post.content.substring(0, 300)
                  : widget.post.content,
              style: const TextStyle(fontSize: 16, color: Colors.black),
              children: widget.post.content.length > 350
                  ? [
                      const TextSpan(
                        text: " ....View details",
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ]
                  : [],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildMediaRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    ViewFullImage(mediaUrl: widget.post.mediaUrl!),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 200,
                width: MediaQuery.of(context).size.width * 0.5,
                color: Colors.grey[200],
                child: PostImage(
                  widget.post.mediaUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Text("Failed to load media"),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPostFooter(BuildContext context) {
    if (widget.post.status == "pending") {
      return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Row(
            mainAxisAlignment:
                MainAxisAlignment.end, // Align to the right Container
            children: [
              Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: Colors.yellow[700],
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: const Text(
                  "Pending Approval",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ));
    }
    return buildActionsRow(context);
  }

  Widget buildActionsRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          LikeButtonWidget(
            postId: widget.post.id,
            isLiked: widget.post.isLiked,
            likeCount: widget.post.likes,
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (context) => CommentSection(postId: widget.post.id),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/comment.png',
                  height: 26,
                  width: 26,
                ),
                const SizedBox(width: 4),
                Text("${widget.post.comments.length}"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildActionOverlay() {
    return Positioned.fill(
      child: Container(
        margin: const EdgeInsets.all(8.0),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/judge.png',
              height: 70,
              width: 70,
            ),
            const SizedBox(height: 16),
            const Text(
              "Admin has deemed this post as threat to our rules",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmAndDeletePost(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Deletion"),
        content: const Text("Are you sure you want to delete this post?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      try {
        await PostService().deletePost(widget.post.id);
        if (widget.onDelete != null) {
          widget.onDelete!();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Post deleted successfully!")),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to delete post: $e")),
        );
      }
    }
  }
}
