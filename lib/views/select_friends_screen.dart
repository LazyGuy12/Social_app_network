import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../viewmodels/chat_viewmodel.dart';
import 'chat_detail_screen.dart';

class SelectFriendsScreen extends StatefulWidget {
  const SelectFriendsScreen({super.key});

  @override
  State<SelectFriendsScreen> createState() => _SelectFriendsScreenState();
}

class _SelectFriendsScreenState extends State<SelectFriendsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Chọn bạn bè để nhắn tin"),
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: "Tìm kiếm bạn bè...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          // Danh sách bạn bè
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(currentUid)
                  .collection('friends')
                  .snapshots(),
              builder: (context, friendsSnapshot) {
                if (!friendsSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                List<String> friendIds = friendsSnapshot.data!.docs
                    .map((doc) => doc.id)
                    .toList();

                if (friendIds.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline,
                            size: 64, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text(
                          "Chưa có bạn bè",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return FutureBuilder<List<Map<String, dynamic>>>(
                  future: Future.wait(
                    friendIds.map((friendId) =>
                        FirebaseFirestore.instance
                            .collection('users')
                            .doc(friendId)
                            .get()
                            .then((doc) => {
                              'id': friendId,
                              'displayName': doc['displayName'] ?? 'Người dùng',
                              'photoUrl': doc['photoUrl'] ?? '',
                              'username': doc['username'] ?? '',
                            })),
                  ),
                  builder: (context, userDataSnapshot) {
                    if (!userDataSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    List<Map<String, dynamic>> filteredFriends =
                        userDataSnapshot.data!
                            .where((friend) =>
                                friend['displayName']
                                    .toLowerCase()
                                    .contains(_searchQuery) ||
                                friend['username']
                                    .toLowerCase()
                                    .contains(_searchQuery))
                            .toList();

                    if (filteredFriends.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off,
                                size: 64, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            const Text(
                              "Không tìm thấy bạn bè",
                              style:
                                  TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: filteredFriends.length,
                      itemBuilder: (context, index) {
                        final friend = filteredFriends[index];

                        return InkWell(
                          onTap: () async {
                            // Tạo hoặc lấy cuộc hội thoại
                            try {
                              final chatViewModel = context.read<ChatViewModel>();
                              final conversationId = await chatViewModel
                                  .getOrCreateConversation(friend['id']);
                              
                              if (mounted) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ChatDetailScreen(
                                      conversationId: conversationId,
                                      otherUserId: friend['id'],
                                      otherUserName: friend['displayName'],
                                      otherUserAvatar: friend['photoUrl'],
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Lỗi: $e")),
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundImage:
                                      friend['photoUrl'].isNotEmpty
                                          ? NetworkImage(friend['photoUrl'])
                                          : null,
                                  child: friend['photoUrl'].isEmpty
                                      ? const Icon(Icons.person)
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        friend['displayName'],
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        "@${friend['username']}",
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
