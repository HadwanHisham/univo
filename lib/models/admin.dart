// A class representing an Admin user
class Admin {
  final String userId; // Unique identifier for the admin user.
  final String username; // Username of the admin user.
  final bool isAdmin; // Boolean flag to indicate admin status.

  // Constructor for creating an Admin object.
  Admin({
    required this.userId,
    required this.username,
    required this.isAdmin,
  });

  // Factory constructor to create an Admin object from a map (e.g., Firestore document).
  factory Admin.fromMap(Map<String, dynamic> map) {
    return Admin(
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      isAdmin: map['isAdmin'] ?? false,
    );
  }

  // Converts the Admin object into a map for storing in Firestore.
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'isAdmin': isAdmin,
    };
  }
}
