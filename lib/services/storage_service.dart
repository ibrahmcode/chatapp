import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Upload image from bytes (for web compatibility)
  Future<String> uploadImageBytes(
    Uint8List bytes,
    String fileName,
    String userId,
  ) async {
    try {
      String uniqueFileName =
          '${userId}_${DateTime.now().millisecondsSinceEpoch}_$fileName';
      Reference ref = _storage
          .ref()
          .child('users')
          .child('chat_images')
          .child(uniqueFileName);

      UploadTask uploadTask = ref.putData(bytes);
      TaskSnapshot snapshot = await uploadTask;

      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('خەتا لە بارکردنی وێنە: ${e.toString()}');
    }
  }

  // Upload image to Firebase Storage (for mobile)
  Future<String> uploadImage(File imageFile, String userId) async {
    try {
      String fileName =
          '${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference ref = _storage
          .ref()
          .child('users')
          .child('chat_images')
          .child(fileName);

      UploadTask uploadTask = ref.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;

      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('خەتا لە بارکردنی وێنە: ${e.toString()}');
    }
  }

  // Upload profile picture
  Future<String> uploadProfilePicture(File imageFile, String userId) async {
    try {
      Reference ref = _storage
          .ref()
          .child('users')
          .child('profile_pictures')
          .child('$userId.jpg');

      UploadTask uploadTask = ref.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;

      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('خەتا لە بارکردنی وێنەی پرۆفایل: ${e.toString()}');
    }
  }

  // Delete image from storage
  Future<void> deleteImage(String imageUrl) async {
    try {
      Reference ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      throw Exception('خەتا لە سڕینەوەی وێنە: ${e.toString()}');
    }
  }
}
