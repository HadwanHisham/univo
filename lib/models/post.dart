import 'package:cloud_firestore/cloud_firestore.dart';

//Class representing a Post
class Post {
  final String id; // Unique identifier for the post.
  final String userId; // ID of the user who created the post.
  final String content; // The content of the post.
  final DateTime createdAt; // Timestamp of when the post was created.
  final int likes; // Number of likes on the post.
  final bool isLiked; // Whether the current user liked the post.
  final List<Map<String, String>> comments; // List of comments on the post.
  final String? mediaUrl; // Optional media URL associated with the post.
  final List<String> keywords; // List of keywords extracted from the content.
  final String status; // Status of the post, e.g., active, archived.

  // Constructor for creating a Post object with required and optional fields.
  Post({
    required this.id,
    required this.userId,
    required this.content,
    required this.createdAt,
    this.likes = 0,
    this.isLiked = false,
    this.comments = const [],
    this.mediaUrl,
    required this.keywords,
    this.status = "active",
  });

  // Static method to generate keywords from the content of a post.
  static List<String> generateKeywords(String content) {
    return content
        .toLowerCase()
        .split(RegExp(r'\s+')) // Split content into words by whitespace.
        .where((word) => word.isNotEmpty) // Remove any empty words.
        .toList();
  }

  // Converts the Post object into a map for storing in Firestore.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'likes': likes,
      'isLiked': isLiked,
      'comments': comments,
      'mediaUrl': mediaUrl,
      'keywords': keywords,
      'status': status,
    };
  }

  // Factory constructor to create a Post object from a Firestore document map.
  factory Post.fromMap(Map<String, dynamic> map, String currentUserId) {
    final List likedBy =
        map['likedBy'] ?? []; // List of users who liked the post.
    final List<dynamic> commentsData = map['comments'] ?? [];
    final List<dynamic> keywordsData = map['keywords'] ?? [];

    return Post(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      content: map['content'] ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.parse(map['createdAt']),
      likes: map['likes'] ?? 0,
      isLiked: likedBy
          .contains(currentUserId), // Check if the user ID is in likedBy.
      comments: commentsData.map((e) => Map<String, String>.from(e)).toList(),
      mediaUrl: map['mediaUrl'],
      keywords: List<String>.from(keywordsData), // Parse keywords from the map.
      status: map['status'] ?? "active",
    );
  }
}
