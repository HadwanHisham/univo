import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/activity.dart';
import '../models/post.dart';
import '../models/reply.dart';

/// The in-app inbox behind the bell: "Kind Panda 18 replied to your post".
///
/// There is no server code (that needs Firebase's paid plan), so the person
/// who acts writes the note into the other person's inbox. The security
/// rules check each note against the real reply, like or best answer, so
/// nobody can fake one. Notes are best-effort: if one fails, the reply or
/// like itself still counts, and nothing is shown to the user.
class ActivityRepository {
  ActivityRepository._();
  static final instance = ActivityRepository._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _inbox(String uid) =>
      _db.collection('users').doc(uid).collection('activity');

  // ---- Reading your own inbox ----

  Stream<List<ActivityItem>> items(String uid) => _inbox(uid)
      .orderBy('createdAt', descending: true)
      .limit(80)
      .snapshots()
      .map((snap) => snap.docs.map(ActivityItem.fromDoc).nonNulls.toList());

  /// How many unread notes there are, for the dot on the bell.
  Stream<int> unreadCount(String uid) => _inbox(uid)
      .where('read', isEqualTo: false)
      .limit(99)
      .snapshots()
      .map((snap) => snap.size);

  Future<void> markAllRead(String uid, Iterable<String> ids) async {
    if (ids.isEmpty) return;
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_inbox(uid).doc(id), {'read': true});
    }
    await batch.commit();
  }

  // ---- Telling someone else ----

  /// After [reply] was added under [post]: tells the person it answers, and
  /// the post's author (once each, never yourself).
  void replied({
    required Post post,
    required Reply reply,
    required String? replyToAuthorId,
  }) {
    final me = reply.authorId;
    final note = {
      'postId': post.id,
      'replyId': reply.id,
      'actorId': me,
      'actorName': reply.authorName,
      'snippet': snippetOf(reply.text),
      'count': 1,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (replyToAuthorId != null && replyToAuthorId != me) {
      _send(
          replyToAuthorId, 'r_${reply.id}', {...note, 'type': 'replyToReply'});
    }
    if (post.authorId != me && post.authorId != replyToAuthorId) {
      _send(post.authorId, 'r_${reply.id}', {...note, 'type': 'reply'});
    }
  }

  /// After the asker of [post] picked [reply] as the best answer.
  void pickedBest({
    required Post post,
    required Reply reply,
    required String askerName,
  }) {
    if (reply.authorId == post.authorId) return;
    _send(reply.authorId, 'b_${post.id}', {
      'type': 'best',
      'postId': post.id,
      'replyId': reply.id,
      'actorId': post.authorId,
      'actorName': askerName,
      'snippet': snippetOf(reply.text),
      'count': 1,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// After [uid] liked [post]. One note per post, updated by each new like,
  /// so the author sees "Kind Panda 18 and 4 others liked your post".
  void liked({
    required Post post,
    required String uid,
    required String nickname,
  }) {
    if (post.authorId == uid) return;
    final count = {...post.likedBy, uid}.length;
    _send(post.authorId, 'l_${post.id}', {
      'type': 'like',
      'postId': post.id,
      'replyId': null,
      'actorId': uid,
      'actorName': nickname,
      'snippet': snippetOf(post.text.isEmpty ? 'your photo' : post.text),
      'count': count,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Fire and forget: the write is queued (it also works offline) and a
  /// refusal is ignored.
  void _send(String uid, String id, Map<String, dynamic> note) {
    unawaited(_inbox(uid).doc(id).set(note).catchError((_) {}));
  }
}
