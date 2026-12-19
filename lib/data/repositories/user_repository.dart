import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/nickname.dart';

/// Accounts are split in two documents so anonymity is enforced by the rules:
/// - `profiles/{uid}`: public, only the random nickname.
/// - `users/{uid}`: private (owner and admins), admin flag and saved posts.
class UserRepository {
  UserRepository._();
  static final instance = UserRepository._();

  final _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _profile(String uid) =>
      _db.collection('profiles').doc(uid);
  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  /// Creates the profile (with a new random nickname) and the private
  /// account document the first time someone signs in.
  Future<void> ensureAccount(String uid) async {
    final user = await _user(uid).get();
    if (!user.exists) {
      await _user(uid).set({
        'isAdmin': false,
        'savedPosts': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    final profile = await _profile(uid).get();
    if (!profile.exists) {
      await _profile(uid).set({
        'nickname': Nickname.random(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<String?> nickname(String uid) =>
      _profile(uid).snapshots().map((d) => d.data()?['nickname'] as String?);

  /// The private account: admin flag and saved posts.
  Stream<({bool isAdmin, List<String> saved})> account(String uid) =>
      _user(uid).snapshots().map((d) {
        final data = d.data() ?? const {};
        return (
          isAdmin: data['isAdmin'] == true,
          saved: List<String>.from(data['savedPosts'] as List? ?? const []),
        );
      });

  Future<void> setSaved(String uid, String postId, bool saved) =>
      _user(uid).update({
        'savedPosts': saved
            ? FieldValue.arrayUnion([postId])
            : FieldValue.arrayRemove([postId]),
      });

  // ---- Admin team (admins only) ----

  Future<String?> findUidByNickname(String nickname) async {
    final match = await _db
        .collection('profiles')
        .where('nickname', isEqualTo: nickname.trim())
        .limit(1)
        .get();
    return match.docs.isEmpty ? null : match.docs.first.id;
  }

  /// Admins as (uid, nickname) pairs.
  Stream<List<({String uid, String nickname})>> admins() => _db
          .collection('users')
          .where('isAdmin', isEqualTo: true)
          .snapshots()
          .asyncMap((snap) async {
        final profiles =
            await Future.wait(snap.docs.map((d) => _profile(d.id).get()));
        return [
          for (final p in profiles)
            (uid: p.id, nickname: p.data()?['nickname'] as String? ?? p.id),
        ];
      });

  Future<void> setAdmin(String uid, bool isAdmin) =>
      _user(uid).update({'isAdmin': isAdmin});
}
