import 'package:beyond_word/models/report.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:beyond_word/models/post.dart';

class PostService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Fetch Posts in Real-Time//
  //Stream<List<Post>> fetchPosts(String currentUserId) {
  // return _firestore.collection('posts').snapshots().map((snapshot) {
  //  return snapshot.docs.map((doc) {
  // final data = doc.data();
  // return Post.fromMap(data, currentUserId);
  //}).toList();
  //});
  //}

// Fetch a Single Post by ID
  Stream<Post> fetchPostById(String postId, {String? currentUserId}) {
    return _firestore.collection('posts').doc(postId).snapshots().map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Post.fromMap(data, currentUserId ?? "");
    });
  }

  // Add a New Post
  Future<void> addPost({
    required String content,
    required String userId,
    String? mediaUrl,
  }) async {
    try {
      final postId = FirebaseFirestore.instance.collection('posts').doc().id;
      final keywords = Post.generateKeywords(
          content); // Call generateKeywords from the Post model

      final newPost = Post(
        id: postId,
        userId: userId,
        content: content,
        createdAt: DateTime.now(),
        likes: 0,
        isLiked: false,
        comments: [],
        mediaUrl: mediaUrl,
        keywords: keywords,
        status:
            (mediaUrl != null && mediaUrl.isNotEmpty) ? "pending" : "approved",
      );

      // Save the post to Firestore
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .set(newPost.toMap());
    } catch (e) {
      print("Error adding post: $e");
      throw Exception("Failed to add post. Please try again.");
    }
  }

  // Toggle Like on Post
  Future<void> toggleLikePost(String postId, String userId) async {
    try {
      DocumentReference postRef = _firestore.collection('posts').doc(postId);
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(postRef);
        if (!snapshot.exists) throw Exception("Post does not exist.");
        final data = snapshot.data() as Map<String, dynamic>? ?? {};
        int currentLikes = data['likes'] ?? 0;
        List likedBy = data['likedBy'] ?? [];
        if (likedBy.contains(userId)) {
          transaction.update(postRef, {
            'likes': currentLikes > 0 ? currentLikes - 1 : 0,
            'likedBy': FieldValue.arrayRemove([userId]),
          });
        } else {
          transaction.update(postRef, {
            'likes': currentLikes + 1,
            'likedBy': FieldValue.arrayUnion([userId]),
          });
        }
      });
      print("Like toggled successfully for post: $postId");
    } catch (e) {
      print("Error toggling like: $e");
      throw Exception("Failed to toggle like. Please try again.");
    }
  }

  // Add Comment to Post
  Future<void> addComment(String postId, String comment) async {
    try {
      final newComment = {
        'id': FirebaseFirestore.instance.collection('posts').doc().id,
        'comment': comment,
        'createdAt': DateTime.now().toIso8601String(),
      };
      await FirebaseFirestore.instance.collection('posts').doc(postId).update({
        'comments': FieldValue.arrayUnion([newComment]),
      });
    } catch (e) {
      print("Error adding comment: $e");
      throw Exception("Failed to add comment.");
    }
  }

  Future<Post?> fetchPostByIdOnce(String postId, String currentUserId) async {
    try {
      final doc = await _firestore.collection('posts').doc(postId).get();
      if (!doc.exists) {
        print("Post not found: $postId");
        return null;
      }
      final data = doc.data() as Map<String, dynamic>;
      print("Fetched post data: $data");
      return Post.fromMap(data, currentUserId);
    } catch (e) {
      print("Error fetching post: $e");
      return null;
    }
  }

  // Fetch user's posts with optional status filtering
  Stream<List<Post>> fetchUserPosts(String currentUserId,
      {String? status, List<String>? statuses}) {
    var query = _firestore
        .collection('posts')
        .where('userId', isEqualTo: currentUserId);

    // Apply filters if a specific status or multiple statuses are provided
    if (status != null) {
      query = query.where('status', isEqualTo: status);
    } else if (statuses != null) {
      query = query.where('status', whereIn: statuses);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Post.fromMap(data, currentUserId);
      }).toList();
    });
  }

  Future<void> deletePost(String postId) async {
    try {
      await _firestore.collection('posts').doc(postId).delete();
      print("Post deleted successfully: $postId");
    } catch (e) {
      print("Error deleting post: $e");
      throw Exception("Failed to delete post.");
    }
  }

  // Save or Unsave a Post
  Future<void> toggleSavePost(String postId, String userId) async {
    try {
      DocumentReference userRef = _firestore.collection('users').doc(userId);

      await _firestore.runTransaction((transaction) async {
        DocumentSnapshot snapshot = await transaction.get(userRef);

        if (!snapshot.exists) {
          throw Exception("User does not exist.");
        }

        // Handle Firestore fields with null safety
        final data = snapshot.data() as Map<String, dynamic>? ?? {};
        List savedPosts = data['savedPosts'] ?? [];

        if (savedPosts.contains(postId)) {
          // Unsave post
          transaction.update(userRef, {
            'savedPosts': FieldValue.arrayRemove([postId]),
          });
        } else {
          // Save post
          transaction.update(userRef, {
            'savedPosts': FieldValue.arrayUnion([postId]),
          });
        }
      });

      print("Save toggled successfully for post: $postId");
    } catch (e) {
      print("Error toggling save: $e");
      throw Exception("Failed to toggle save. Please try again.");
    }
  }

  // Fetch Saved Posts
  Stream<List<Post>> fetchSavedPosts(String currentUserId) {
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .snapshots()
        .asyncMap((snapshot) async {
      if (!snapshot.exists) return [];
      final data = snapshot.data() as Map<String, dynamic>;
      final savedPostIds = List<String>.from(data['savedPosts'] ?? []);
      if (savedPostIds.isEmpty) return [];
      final postsSnapshot = await _firestore
          .collection('posts')
          .where(FieldPath.documentId, whereIn: savedPostIds)
          .get();
      return postsSnapshot.docs.map((doc) {
        final postData = doc.data();
        return Post.fromMap(postData, currentUserId);
      }).toList();
    });
  }

  Future<List<String>> fetchSavedPostIds(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      return List<String>.from(userDoc.data()?['savedPosts'] ?? []);
    } catch (e) {
      print("Error fetching saved post IDs: $e");
      return [];
    }
  }

  // Approve Post
  Future<void> approvePost(String postId) async {
    try {
      await _firestore.collection('posts').doc(postId).update({
        'status': 'approved',
      });
    } catch (e) {
      print("Error approving post: $e");
      throw Exception("Failed to approve post.");
    }
  }

// Reject Post
  Future<void> rejectPost(String postId) async {
    try {
      await _firestore.collection('posts').doc(postId).delete();
      print("Post rejected and deleted: $postId");
    } catch (e) {
      print("Error rejecting post: $e");
      throw Exception("Failed to reject post.");
    }
  }

// Mark Report as Solved
  Future<void> markReportAsSolved(String reportId) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'status': 'Solved',
      });
    } catch (e) {
      print("Error marking report as solved: $e");
      throw Exception("Failed to mark report as solved.");
    }
  }

// Delete Report
  Future<void> deleteReport(String reportId) async {
    try {
      await _firestore.collection('reports').doc(reportId).delete();
      print("Report deleted: $reportId");
    } catch (e) {
      print("Error deleting report: $e");
      throw Exception("Failed to delete report.");
    }
  }

  // Blur Post
  Future<void> blurPost(String postId) async {
    try {
      await _firestore.collection('posts').doc(postId).update({
        'status': 'removed',
      });
    } catch (e) {
      print("Error blurring post: $e");
      throw Exception("Failed to blur post.");
    }
  }

  // Fetch all posts
  //Stream<List<Post>> fetchAllPosts() {
  //return _firestore.collection('posts').snapshots().map((snapshot) {
  //return snapshot.docs.map((doc) {
  // final data = doc.data();
  //return Post.fromMap(data, ""); // Use an empty string for currentUserId
  //}).toList();
  //});
  //}

  // Fetch Pending Posts
  Stream<List<Post>> fetchPendingPosts() {
    return _firestore
        .collection('posts')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Post.fromMap(data, "");
      }).toList();
    });
  }

  // Fetch all reports
  Stream<List<Report>> fetchReports() {
    return _firestore.collection('reports').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Report.fromMap({...data, 'id': doc.id}); // Include doc ID
      }).toList();
    });
  }

  // Update the status of a report
  Future<void> updateReportStatus(String reportId, String newStatus) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'status': newStatus,
      });
      print("Report status updated to $newStatus for report ID: $reportId");
    } catch (e) {
      print("Error updating report status: $e");
      throw Exception("Failed to update report status.");
    }
  }

  // Fetch Reports by Status
  Stream<List<Report>> fetchReportsByStatus(String status) {
    return _firestore
        .collection('reports')
        .where('status', isEqualTo: status)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Report.fromMap({...data, 'id': doc.id});
      }).toList();
    });
  }

  // Fetch Approved Posts
  Stream<List<Post>> fetchApprovedPosts({String? currentUserId}) {
    return _firestore
        .collection('posts')
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Post.fromMap(data, currentUserId ?? "");
      }).toList();
    });
  }
}
