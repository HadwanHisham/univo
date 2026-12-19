import 'package:beyond_word/screens/shared/media_full_view.dart';
import 'package:flutter/material.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/services/post_service.dart';
import 'package:beyond_word/widgets/comment_section.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:beyond_word/utils/post_image.dart';

class PostDetails extends StatefulWidget {
  final String postId;

  const PostDetails({required this.postId, Key? key}) : super(key: key);

  @override
  _PostDetailsState createState() => _PostDetailsState();
}

class _PostDetailsState extends State<PostDetails>
    with SingleTickerProviderStateMixin {
  String? getCurrentUserId() {
    final user = FirebaseAuth.instance.currentUser;
    return user?.uid;
  }

  late AnimationController _animationController;
  late Animation<double> _animation;
  final ValueNotifier<bool> _isCommentSectionVisible = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation =
        Tween<double>(begin: 0.0, end: 1.0).animate(_animationController);
  }

  void _toggleCommentSection() {
    if (_isCommentSectionVisible.value) {
      _animationController.reverse();
    } else {
      _animationController.forward();
    }
    _isCommentSectionVisible.value = !_isCommentSectionVisible.value;
  }

  @override
  void dispose() {
    _animationController.dispose();
    _isCommentSectionVisible.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = getCurrentUserId();

    if (currentUserId == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Text("You must be logged in to view post details."),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white, // Set Scaffold background color to white
      appBar: AppBar(
        title: const Text("Post Details", textAlign: TextAlign.center),
        centerTitle: true, // Centers the title
        backgroundColor: const Color(0xFF00928F),
      ),
      body: FutureBuilder<Post?>(
        future: PostService().fetchPostByIdOnce(widget.postId, currentUserId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                "Error: ${snapshot.error}",
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text("Post not found."));
          }

          final post = snapshot.data!;

          return SafeArea(
            child: Stack(
              children: [
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(
                          height: 20), // Minimal space below the AppBar
                      Center(
                        child: Container(
                          width: MediaQuery.of(context).size.width *
                              0.9, // Fixed to 90% of screen width
                          constraints: const BoxConstraints(
                            minHeight:
                                150.0, // Minimum height for the container
                          ),
                          padding: const EdgeInsets.all(12.0),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                // ignore: deprecated_member_use
                                color: Colors.grey.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Post content
                              Text(
                                post.content,
                                style: const TextStyle(
                                  fontSize: 18,
                                  //fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 30),
                              // Media display
                              if (post.mediaUrl != null &&
                                  post.mediaUrl!.isNotEmpty)
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ViewFullImage(
                                            mediaUrl: post.mediaUrl!),
                                      ),
                                    );
                                  },
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                        10), // Rounded corners
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        maxHeight:
                                            350, // Limit the height of the media box
                                      ),
                                      child: PostImage(
                                        post.mediaUrl!,
                                        width: double.infinity,
                                        fit: BoxFit.contain,
                                        errorBuilder:
                                            (context, error, stackTrace) {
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
                        ),
                      ),
                    ],
                  ),
                ),
                // Comment section
                ValueListenableBuilder<bool>(
                  valueListenable: _isCommentSectionVisible,
                  builder: (context, isVisible, child) {
                    return Align(
                      alignment: Alignment.bottomCenter,
                      child: AnimatedBuilder(
                        animation: _animation,
                        builder: (context, child) {
                          return GestureDetector(
                            onVerticalDragUpdate: (details) {
                              if (details.primaryDelta! > 0.3) {
                                _toggleCommentSection(); // Slide down to hide
                              }
                            },
                            child: Transform.translate(
                              offset: Offset(
                                0.0,
                                (1 - _animation.value) *
                                    MediaQuery.of(context).size.height *
                                    0.6, // Slide up/down effect
                              ),
                              child: child,
                            ),
                          );
                        },
                        child: Container(
                          height: MediaQuery.of(context).size.height * 0.6,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          child: CommentSection(postId: post.id),
                        ),
                      ),
                    );
                  },
                ),
                // Floating comment button
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _isCommentSectionVisible,
                    builder: (context, isVisible, child) {
                      return AnimatedOpacity(
                        opacity: isVisible ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 300),
                        child: Visibility(
                          visible: !isVisible,
                          child: FloatingActionButton(
                            onPressed: _toggleCommentSection,
                            backgroundColor: const Color(0xFF00928F),
                            child: const Icon(Icons.comment, size: 24),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
