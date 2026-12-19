import 'package:flutter/material.dart';
import 'package:beyond_word/services/post_service.dart';
import 'package:beyond_word/utils/constants.dart';
import 'package:like_button/like_button.dart';
import 'package:intl/intl.dart';

class LikeButtonWidget extends StatelessWidget {
  final String postId;
  final bool isLiked;
  final int likeCount;

  const LikeButtonWidget({
    Key? key,
    required this.postId,
    required this.isLiked,
    required this.likeCount,
  }) : super(key: key);

  Future<bool> _onLikeButtonTapped(
      bool isCurrentlyLiked, BuildContext context) async {
    final newLikeState = !isCurrentlyLiked;

    Future.microtask(() async {
      final String? currentUserId = getCurrentUserId();
      if (currentUserId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("You must be logged in to like posts.")),
        );
        return;
      }

      try {
        await PostService().toggleLikePost(postId, currentUserId);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error syncing like: $e")),
        );
      }
    });

    return newLikeState;
  }

  String formatLikeCount(int likeCount) {
    return NumberFormat.compact().format(likeCount);
  }

  @override
  Widget build(BuildContext context) {
    return LikeButton(
      isLiked: isLiked,
      likeCount: likeCount,
      onTap: (isCurrentlyLiked) =>
          _onLikeButtonTapped(isCurrentlyLiked, context),
      animationDuration: const Duration(milliseconds: 1000),
      circleColor: const CircleColor(
        start: Colors.blue,
        end: Colors.yellow,
      ),
      bubblesColor: const BubblesColor(
        dotPrimaryColor: Colors.orange,
        dotSecondaryColor: Colors.deepOrangeAccent,
      ),
      likeBuilder: (bool isLiked) {
        return Icon(
          isLiked
              ? Icons.favorite
              : Icons.favorite_border, // Change icon based on like state
          color: isLiked
              ? Colors.red
              : Colors.black, // Red when liked, grey otherwise
          size: 28.0, // Adjust the size as needed
        );
      },
      countBuilder: (int? count, bool isLiked, String text) {
        return Text(
          formatLikeCount(count ?? 0), // Use updated format function
          style: TextStyle(
            color: isLiked ? Colors.red : Colors.grey,
            fontSize: 16,
          ),
        );
      },
    );
  }
}
