import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post.dart';
import '../models/report.dart';

/// Reporting (anyone) and moderation (admins only, enforced by the rules).
class ModerationRepository {
  ModerationRepository._();
  static final instance = ModerationRepository._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');
  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  Future<void> report({
    required String postId,
    required String reporterId,
    required ReportReason reason,
  }) =>
      _reports.add({
        'postId': postId,
        'reporterId': reporterId,
        'reason': reason.id,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });

  /// Photo posts waiting for review, oldest first.
  Stream<List<Post>> pendingPosts() => _posts
      .where('status', isEqualTo: PostStatus.pending)
      .snapshots()
      .map((snap) => snap.docs.map(Post.fromDoc).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt)));

  Stream<List<Report>> openReports() => _reports
      .where('status', isEqualTo: 'open')
      .snapshots()
      .map((snap) => snap.docs.map(Report.fromDoc).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  Future<void> setStatus(String postId, String status) =>
      _posts.doc(postId).update({'status': status});

  /// Hides a reported post and closes every open report about it.
  Future<void> removeReportedPost(String postId) async {
    final batch = _db.batch()
      ..update(_posts.doc(postId), {'status': PostStatus.removed});
    await _closeReportsFor(postId, batch);
    await batch.commit();
  }

  /// Keeps the post and closes every open report about it.
  Future<void> dismissReports(String postId) async {
    final batch = _db.batch();
    await _closeReportsFor(postId, batch);
    await batch.commit();
  }

  Future<void> _closeReportsFor(String postId, WriteBatch batch) async {
    final open = await _reports
        .where('postId', isEqualTo: postId)
        .where('status', isEqualTo: 'open')
        .get();
    for (final report in open.docs) {
      batch.update(report.reference, {'status': 'resolved'});
    }
  }
}
