import 'package:cloud_firestore/cloud_firestore.dart';

/// A reply (or, under a Q&A post, an answer). Stored in `posts/{id}/replies`.
///
/// Replies are one level deep, like Instagram: a reply to a reply hangs
/// under the same top-level reply ([parentId]) and names who it answers
/// ([replyToName]).
class Reply {
  const Reply({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.parentId,
    this.replyToId,
    this.replyToName,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String text;
  final DateTime createdAt;

  /// The top-level reply this one sits under, or null for a top-level reply.
  final String? parentId;

  /// The exact reply being answered (the parent or one of its replies).
  final String? replyToId;

  /// That reply's author nickname, shown as "@Kind Panda 18".
  final String? replyToName;

  bool get isTopLevel => parentId == null;

  /// Where a reply to *this* reply goes: under this one's top-level reply.
  String get threadId => parentId ?? id;

  factory Reply.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Reply(
      id: doc.id,
      authorId: d['authorId'] as String? ?? '',
      authorName: d['authorName'] as String? ?? 'Anonymous',
      text: d['text'] as String? ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      parentId: d['parentId'] as String?,
      replyToId: d['replyToId'] as String?,
      replyToName: d['replyToName'] as String?,
    );
  }
}

/// A top-level reply and the replies under it, oldest first.
typedef ReplyThread = ({Reply reply, List<Reply> children});

/// Groups a flat, oldest-first list of replies into threads. The best answer
/// (if any) is pinned first. A reply whose parent was deleted is shown as a
/// top-level reply so it never disappears.
List<ReplyThread> buildThreads(List<Reply> replies, {String? bestReplyId}) {
  final ids = {for (final r in replies) r.id};
  final children = <String, List<Reply>>{};
  final top = <Reply>[];
  for (final r in replies) {
    final parent = r.parentId;
    if (parent != null && ids.contains(parent)) {
      (children[parent] ??= []).add(r);
    } else {
      top.add(r);
    }
  }
  final best = top.indexWhere((r) => r.id == bestReplyId);
  if (best > 0) top.insert(0, top.removeAt(best));
  return [
    for (final r in top) (reply: r, children: children[r.id] ?? const [])
  ];
}
