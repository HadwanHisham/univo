import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post.dart';
import '../models/reply.dart';
import 'activity_repository.dart';

enum FeedSort {
  latest('Latest'),
  hot('Hot this week'),
  top('Most liked');

  const FeedSort(this.label);
  final String label;
}

/// Orders posts for "Hot this week": liveliest first, newest breaks ties.
List<Post> sortHot(List<Post> posts) => [...posts]..sort((a, b) {
    final byScore = b.hotScore.compareTo(a.hotScore);
    return byScore != 0 ? byScore : b.createdAt.compareTo(a.createdAt);
  });

class PostRepository {
  PostRepository._();
  static final instance = PostRepository._();

  final _db = FirebaseFirestore.instance;
  static const _pageSize = 100;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');
  CollectionReference<Map<String, dynamic>> _replies(String postId) =>
      _posts.doc(postId).collection('replies');
  DocumentReference<Map<String, dynamic>> _vote(String postId, String uid) =>
      _posts.doc(postId).collection('votes').doc(uid);

  List<Post> _toPosts(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map(Post.fromDoc).toList();

  // ---- Reading ----

  /// Approved posts, newest first, optionally for one topic or one
  /// kulliyyah/mahallah. "Most liked" re-orders the most recent posts by
  /// likes; "Hot this week" takes the last 7 days and puts the liveliest
  /// first.
  Stream<List<Post>> feed({
    String? topic,
    String? place,
    FeedSort sort = FeedSort.latest,
  }) {
    Query<Map<String, dynamic>> query =
        _posts.where('status', isEqualTo: PostStatus.approved);
    if (topic != null) query = query.where('topic', isEqualTo: topic);
    if (place != null) query = query.where('place', isEqualTo: place);
    if (sort == FeedSort.hot) {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      query = query.where('createdAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo));
    }
    return query
        .orderBy('createdAt', descending: true)
        .limit(_pageSize)
        .snapshots()
        .map((snap) {
      final posts = _toPosts(snap);
      return switch (sort) {
        FeedSort.latest => posts,
        FeedSort.hot => sortHot(posts),
        FeedSort.top => posts
          ..sort((a, b) => b.likeCount.compareTo(a.likeCount)),
      };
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
    String? place,
    List<String>? poll,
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
        'place': place,
        'poll': poll,
        'pollVotes': poll == null
            ? null
            : {for (var i = 0; i < poll.length; i++) '$i': 0},
        'createdAt': FieldValue.serverTimestamp(),
      });

  /// Likes or unlikes. A new like also drops a note in the author's inbox.
  Future<void> setLiked(Post post,
      {required String uid, required String nickname, required bool liked}) {
    final done = _posts.doc(post.id).update({
      'likedBy':
          liked ? FieldValue.arrayUnion([uid]) : FieldValue.arrayRemove([uid]),
    });
    if (liked) {
      ActivityRepository.instance
          .liked(post: post, uid: uid, nickname: nickname);
    }
    return done;
  }

  // ---- Polls ----

  /// Which option [uid] picked (0-based), or null if they haven't voted.
  /// Only the voter can read this.
  Stream<int?> myVote(String postId, String uid) => _vote(postId, uid)
      .snapshots()
      .map((d) => (d.data()?['option'] as num?)?.toInt());

  /// One vote per person, final. The private vote and the public count are
  /// written together; the rules check they match.
  Future<void> vote(String postId, String uid, int option) {
    final batch = _db.batch()
      ..set(_vote(postId, uid), {
        'option': option,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..update(_posts.doc(postId), {
        'pollVotes.$option': FieldValue.increment(1),
      });
    return batch.commit();
  }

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

  /// Adds a reply to [post], or (with [replyTo]) to one of its replies.
  /// Tells the people it concerns through their Activity inbox.
  Future<void> addReply({
    required Post post,
    required String authorId,
    required String authorName,
    required String text,
    Reply? replyTo,
  }) {
    final ref = _replies(post.id).doc();
    final reply = Reply(
      id: ref.id,
      authorId: authorId,
      authorName: authorName,
      text: text,
      createdAt: DateTime.now(),
      parentId: replyTo?.threadId,
      replyToId: replyTo?.id,
      replyToName: replyTo?.authorName,
    );
    final batch = _db.batch()
      ..set(ref, {
        'authorId': authorId,
        'authorName': authorName,
        'text': text,
        'parentId': reply.parentId,
        'replyToId': reply.replyToId,
        'replyToName': reply.replyToName,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..update(_posts.doc(post.id), {'replyCount': FieldValue.increment(1)});
    final done = batch.commit();
    // Queued after the reply, so the rules can already see it.
    ActivityRepository.instance
        .replied(post: post, reply: reply, replyToAuthorId: replyTo?.authorId);
    return done;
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
  /// Picking one tells its author.
  Future<void> setBestReply(Post post, Reply? reply,
      {required String askerName}) {
    final done = _posts.doc(post.id).update({'bestReplyId': reply?.id});
    if (reply != null) {
      ActivityRepository.instance
          .pickedBest(post: post, reply: reply, askerName: askerName);
    }
    return done;
  }
}
