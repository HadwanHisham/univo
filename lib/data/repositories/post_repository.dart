import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post.dart';
import '../models/reply.dart';

enum FeedSort { latest, top }

class PostRepository {
  PostRepository._();
  static final instance = PostRepository._();

  final _db = FirebaseFirestore.instance;
  static const _pageSize = 100;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');
  CollectionReference<Map<String, dynamic>> _replies(String postId) =>
      _posts.doc(postId).collection('replies');

  List<Post> _toPosts(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map(Post.fromDoc).toList();

  // ---- Reading ----

  /// Approved posts, newest first, optionally for one topic.
  /// "Top" re-orders the most recent posts by likes.
  Stream<List<Post>> feed({String? topic, FeedSort sort = FeedSort.latest}) {
    Query<Map<String, dynamic>> query =
        _posts.where('status', isEqualTo: PostStatus.approved);
    if (topic != null) query = query.where('topic', isEqualTo: topic);
    return query
        .orderBy('createdAt', descending: true)
        .limit(_pageSize)
        .snapshots()
        .map((snap) {
      final posts = _toPosts(snap);
      if (sort == FeedSort.top) {
        posts.sort((a, b) => b.likeCount.compareTo(a.likeCount));
      }
      return posts;
    });
  }

  /// All of one user's posts, including ones waiting for review.
  Stream<List<Post>> byAuthor(String uid) => _posts
      .where('authorId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(_toPosts);

  Stream<Post?> watch(String postId) => _posts
      .doc(postId)
      .snapshots()
      .map((doc) => doc.exists ? Post.fromDoc(doc) : null);

  /// Approved posts containing every word of [query].
  Future<List<Post>> search(String query) async {
    final words = Post.keywordsFor(query);
    if (words.isEmpty) return [];
    final snap = await _posts
        .where('keywords', arrayContains: words.first)
        .where('status', isEqualTo: PostStatus.approved)
        .limit(_pageSize)
        .get();
    final results = _toPosts(snap).where((p) {
      final keywords = Post.keywordsFor(p.text);
      return words.every(keywords.contains);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return results;
  }

  // ---- Writing ----

  /// Text-only posts go live straight away; posts with a photo wait for a
  /// moderator. The rules enforce this, and that [authorName] is the
  /// author's own nickname.
  Future<void> create({
    required String authorId,
    required String authorName,
    required String topic,
    required String text,
    String? image,
  }) =>
      _posts.add({
        'authorId': authorId,
        'authorName': authorName,
        'topic': topic,
        'text': text,
        'image': image,
        'keywords': Post.keywordsFor(text),
        'status': image == null ? PostStatus.approved : PostStatus.pending,
        'likedBy': <String>[],
        'replyCount': 0,
        'bestReplyId': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> setLiked(String postId, String uid, bool liked) =>
      _posts.doc(postId).update({
        'likedBy': liked
            ? FieldValue.arrayUnion([uid])
            : FieldValue.arrayRemove([uid]),
      });

  /// Deletes a post and its replies.
  Future<void> delete(String postId) async {
    final batch = _db.batch();
    final replies = await _replies(postId).get();
    for (final reply in replies.docs) {
      batch.delete(reply.reference);
    }
    batch.delete(_posts.doc(postId));
    await batch.commit();
  }

  // ---- Replies and answers ----

  Stream<List<Reply>> replies(String postId) => _replies(postId)
      .orderBy('createdAt')
      .snapshots()
      .map((snap) => snap.docs.map(Reply.fromDoc).toList());

  Future<void> addReply({
    required String postId,
    required String authorId,
    required String authorName,
    required String text,
  }) {
    final batch = _db.batch()
      ..set(_replies(postId).doc(), {
        'authorId': authorId,
        'authorName': authorName,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..update(_posts.doc(postId), {'replyCount': FieldValue.increment(1)});
    return batch.commit();
  }

  Future<void> deleteReply(Post post, String replyId) {
    final batch = _db.batch()
      ..delete(_replies(post.id).doc(replyId))
      ..update(_posts.doc(post.id), {
        'replyCount': FieldValue.increment(-1),
        if (post.bestReplyId == replyId) 'bestReplyId': null,
      });
    return batch.commit();
  }

  /// Q&A only: the asker marks (or clears, with null) the best answer.
  Future<void> setBestReply(String postId, String? replyId) =>
      _posts.doc(postId).update({'bestReplyId': replyId});
}
