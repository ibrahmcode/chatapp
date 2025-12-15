import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../models/message_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  final UserModel receiverUser;

  const ChatScreen({super.key, required this.receiverUser});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _storageService = StorageService();
  final _scrollController = ScrollController();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _markMessagesAsRead();
  }

  void _markMessagesAsRead() {
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      final chatId = _firestoreService.getChatId(
        currentUser.uid,
        widget.receiverUser.uid,
      );
      _firestoreService.markMessagesAsRead(chatId, currentUser.uid);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    // Don't use _isSending to prevent UI blocking
    // setState(() => _isSending = true);

    try {
      final currentUser = _authService.currentUser!;
      final message = MessageModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderId: currentUser.uid,
        senderName: currentUser.displayName ?? currentUser.email ?? '',
        receiverId: widget.receiverUser.uid,
        message: _messageController.text.trim(),
        type: MessageType.text,
        timestamp: DateTime.now(),
      );

      await _firestoreService.sendMessage(message);
      _messageController.clear();

      // Scroll to bottom
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خەتا: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
    // Don't reset _isSending to prevent UI blocking
    // finally {
    //   setState(() => _isSending = false);
    // }
  }

  Future<void> _sendImage() async {
    try {
      print('داگرتنی دوگمەی وێنە...');
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image == null) {
        print('هیچ وێنەیەک هەڵنەبژێردراوە');
        return;
      }

      print('وێنە هەڵبژێردرا: ${image.name}');

      setState(() => _isSending = true);

      final currentUser = _authService.currentUser!;

      // Get image bytes for web compatibility
      final bytes = await image.readAsBytes();
      final imageUrl = await _storageService.uploadImageBytes(
        bytes,
        image.name,
        currentUser.uid,
      );

      final message = MessageModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderId: currentUser.uid,
        senderName: currentUser.displayName ?? currentUser.email ?? '',
        receiverId: widget.receiverUser.uid,
        message: 'وێنە',
        type: MessageType.image,
        timestamp: DateTime.now(),
        imageUrl: imageUrl,
      );

      await _firestoreService.sendMessage(message);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خەتا لە ناردنی وێنە: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        elevation: 1,
        backgroundColor: Colors.blue.shade600,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.white,
                  backgroundImage:
                      widget.receiverUser.photoUrl != null &&
                          widget.receiverUser.photoUrl!.isNotEmpty
                      ? NetworkImage(widget.receiverUser.photoUrl!)
                      : null,
                  child:
                      (widget.receiverUser.photoUrl == null ||
                          widget.receiverUser.photoUrl!.isEmpty)
                      ? Text(
                          widget.receiverUser.displayName[0].toUpperCase(),
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                if (widget.receiverUser.isOnline)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.receiverUser.displayName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    widget.receiverUser.isOnline
                        ? 'ئۆنلاین'
                        : widget.receiverUser.lastSeen != null
                        ? 'بینرا ${timeago.format(widget.receiverUser.lastSeen!, locale: 'en_short')}'
                        : '',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: currentUser == null
                ? const Center(child: Text('تکایە چوونەژوورەوە بکە'))
                : StreamBuilder<List<MessageModel>>(
                    stream: _firestoreService.getMessages(
                      currentUser.uid,
                      widget.receiverUser.uid,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(
                          child: Text(
                            'هیچ نامەیەک نییە. سەرەتای گفتوگۆیەک دەست پێبکە!',
                          ),
                        );
                      }

                      return ListView.builder(
                        key: const PageStorageKey('messages_list'),
                        controller: _scrollController,
                        reverse: true,
                        addAutomaticKeepAlives: true,
                        cacheExtent: 1000,
                        padding: const EdgeInsets.all(16),
                        itemCount: snapshot.data!.length,
                        itemBuilder: (context, index) {
                          final message = snapshot.data![index];
                          final isMe = message.senderId == currentUser.uid;
                          return MessageBubble(
                            key: ValueKey(message.id),
                            message: message,
                            isMe: isMe,
                          );
                        },
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade300,
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.image, color: Colors.blue.shade600),
                    onPressed: _isSending ? null : _sendImage,
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _messageController,
                        maxLines: null,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: const InputDecoration(
                          hintText: 'نامە بنووسە...',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.blue.shade600,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
