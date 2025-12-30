import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream of authentication state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Current user getter
  User? get currentUser => _auth.currentUser;

  // Check if user is logged in
  bool get isLoggedIn => currentUser != null;

  // Sign up with email and password
  Future<AppUser?> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phoneNumber,
  }) async {
    try {
      // Create user account
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;
      if (user != null) {
        // Create user document in Firestore
        final userData = AppUser(
          id: user.uid,
          email: user.email!,
          fullName: fullName,
          phoneNumber: phoneNumber,
          role: UserRole.customer,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await _firestore.collection('users').doc(user.uid).set(
          userData.toFirestore(),
        );

        return userData;
      }
      return null;
    } catch (e) {
      print('Sign up error: $e');
      rethrow;
    }
  }

  // Sign in with email and password
  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;
      if (user != null) {
        // Get user data from Firestore
        DocumentSnapshot userDoc = await _firestore
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          return AppUser.fromFirestore(userDoc);
        } else {
          // Create user document if it doesn't exist
          final userData = AppUser(
            id: user.uid,
            email: user.email!,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          await _firestore.collection('users').doc(user.uid).set(
            userData.toFirestore(),
          );

          return userData;
        }
      }
      return null;
    } catch (e) {
      print('Sign in error: $e');
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Get user data from Firestore
  Future<AppUser?> getUserData(String uid) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(uid)
          .get();

      if (userDoc.exists) {
        return AppUser.fromFirestore(userDoc);
      }
      return null;
    } catch (e) {
      print('Get user data error: $e');
      rethrow;
    }
  }

  // Create a minimal user document (for users created directly in Firebase Auth)
  Future<AppUser?> createMinimalUser(String uid) async {
    try {
      // Get the current user from Firebase Auth
      User? firebaseUser = _auth.currentUser;
      
      if (firebaseUser == null || firebaseUser.uid != uid) {
        // Try to get user from Firebase Auth using the UID
        // Note: There's no direct way to get user by UID in Firebase Auth,
        // so we'll create the document with what we know
      }
      
      final userData = AppUser(
        id: uid,
        email: firebaseUser?.email ?? 'unknown@example.com',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(uid).set(
        userData.toFirestore(),
      );

      return userData;
    } catch (e) {
      print('Create minimal user error: $e');
      rethrow;
    }
  }

  // Update user data
  Future<AppUser?> updateUserData({
    required String uid,
    String? fullName,
    String? phoneNumber,
    String? profileImageUrl,
    Map<String, dynamic>? address,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      if (fullName != null) updates['fullName'] = fullName;
      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
      if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;
      if (address != null) updates['address'] = address;

      await _firestore.collection('users').doc(uid).update(updates);

      // Return updated user data
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(uid)
          .get();

      if (userDoc.exists) {
        return AppUser.fromFirestore(userDoc);
      }
      return null;
    } catch (e) {
      print('Update user data error: $e');
      rethrow;
    }
  }

  // Update user role (admin only)
  Future<void> updateUserRole({
    required String uid,
    required UserRole role,
    required String adminUid,
  }) async {
    try {
      // Check if the admin is actually an admin
      DocumentSnapshot adminDoc = await _firestore
          .collection('users')
          .doc(adminUid)
          .get();

      if (adminDoc.exists) {
        AppUser admin = AppUser.fromFirestore(adminDoc);
        if (!admin.isAdmin) {
          throw Exception('Unauthorized: Admin privileges required');
        }
      }

      await _firestore.collection('users').doc(uid).update({
        'role': role.toString().split('.').last,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      print('Update user role error: $e');
      rethrow;
    }
  }

  // Check if email is already registered
  Future<bool> isEmailRegistered(String email) async {
    try {
      // Check if email exists in Firebase Auth by attempting to sign in
      await _auth.signInWithEmailAndPassword(email: email, password: 'wrong-password');
      return true;
    } on FirebaseAuthException catch (e) {
      // User exists but password is wrong
      if (e.code == 'wrong-password') {
        return true;
      }
      // User doesn't exist
      if (e.code == 'user-not-found') {
        return false;
      }
      print('Check email registration error: $e');
      return false;
    }
  }

  // Update password
  Future<void> updatePassword(String newPassword) async {
    await currentUser!.updatePassword(newPassword);
  }

  // Delete account
  Future<void> deleteAccount(String uid) async {
    try {
      // Delete user document from Firestore
      await _firestore.collection('users').doc(uid).delete();
      
      // Delete user from Firebase Auth
      await currentUser!.delete();
    } catch (e) {
      print('Delete account error: $e');
      rethrow;
    }
  }
}
