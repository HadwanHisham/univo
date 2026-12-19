import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/material.dart';
import 'package:beyond_word/screens/shared/login.dart'; // Import LoginScreen

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Check if Current User is Admin
  Future<bool> isAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final userDoc =
            await _firestore.collection('users').doc(user.uid).get();
        return userDoc.data()?['isAdmin'] ?? false;
      }
      return false; // Default to non-admin if no user is logged in
    } catch (e) {
      print("Error checking admin status: $e");
      return false; // Handle as non-admin in case of error
    }
  }

  // Register with Email and Password and Add to Firestore
  Future<User?> registerWithEmailAndPassword(
      String email, String password) async {
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user;
      if (user != null) {
        // Save user info to Firestore
        await _firestore.collection('users').doc(user.uid).set({
          'userId': user.uid,
          'email': email,
          'isAdmin': false, // Default to non-admin
        });
      }

      print("Registration successful: ${userCredential.user}");
      return user;
    } on FirebaseAuthException catch (e) {
      print("Registration error: ${e.code}");
      throw _handleFirebaseAuthException(e);
    } catch (e) {
      print("Unexpected error during registration: $e");
      throw "An unexpected error occurred. Please try again.";
    }
  }

  // Make User an Admin
  Future<void> makeAdmin(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isAdmin': true,
      });
      print("User $userId is now an admin.");
    } catch (e) {
      print("Error making user admin: $e");
      throw Exception("Failed to update admin status.");
    }
  }

  // Login with Email and Password
  Future<User?> loginWithEmailAndPassword(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      print("Email login successful: ${userCredential.user}");
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      print("Email login error: ${e.code}");
      throw _handleFirebaseAuthException(e);
    } catch (e) {
      print("Unexpected error during email login: $e");
      throw "An unexpected error occurred. Please try again.";
    }
  }

  // Google Sign-In
  Future<User?> loginWithGoogle() async {
    try {
      // Sign out any previously signed-in user to force account picker
      await _googleSignIn.signOut();

      // Trigger the Google Sign-In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        print("Google Sign-In canceled.");
        throw "Google Sign-In was canceled.";
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        // Check if user exists in Firestore, else create
        final userDoc =
            await _firestore.collection('users').doc(user.uid).get();
        if (!userDoc.exists) {
          await _firestore.collection('users').doc(user.uid).set({
            'userId': user.uid,
            'email': user.email ?? '',
            'isAdmin': false, // Default to non-admin
          });
        }
      }

      print("Google Sign-In successful: ${userCredential.user}");
      return user;
    } catch (e) {
      print("Google Sign-In error: $e");
      throw "Failed to sign in with Google. Please try again.";
    }
  }

// Logout for Both Google and Email/Password Users
  Future<void> logout(BuildContext context) async {
    try {
      // Check if the user is signed in with Google
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.disconnect(); // Disconnect the Google account
        await _googleSignIn.signOut(); // Sign out from Google
      }

      // Sign out from Firebase
      await _auth.signOut();

      print("Logout successful");

      // Navigate to the login screen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => LoginScreen()),
      );
    } catch (e) {
      print("Logout error: $e");
      throw "Failed to logout. Please try again.";
    }
  }

  // Get Current User
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  // Handle FirebaseAuth Exceptions
  String _handleFirebaseAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return "The email address is not valid.";
      case 'user-not-found':
        return "No user found for that email.";
      case 'wrong-password':
        return "Incorrect password. Please try again.";
      case 'email-already-in-use':
        return "The email address is already in use by another account.";
      case 'weak-password':
        return "The password is too weak. Please use a stronger password.";
      case 'operation-not-allowed':
        return "This operation is not allowed. Please contact support.";
      default:
        return "An error occurred. Please try again.";
    }
  }
}
