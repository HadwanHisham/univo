import 'package:firebase_auth/firebase_auth.dart';

// Utility function to get the current user's ID
String? getCurrentUserId() {
  return FirebaseAuth.instance.currentUser?.uid;
}
