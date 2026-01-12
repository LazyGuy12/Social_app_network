// views/notification_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notification_service.dart'; // Import Service
import 'post_detail_screen.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    String currentUid = FirebaseAuth.instance.currentUser!.uid;
    final NotificationService notiService = NotificationService(); // Khởi tạo service

    return Scaffold(
      appBar: AppBar(
        title: const Text("Thông báo"),
        actions: [
          // NÚT MENU 3 CHẤM
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'mark_all') {
                await notiService.markAllAsRead(currentUid);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Đã đánh dấu tất cả là đã đọc")),
                );
              } else if (value == 'delete_read') {
                // Hiển thị hộp thoại xác nhận trước khi xóa
                bool confirm = await showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text("Xóa thông báo?"),
                    content: const Text("Tất cả thông báo đã đọc sẽ bị xóa vĩnh viễn."),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Hủy")),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true), 
                        child: const Text("Xóa", style: TextStyle(color: Colors.red))
                      ),
                    ],
                  ),
                ) ?? false;

                if (confirm) {
                  await notiService.deleteAllRead(currentUid);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Đã xóa các thông báo cũ")),
                  );
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'mark_all',
                child: Row(
                  children: [
                    Icon(Icons.done_all, color: Colors.blue),
                    SizedBox(width: 8),
                    Text("Đánh dấu tất cả đã đọc"),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete_read',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep, color: Colors.red),
                    SizedBox(width: 8),
                    Text("Xóa thông báo đã đọc"),
                  ],
                ),
              ),
            ],
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('recipientId', isEqualTo: currentUid)
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          var notis = snapshot.data!.docs;
          if (notis.isEmpty) return const Center(child: Text("Không có thông báo mới"));

          return ListView.builder(
            itemCount: notis.length,
            itemBuilder: (context, index) {
              var data = notis[index].data() as Map<String, dynamic>;
              bool isRead = data['isRead'] ?? false;
              String postId = data['postId'] ?? "";

              return Container(
                color: isRead ? Colors.white : Colors.blue[50],
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: NetworkImage(data['senderAvatar'] ?? ""),
                    onBackgroundImageError: (_, __) => {},
                    child: const Icon(Icons.person),
                  ),
                  title: RichText(
                    text: TextSpan(
                      style: const TextStyle(color: Colors.black),
                      children: [
                        TextSpan(
                          text: "${data['senderName']} ",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: data['message']),
                      ],
                    ),
                  ),
                  subtitle: Text(data['timestamp'] != null 
                      ? (data['timestamp'] as Timestamp).toDate().toString().substring(0, 16) 
                      : ""),
                  onTap: () async {
                    // 1. Đánh dấu đã đọc
                    if (!isRead) {
                      await FirebaseFirestore.instance
                          .collection('notifications')
                          .doc(notis[index].id)
                          .update({'isRead': true});
                    }

                    // 2. Chuyển hướng
                    if (postId.isNotEmpty) {
                      Navigator.push(
                        context, 
                        MaterialPageRoute(
                          builder: (_) => PostDetailScreen(postId: postId)
                        )
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}