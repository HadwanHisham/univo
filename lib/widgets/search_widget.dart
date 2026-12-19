import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/widgets/post_card.dart';
import 'package:beyond_word/widgets/filter_widget.dart';

class SearchWidget extends StatefulWidget {
  const SearchWidget({Key? key}) : super(key: key);

  @override
  _SearchWidgetState createState() => _SearchWidgetState();
}

class _SearchWidgetState extends State<SearchWidget> {
  final TextEditingController _searchController = TextEditingController();
  String _filterOption = 'date'; // Default filter option
  String _searchKeyword = '';

  Stream<List<Post>> _getFilteredPosts(String keyword) {
    if (keyword.isEmpty) {
      // Return an empty stream if no keyword is entered
      return Stream.value([]);
    }

    final currentUserId =
        FirebaseAuth.instance.currentUser?.uid ?? ''; // Get current user's ID

    final query = FirebaseFirestore.instance
        .collection('posts')
        .where('status', isEqualTo: 'approved') // Approved posts only
        .where('keywords', arrayContains: keyword.toLowerCase());

    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) =>
            Post.fromMap(doc.data(), currentUserId)) // Pass currentUserId
        .toList());
  }

  void _applyFilter(List<Post> posts) {
    if (_filterOption == 'likes') {
      posts.sort((a, b) => b.likes.compareTo(a.likes)); // Most likes first
    } else if (_filterOption == 'date') {
      posts.sort((a, b) => b.createdAt.compareTo(a.createdAt)); // Newest first
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search Bar
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: "Enter a keyword...",
                  filled: true,
                  fillColor: Colors.grey[200],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () {
                      setState(() {
                        _searchKeyword = _searchController.text.trim();
                      });
                    },
                  ),
                ),
              ),
            ),
            // Add Filter Button
            FilterButton(
              currentFilter: _filterOption,
              onFilterChanged: (newFilter) {
                setState(() {
                  _filterOption = newFilter; // Update filter option
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 16),

        // StreamBuilder for real-time updates
        Expanded(
          child: _searchKeyword.isEmpty
              ? Center(
                  child: Text(
                    "Enter a keyword to search for posts.",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                )
              : StreamBuilder<List<Post>>(
                  stream: _getFilteredPosts(_searchKeyword),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text("Error loading posts: ${snapshot.error}"),
                      );
                    }
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text(
                          "No results found. Try searching for a different keyword.",
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    final posts = snapshot.data!;
                    _applyFilter(posts); // Apply sorting based on filter option

                    return ListView.builder(
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post = posts[index];
                        return PostCard(
                          post: post,
                          isAdmin: false,
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
