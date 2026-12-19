import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/topics.dart';

abstract final class PostStatus {
  /// Visible to everyone.
  static const approved = 'approved';

  /// Has a photo and waits for a moderator. Only the author and admins see it.
  static const pending = 'pending';

  /// Hidden by a moderator after a report.
  static const removed = 'removed';
}

/// A post in the feed. Stored in the `posts` collection; field names match
/// the Firestore security rules.
class Post {
  const Post({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.topic,
    required this.text,
    required this.image,
    required this.status,
    required this.createdAt,
    required this.likedBy,
    required this.replyCount,
    required this.bestReplyId,
  });

  final String id;
  final String authorId;

  /// The author's random nickname (never a real name or email).
  final String authorName;
  final String topic;
  final String text;

  /// Compressed JPEG as a data URI, or null.
  final String? image;
  final String status;
  final DateTime createdAt;
  final List<String> likedBy;
  final int replyCount;

  /// For Q&A posts: the reply the asker marked as the best answer.
  final String? bestReplyId;

  int get likeCount => likedBy.length;
  bool isLikedBy(String uid) => likedBy.contains(uid);
  bool isAuthor(String uid) => authorId == uid;
  bool get isQuestion => topic == Topics.askId;
  bool get isApproved => status == PostStatus.approved;
  bool get isPending => status == PostStatus.pending;
  bool get isRemoved => status == PostStatus.removed;

  factory Post.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Post(
      id: doc.id,
      authorId: d['authorId'] as String? ?? '',
      authorName: d['authorName'] as String? ?? 'Anonymous',
      topic: d['topic'] as String? ?? Topics.all.first.id,
      text: d['text'] as String? ?? '',
      image: d['image'] as String?,
      status: d['status'] as String? ?? PostStatus.approved,
      // A just-written post has no server time yet; show it as "now".
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      likedBy: List<String>.from(d['likedBy'] as List? ?? const []),
      replyCount: (d['replyCount'] as num?)?.toInt() ?? 0,
      bestReplyId: d['bestReplyId'] as String?,
    );
  }

  /// Lower-case words used for search (array-contains queries).
  static List<String> keywordsFor(String text) {
    final words = text
        .toLowerCase()
        .split(RegExp(r"[^\p{L}\p{N}']+", unicode: true))
        .map((w) => w.replaceAll("'", ''))
        .where((w) => w.length >= 2);
    return words.toSet().take(60).toList();
  }
}
