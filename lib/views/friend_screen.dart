import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/friend_request_item.dart';
import 'profile_screen.dart'; // Import để bấm vào avatar thì sang trang cá nhân

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tiêu đề
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Bạn bè", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  IconButton(onPressed: () {}, icon: const Icon(Icons.search, size: 28)),
                ],
              ),
            ),

            // --- PHẦN 1: DANH SÁCH LỜI MỜI ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              child: Row(
                children: [
                  Text("Lời mời kết bạn", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red[400])),
                ],
              ),
            ),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(currentUserId)
                  .collection('received_requests')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                if (snapshot.data!.docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Center(child: Text("Không có lời mời kết bạn nào", style: TextStyle(color: Colors.grey))),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    String senderId = snapshot.data!.docs[index].id;
                    return FriendRequestItem(requestId: senderId, currentUserId: currentUserId);
                  },
                );
              },
            ),
            
            const Divider(thickness: 5, color: Color(0xFFF0F2F5)),

            // --- PHẦN 2: DANH SÁCH BẠN BÈ (ĐÃ SỬA) ---
            const Padding(
              padding: EdgeInsets.all(15),
              child: Text("Danh sách bạn bè", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            ),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(currentUserId)
                  .collection('friends') // Lấy từ collection friends
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                if (snapshot.data!.docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(30.0),
                    child: Center(child: Text("Bạn chưa có người bạn nào.", style: TextStyle(color: Colors.grey))),
                  );
                }

                // Hiển thị danh sách
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    String friendId = snapshot.data!.docs[index].id;
                    return _buildFriendItem(friendId);
                  },
                );
              },
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  // Widget con để load thông tin từng người bạn
  Widget _buildFriendItem(String friendId) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(friendId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();

        var data = snapshot.data!.data() as Map<String, dynamic>;
        String name = data['displayName'] ?? "Người dùng";
        String avatar = data['photoUrl'] ?? "";

        return ListTile(
          leading: CircleAvatar(
            radius: 25,
            backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
            child: avatar.isEmpty ? const Icon(Icons.person) : null,
          ),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          trailing: IconButton(
            icon: const Icon(Icons.more_horiz),
            onPressed: () {
              // TODO: Hiện menu hủy kết bạn hoặc chặn
            },
          ),
          onTap: () {
            // Chuyển sang trang cá nhân của bạn bè
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ProfileScreen(visitedUserId: friendId)),
            );
          },
        );
      },
    );
  }
}