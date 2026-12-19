import 'package:cloud_firestore/cloud_firestore.dart';

/// What happened, for one line in the Activity screen.
enum ActivityType {
  /// Someone replied to (or answered) your post.
  reply,

  /// Someone replied to your reply.
  replyToReply,

  /// The asker picked your answer as the best one.
  best,

  /// People liked your post (one line per post, kept up to date).
  like,
}

/// One item in a user's inbox, stored in `users/{uid}/activity/{id}`.
/// Only the owner can read it; the rules check that whoever wrote it really
/// did the thing it describes.
class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.type,
    required this.postId,
    required this.actorName,
    required this.snippet,
    required this.count,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final ActivityType type;
  final String postId;

  /// The nickname of whoever replied, liked or picked.
  final String actorName;

  /// A short quote: the reply, or the start of your post.
  final String snippet;

  /// For likes: how many people had liked the post at that moment.
  final int count;
  final bool read;
  final DateTime createdAt;

  static const types = {
    'reply': ActivityType.reply,
    'replyToReply': ActivityType.replyToReply,
    'best': ActivityType.best,
    'like': ActivityType.like,
  };

  /// Null for a type this version of the app doesn't know.
  static ActivityItem? fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final type = types[d['type']];
    if (type == null) return null;
    return ActivityItem(
      id: doc.id,
      type: type,
      postId: d['postId'] as String? ?? '',
      actorName: d['actorName'] as String? ?? 'Someone',
      snippet: d['snippet'] as String? ?? '',
      count: (d['count'] as num?)?.toInt() ?? 1,
      read: d['read'] == true,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// The sentence after the nickname, e.g. "replied to your post".
  String get action => switch (type) {
        ActivityType.reply => 'replied to your post',
        ActivityType.replyToReply => 'replied to you',
        ActivityType.best => 'picked your answer as the best',
        ActivityType.like => count <= 1
            ? 'liked your post'
            : count == 2
                ? 'and 1 other liked your post'
                : 'and ${count - 1} others liked your post',
      };
}

/// Shortens text for an inbox line: one line of words, at most [max] chars.
String snippetOf(String text, {int max = 120}) {
  final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return flat.length <= max
      ? flat
      : '${flat.substring(0, max - 1).trimRight()}…';
}
