import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/friend_service.dart';

class FriendRequestItem extends StatelessWidget {
  final String requestId; // ID của người gửi lời mời
  final String currentUserId; // ID của mình
  final FriendService _friendService = FriendService();

  FriendRequestItem({
    super.key, 
    required this.requestId, 
    required this.currentUserId
  });

  @override
  Widget build(BuildContext context) {
    // Dùng FutureBuilder để lấy thông tin người gửi từ ID
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(requestId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(); // Đang tải thì ẩn đi cho gọn

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final String name = data['displayName'] ?? 'Người dùng';
        final String avatar = data['photoUrl'] ?? '';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: Row(
            children: [
              // 1. Avatar người gửi
              CircleAvatar(
                radius: 35,
                backgroundColor: Colors.grey[200],
                backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                child: avatar.isEmpty ? const Icon(Icons.person, size: 35, color: Colors.grey) : null,
              ),
              const SizedBox(width: 15),
              
              // 2. Tên và Nút bấm
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        // Nút Chấp nhận
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              await _friendService.acceptFriendRequest(currentUserId, requestId);
                              // Không cần setState vì Stream ở màn hình cha sẽ tự cập nhật
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1877F2),
                              padding: const EdgeInsets.symmetric(vertical: 0),
                            ),
                            child: const Text("Chấp nhận", style: TextStyle(color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Nút Xóa
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              await _friendService.declineFriendRequest(currentUserId, requestId);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[300],
                              padding: const EdgeInsets.symmetric(vertical: 0),
                              elevation: 0,
                            ),
                            child: const Text("Xóa", style: TextStyle(color: Colors.black)),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }
}