import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache for user data to prevent rebuilding
  final Map<String, UserModel> _userCache = {};

  // Get all users except current user
  Stream<List<UserModel>> getUsers(String currentUserId) {
    return _firestore
        .collection('users')
        .where('uid', isNotEqualTo: currentUserId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data()))
              .toList();
        });
  }

  // Search users
  Stream<List<UserModel>> searchUsers(String query, String currentUserId) {
    return _firestore
        .collection('users')
        .where('uid', isNotEqualTo: currentUserId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data()))
              .where(
                (user) =>
                    user.displayName.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ||
                    user.email.toLowerCase().contains(query.toLowerCase()),
              )
              .toList();
        });
  }

  // Get or create chat ID between two users
  String getChatId(String userId1, String userId2) {
    List<String> ids = [userId1, userId2];
    ids.sort();
    return ids.join('_');
  }

  // Send message
  Future<void> sendMessage(MessageModel message) async {
    try {
      String chatId = getChatId(message.senderId, message.receiverId);

      // Add message to messages collection
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(message.id)
          .set(message.toMap());

      // Get current chat to check unread count
      DocumentSnapshot chatDoc = await _firestore
          .collection('chats')
          .doc(chatId)
          .get();

      int unreadCount = 0;
      if (chatDoc.exists) {
        final data = chatDoc.data() as Map<String, dynamic>?;
        // Only increment if last sender was different (for receiver's perspective)
        // When you send a message, unreadCount should be 0 for you
        // But for receiver, it should increment
        final lastSenderId = data?['lastMessageSenderId'];
        if (lastSenderId != null && lastSenderId != message.senderId) {
          // Different sender, keep incrementing
          unreadCount = (data?['unreadCount'] ?? 0) + 1;
        } else {
          // Same sender sending another message, increment unread
          unreadCount = (data?['unreadCount'] ?? 0) + 1;
        }
      } else {
        // First message in chat
        unreadCount = 1;
      }

      // Update chat document with new message
      ChatModel chat = ChatModel(
        chatId: chatId,
        participants: [message.senderId, message.receiverId],
        lastMessage: message.type == MessageType.image
            ? '📷 وێنە'
            : message.message,
        lastMessageTime: message.timestamp,
        lastMessageSenderId: message.senderId,
        lastMessageType: message.type.toString().split('.').last,
        unreadCount: unreadCount,
      );

      await _firestore
          .collection('chats')
          .doc(chatId)
          .set(chat.toMap(), SetOptions(merge: true));
    } catch (e) {
      throw Exception('خەتا لە ناردنی نامە: ${e.toString()}');
    }
  }

  // Get messages stream
  Stream<List<MessageModel>> getMessages(String userId1, String userId2) {
    String chatId = getChatId(userId1, userId2);
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => MessageModel.fromMap(doc.data()))
              .toList();
        });
  }

  // Get user chats
  Stream<List<ChatModel>> getUserChats(String userId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          final chats = snapshot.docs
              .map((doc) {
                try {
                  return ChatModel.fromMap(doc.data());
                } catch (e) {
                  print('Error parsing chat: ${e.toString()}');
                  return null;
                }
              })
              .where((chat) => chat != null)
              .cast<ChatModel>()
              .toList();
          // Sort by lastMessageTime in code instead of Firestore
          chats.sort((a, b) {
            if (a.lastMessageTime == null && b.lastMessageTime == null)
              return 0;
            if (a.lastMessageTime == null) return 1;
            if (b.lastMessageTime == null) return -1;
            return b.lastMessageTime!.compareTo(a.lastMessageTime!);
          });
          return chats;
        });
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String chatId, String currentUserId) async {
    try {
      // Check if chat document exists first
      DocumentSnapshot chatDoc = await _firestore
          .collection('chats')
          .doc(chatId)
          .get();

      if (!chatDoc.exists) {
        // Chat doesn't exist yet, nothing to mark as read
        return;
      }

      QuerySnapshot messages = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('receiverId', isEqualTo: currentUserId)
          .where('isRead', isEqualTo: false)
          .get();

      for (var doc in messages.docs) {
        await doc.reference.update({'isRead': true});
      }

      // Reset unread count in chat document
      await _firestore.collection('chats').doc(chatId).update({
        'unreadCount': 0,
      });
    } catch (e) {
      // Silently fail - don't throw error if chat doesn't exist yet
      print('Error marking messages as read: ${e.toString()}');
    }
  }

  // Get user by ID with caching
  Future<UserModel?> getUserById(String userId) async {
    // Check cache first
    if (_userCache.containsKey(userId)) {
      return _userCache[userId];
    }

    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      if (doc.exists) {
        final user = UserModel.fromMap(doc.data() as Map<String, dynamic>);
        _userCache[userId] = user; // Cache the user
        return user;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Clear user cache (call when user updates profile)
  void clearUserCache(String userId) {
    _userCache.remove(userId);
  }

  // Clear all cache
  void clearAllCache() {
    _userCache.clear();
  }

  // Delete message
  Future<void> deleteMessage(String chatId, String messageId) async {
    try {
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .delete();
    } catch (e) {
      throw Exception('خەتا لە سڕینەوەی نامە: ${e.toString()}');
    }
  }
}
