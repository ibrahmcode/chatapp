import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String chatId;
  final List<String> participants;
  final String lastMessage;
  final DateTime? lastMessageTime;
  final String lastMessageSenderId;
  final int unreadCount;
  final String? lastMessageType;

  ChatModel({
    required this.chatId,
    required this.participants,
    required this.lastMessage,
    this.lastMessageTime,
    required this.lastMessageSenderId,
    this.unreadCount = 0,
    this.lastMessageType,
  });

  Map<String, dynamic> toMap() {
    return {
      'chatId': chatId,
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime?.toIso8601String(),
      'lastMessageSenderId': lastMessageSenderId,
      'unreadCount': unreadCount,
      'lastMessageType': lastMessageType,
    };
  }

  factory ChatModel.fromMap(Map<String, dynamic> map) {
    DateTime? parsedTime;
    try {
      if (map['lastMessageTime'] == null) {
        parsedTime = null;
      } else if (map['lastMessageTime'] is Timestamp) {
        parsedTime = (map['lastMessageTime'] as Timestamp).toDate();
      } else if (map['lastMessageTime'] is String) {
        parsedTime = DateTime.parse(map['lastMessageTime']);
      } else if (map['lastMessageTime'] is DateTime) {
        parsedTime = map['lastMessageTime'];
      }
    } catch (e) {
      parsedTime = null;
    }

    return ChatModel(
      chatId: map['chatId'] ?? '',
      participants: List<String>.from(map['participants'] ?? []),
      lastMessage: map['lastMessage'] ?? '',
      lastMessageTime: parsedTime,
      lastMessageSenderId: map['lastMessageSenderId'] ?? '',
      unreadCount: map['unreadCount'] ?? 0,
      lastMessageType: map['lastMessageType'],
    );
  }

  // Get unread count for current user
  int getUnreadCount(String currentUserId) {
    // Only show unread count if the last message was NOT sent by current user
    if (lastMessageSenderId == currentUserId) {
      return 0;
    }
    return unreadCount;
  }
}
