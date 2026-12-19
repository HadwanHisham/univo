import 'package:flutter/material.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/widgets/post_card.dart';
import 'package:beyond_word/services/post_service.dart';
import 'package:beyond_word/widgets/saved_widget.dart';
import 'package:beyond_word/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileScreen extends StatelessWidget {
  final PostService _postService = PostService();

  String? getCurrentUserId() => AuthService().getCurrentUser()?.uid;

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Log out"),
          content: const Text("Are you sure you want to log out?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("No"),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  await FirebaseAuth.instance.signOut();
                  Navigator.of(context).pushReplacementNamed('/login');
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Failed to log out: $e")),
                  );
                }
              },
              child: const Text("Yes"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = getCurrentUserId();

    if (currentUserId == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: const Center(
          child: Text(
            "You must be logged in to view your profile.",
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar(context),
        body: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 20),
            _buildTabBar(context),
            Expanded(child: _buildTabBarView(currentUserId)),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text(
        "Profile",
        style: TextStyle(color: Colors.black),
      ),
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.logout, color: Colors.black),
          onPressed: () => _showLogoutConfirmation(context),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.0),
        child: Container(
          color: Colors.grey.shade300,
          height: 1.0,
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black, width: 2.0),
              ),
              child: const CircleAvatar(
                radius: 50,
                backgroundImage: AssetImage('assets/pfp.png'),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Anonymous',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const SizedBox(
              width: 250,
              child: Text(
                "Don't keep it in your heart, Someone might know how you feel",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
      ),
      child: TabBar(
        labelColor: const Color(0xFF00928F),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF00928F),
        tabs: [
          _buildTab(text: 'My Confession'),
          _buildTab(icon: const AssetImage('assets/pending.png')),
          _buildTab(text: 'Saved'),
        ],
      ),
    );
  }

  Tab _buildTab({String? text, AssetImage? icon}) {
    return Tab(
      child: Container(
        alignment: Alignment.center,
        child: text != null
            ? Text(
                text,
                textAlign: TextAlign.center,
              )
            : ImageIcon(icon),
      ),
    );
  }

  Widget _buildTabBarView(String currentUserId) {
    return TabBarView(
      children: [
        _buildPostList(
          currentUserId,
          stream: _postService.fetchUserPosts(
            currentUserId,
            statuses: ['approved', 'removed'], // Include posts taken action on
          ),
          emptyMessage: "You have no posts yet.",
        ),
        _buildPendingPostList(currentUserId),
        const SavedPostsWidget(),
      ],
    );
  }

  Widget _buildPostList(
    String userId, {
    required Stream<List<Post>> stream,
    required String emptyMessage,
  }) {
    return StreamBuilder<List<Post>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final posts = snapshot.data ?? [];

        if (posts.isEmpty) {
          return Center(
            child: Text(
              emptyMessage,
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          itemCount: posts.length,
          itemBuilder: (context, index) => PostCard(
            post: posts[index],
            isAdmin: false,
          ),
        );
      },
    );
  }

  Widget _buildPendingPostList(String userId) {
    return StreamBuilder<List<Post>>(
      stream: _postService.fetchUserPosts(
        userId,
        statuses: ['pending', 'rejected'],
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final posts = snapshot.data ?? [];

        if (posts.isEmpty) {
          return const Center(
            child: Text(
              "No pending posts.",
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final post = posts[index];
            if (post.status == "rejected") {
              return Column(
                children: [
                  PostCard(post: post, isAdmin: false),
                  Container(
                    color: Colors.redAccent,
                    padding: const EdgeInsets.all(8.0),
                    margin: const EdgeInsets.symmetric(
                      vertical: 8.0,
                      horizontal: 16.0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Flexible(
                          child: Text(
                            "Your post has been rejected as it is not aligned with our rules and regulations.",
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () async {
                            await _postService.deletePost(post.id);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            return PostCard(post: post, isAdmin: false);
          },
        );
      },
    );
  }
}
