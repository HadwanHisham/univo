class UserModel {
  final String userId;
  final String email;
  final bool isAdmin;

  UserModel({
    required this.userId,
    required this.email,
    this.isAdmin = false, // Default to non-admin
  });

  // Convert Firestore document to UserModel object
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      userId: map['userId'] ?? '',
      email: map['email'] ?? '',
      isAdmin: map['isAdmin'] ?? false,
    );
  }

  // Convert UserModel object to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'email': email,
      'isAdmin': isAdmin,
    };
  }
}
