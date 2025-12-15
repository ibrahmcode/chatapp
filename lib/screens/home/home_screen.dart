import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../models/chat_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../auth/login_screen.dart';
import '../chat/chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _searchController = TextEditingController();
  bool _isSearching = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateOnlineStatus(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _updateOnlineStatus(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _updateOnlineStatus(true);
    } else {
      _updateOnlineStatus(false);
    }
  }

  void _updateOnlineStatus(bool isOnline) async {
    final user = _authService.currentUser;
    if (user != null) {
      await _authService.updateOnlineStatus(isOnline);
    }
  }

  Future<void> _signOut() async {
    try {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Color(0xFF1A1D29)),
                decoration: InputDecoration(
                  hintText: 'گەڕان...',
                  hintStyle: TextStyle(color: Colors.grey.shade400),
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              )
            : const Text(
                'پەیامەکان',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 22,
                  color: Color(0xFF1A1D29),
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            color: const Color(0xFF1A1D29),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF1A1D29)),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person),
                    SizedBox(width: 8),
                    Text('پرۆفایل'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 8),
                    Text('چوونەدەرەوە'),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              if (value == 'logout') {
                _signOut();
              }
            },
          ),
        ],
      ),
      body: currentUser == null
          ? const Center(child: Text('تکایە چوونەژوورەوە بکە'))
          : Column(
              children: [
                // Available Users Section (Horizontal Scroll)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        child: const Text(
                          'ئەکتیڤ',
                          style: TextStyle(
                            color: Color(0xFF1A1D29),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 100,
                        child: StreamBuilder<List<UserModel>>(
                          key: ValueKey(_searchQuery),
                          stream: _searchQuery.isEmpty
                              ? _firestoreService.getUsers(currentUser.uid)
                              : _firestoreService.searchUsers(
                                  _searchQuery,
                                  currentUser.uid,
                                ),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  'هەڵە: ${snapshot.error}',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              );
                            }

                            if (snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF4285F4),
                                ),
                              );
                            }

                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return Center(
                                child: Text(
                                  'هیچ بەکارهێنەرێک نەدۆزرایەوە',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              );
                            }

                            return ListView.builder(
                              key: const PageStorageKey('users_list'),
                              scrollDirection: Axis.horizontal,
                              addAutomaticKeepAlives: true,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              itemCount: snapshot.data!.length,
                              itemBuilder: (context, index) {
                                final user = snapshot.data![index];
                                return _buildUserCard(user);
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                // Recent Chats Section Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: const Text(
                    'پەیامەکان',
                    style: TextStyle(
                      color: Color(0xFF1A1D29),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Recent Chats List
                Expanded(
                  child: StreamBuilder<List<ChatModel>>(
                    stream: _firestoreService.getUserChats(currentUser.uid),
                    builder: (context, snapshot) {
                      print(
                        'Chats - ConnectionState: ${snapshot.connectionState}',
                      );
                      print('Chats - Has data: ${snapshot.hasData}');
                      print('Chats - Data length: ${snapshot.data?.length}');
                      if (snapshot.hasError) {
                        print('Chats - Error: ${snapshot.error}');
                      }

                      // Only show loading on first load, not on updates
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'هەڵە: ${snapshot.error}',
                            style: const TextStyle(color: Colors.red),
                          ),
                        );
                      }

                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'هیچ چاتێک نییە',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'لە سەرەوە بەکارهێنەرێک هەڵبژێرە بۆ دەستپێکردنی چات',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        key: const PageStorageKey('chats_list'),
                        addAutomaticKeepAlives: true,
                        cacheExtent: 1000,
                        itemCount: snapshot.data!.length,
                        itemBuilder: (context, index) {
                          final chat = snapshot.data![index];
                          final otherUserId = chat.participants.firstWhere(
                            (id) => id != currentUser.uid,
                          );

                          return FutureBuilder<UserModel?>(
                            key: ValueKey('user_$otherUserId'),
                            future: _firestoreService.getUserById(otherUserId),
                            builder: (context, userSnapshot) {
                              if (!userSnapshot.hasData) {
                                return const SizedBox.shrink();
                              }

                              final otherUser = userSnapshot.data!;
                              return _buildChatTile(
                                chat,
                                otherUser,
                                key: ValueKey('chat_${chat.chatId}'),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildChatTile(ChatModel chat, UserModel otherUser, {Key? key}) {
    final isCurrentUserSender =
        chat.lastMessageSenderId == _authService.currentUser?.uid;

    return Container(
      key: key,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(receiverUser: otherUser),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFFE8F0FE),
                      backgroundImage:
                          otherUser.photoUrl != null &&
                              otherUser.photoUrl!.isNotEmpty
                          ? NetworkImage(otherUser.photoUrl!)
                          : null,
                      child:
                          (otherUser.photoUrl == null ||
                                  otherUser.photoUrl!.isEmpty) &&
                              otherUser.displayName.isNotEmpty
                          ? Text(
                              otherUser.displayName[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 20,
                                color: Color(0xFF4285F4),
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : null,
                    ),
                    if (otherUser.isOnline)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF34C759),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              otherUser.displayName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1D29),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (chat.lastMessageTime != null)
                            Text(
                              timeago.format(
                                chat.lastMessageTime!,
                                locale: 'en_short',
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          if (isCurrentUserSender)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.done_all,
                                size: 14,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              chat.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                color:
                                    chat.getUnreadCount(
                                          _authService.currentUser?.uid ?? '',
                                        ) >
                                        0
                                    ? const Color(0xFF1A1D29)
                                    : Colors.grey.shade600,
                                fontWeight:
                                    chat.getUnreadCount(
                                          _authService.currentUser?.uid ?? '',
                                        ) >
                                        0
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (chat.getUnreadCount(
                                _authService.currentUser?.uid ?? '',
                              ) >
                              0)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4285F4),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                chat.getUnreadCount(
                                          _authService.currentUser?.uid ?? '',
                                        ) >
                                        9
                                    ? '9+'
                                    : chat
                                          .getUnreadCount(
                                            _authService.currentUser?.uid ?? '',
                                          )
                                          .toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard(UserModel user) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatScreen(receiverUser: user)),
        );
      },
      child: Container(
        width: 70,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFE8F0FE),
                  backgroundImage:
                      user.photoUrl != null && user.photoUrl!.isNotEmpty
                      ? NetworkImage(user.photoUrl!)
                      : null,
                  child:
                      (user.photoUrl == null || user.photoUrl!.isEmpty) &&
                          user.displayName.isNotEmpty
                      ? Text(
                          user.displayName[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 20,
                            color: Color(0xFF4285F4),
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      : null,
                ),
                if (user.isOnline)
                  Positioned(
                    bottom: 2,
                    right: 2,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF34C759),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              user.displayName.length > 9
                  ? '${user.displayName.substring(0, 9)}...'
                  : user.displayName,
              style: const TextStyle(
                color: Color(0xFF1A1D29),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
