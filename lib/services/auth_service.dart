import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with email and password
  Future<UserModel?> signInWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update online status
      await updateOnlineStatus(true);

      return await getUserData(result.user!.uid);
    } catch (e) {
      throw Exception('خەتا لە چوونەژوورەوە: ${e.toString()}');
    }
  }

  // Register with email and password
  Future<UserModel?> registerWithEmail(
    String email,
    String password,
    String displayName,
  ) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Create user document in Firestore
      UserModel newUser = UserModel(
        uid: result.user!.uid,
        email: email,
        displayName: displayName,
        isOnline: true,
        lastSeen: DateTime.now(),
      );

      await _firestore
          .collection('users')
          .doc(result.user!.uid)
          .set(newUser.toMap());

      return newUser;
    } catch (e) {
      throw Exception('خەتا لە تۆمارکردن: ${e.toString()}');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await updateOnlineStatus(false);
      await _auth.signOut();
    } catch (e) {
      throw Exception('خەتا لە چوونەدەرەوە: ${e.toString()}');
    }
  }

  // Get user data from Firestore
  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(uid)
          .get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('خەتا لە وەرگرتنی زانیاری بەکارهێنەر: ${e.toString()}');
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    String? displayName,
    String? photoUrl,
    String? status,
  }) async {
    try {
      Map<String, dynamic> updates = {};
      if (displayName != null) updates['displayName'] = displayName;
      if (photoUrl != null) updates['photoUrl'] = photoUrl;
      if (status != null) updates['status'] = status;

      if (updates.isNotEmpty) {
        await _firestore
            .collection('users')
            .doc(currentUser!.uid)
            .update(updates);
      }
    } catch (e) {
      throw Exception('خەتا لە نوێکردنەوەی پرۆفایل: ${e.toString()}');
    }
  }

  // Update online status
  Future<void> updateOnlineStatus(bool isOnline) async {
    try {
      if (currentUser != null) {
        await _firestore.collection('users').doc(currentUser!.uid).update({
          'isOnline': isOnline,
          'lastSeen': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      // Silently fail - don't throw error for online status updates
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception(
        'خەتا لە ناردنی ئیمەیلی گەڕانەوەی وشەی نهێنی: ${e.toString()}',
      );
    }
  }
}
