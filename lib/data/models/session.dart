/// Everything the app knows about the signed-in user.
///
/// Public: [nickname] (in `profiles/{uid}`, visible to other students).
/// Private: [isAdmin] and [savedPostIds] (in `users/{uid}`, only the user
/// and admins can read it). No email or real name is stored in Firestore.
class Session {
  const Session({
    required this.uid,
    required this.nickname,
    required this.isAdmin,
    required this.savedPostIds,
  });

  final String uid;
  final String nickname;
  final bool isAdmin;
  final List<String> savedPostIds;

  bool hasSaved(String postId) => savedPostIds.contains(postId);
}
