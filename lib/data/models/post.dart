import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/places.dart';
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
    this.place,
    this.poll,
    this.pollVotes = const [],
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

  /// Optional kulliyyah or mahallah tag (an id from [Places]).
  final String? place;

  /// Poll options (2 to 4), or null when the post has no poll.
  final List<String>? poll;

  /// Votes per option, same order as [poll]. Who voted for what is private:
  /// each vote is stored where only its voter can read it.
  final List<int> pollVotes;

  bool get hasPoll => poll != null;
  int get totalVotes => pollVotes.fold(0, (total, n) => total + n);
  Place? get placeTag => Places.byId(place);

  /// How lively a post is, for "Hot this week": replies count double
  /// (a conversation beats a tap), poll votes count half.
  double get hotScore => likeCount + 2 * replyCount + totalVotes / 2;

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
      place: d['place'] as String?,
      poll: (d['poll'] as List?)?.cast<String>(),
      pollVotes: _votes(d['pollVotes'], (d['poll'] as List?)?.length ?? 0),
    );
  }

  /// Firestore keeps votes as a map {"0": 3, "1": 5} so each vote can be a
  /// simple increment. Turns it into a list in option order.
  static List<int> _votes(Object? raw, int options) {
    final map = raw is Map ? raw : const {};
    return [
      for (var i = 0; i < options; i++) (map['$i'] as num?)?.toInt() ?? 0,
    ];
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
