import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Use a static instance to ensure consistency across the app
  static final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Stream to listen to auth state changes
  Stream<User?> get user => _auth.authStateChanges();

  // Sign up with email and password
  Future<UserCredential?> signUp(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      rethrow;
    }
  }

  // Sign in with email and password
  Future<UserCredential?> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      rethrow;
    }
  }

  // Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // 1. Force a clean state before signing in
      try {
        await _googleSignIn.signOut();
      } catch (_) {}

      // 2. Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      // 3. If user canceled, return null
      if (googleUser == null) return null;

      // 4. Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 5. Create a new credential
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 6. Once signed in, return the UserCredential
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      print("Google Sign-In Error: $e");
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      // 1. Clear Firestore local cache to prevent stale data between account switches
      await FirebaseFirestore.instance.terminate();
      await FirebaseFirestore.instance.clearPersistence();

      // 2. disconnect() is stronger than signOut() and forces account selection next time
      await _googleSignIn.disconnect();
      await _auth.signOut();
    } catch (e) {
      // If disconnect fails (e.g. no user), at least try a normal sign out
      await _googleSignIn.signOut();
      await _auth.signOut();
      print("Sign Out Error: $e");
    }
  }

  // Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      rethrow;
    }
  }

  // Update Display Name
  Future<void> updateDisplayName(String name) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await user.updateDisplayName(name);
        await user.reload();
      }
    } catch (e) {
      rethrow;
    }
  }

  // Delete Account
  Future<void> deleteAccount({String? reason}) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // 1. Record the deletion request in Firestore for auditing/tracking
      // We do this first so it's captured before the user is deleted.
      try {
        await FirebaseFirestore.instance.collection('deletion_requests').add({
          'uid': user.uid,
          'email': user.email,
          'reason': reason ?? 'No reason provided',
          'timestamp': FieldValue.serverTimestamp(),
          'status': 'processed',
        });
      } catch (e) {
        print("Auditing deletion request failed: $e");
        // We continue anyway as the user wants to be deleted
      }

      // 2. Delete all user data from Firestore
      final firestoreService = FirestoreService(uid: user.uid);
      await firestoreService.deleteAllUserData();

      // 3. Clear local cache and disconnect services
      try {
        await FirebaseFirestore.instance.terminate();
        await FirebaseFirestore.instance.clearPersistence();
      } catch (e) {
        print("Firestore persistence cleanup error: $e");
      }
      
      await _googleSignIn.disconnect().catchError((_) => null);
      
      // 4. Finally delete the auth user
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw 'This sensitive operation requires recent authentication. Please log out and log back in, then try again immediately.';
      }
      rethrow;
    } catch (e) {
      print("Delete Account Error: $e");
      rethrow;
    }
  }
}
