// widgets/post_item.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Cần import để xử lý Timestamp
import '../viewmodels/post_viewmodel.dart';
import '../views/comment_screen.dart';
import '../views/post_detail_screen.dart';

class PostItem extends StatelessWidget {
  final Map<String, dynamic> data;
  final String postId;
  final bool isOwner;
  final Function(String, String)? onEdit;
  final Function(String)? onDelete;

  const PostItem({
    super.key,
    required this.data,
    required this.postId,
    this.isOwner = false,
    this.onEdit,
    this.onDelete,
  });

  // --- HÀM XỬ LÝ THỜI GIAN ---
  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return "";
    
    DateTime date;
    // Firestore trả về Timestamp, cần convert sang DateTime
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is DateTime) {
      date = timestamp;
    } else {
      return "";
    }

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return "Vừa xong";
    } else if (difference.inMinutes < 60) {
      return "${difference.inMinutes} phút trước";
    } else if (difference.inHours < 24) {
      return "${difference.inHours} giờ trước";
    } else if (difference.inDays < 7) {
      return "${difference.inDays} ngày trước";
    } else if (difference.inDays < 30) {
      return "${(difference.inDays / 7).floor()} tuần trước";
    } else if (difference.inDays < 365) {
      return "${(difference.inDays / 30).floor()} tháng trước";
    } else {
      return "${(difference.inDays / 365).floor()} năm trước";
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser!.uid;
    final postViewModel = context.read<PostViewModel>();

    List<String> likes = List<String>.from(data['likes'] ?? []);
    List<String> dislikes = List<String>.from(data['dislikes'] ?? []);
    int commentCount = data['commentCount'] ?? 0;

    bool isLiked = likes.contains(currentUid);
    bool isDisliked = dislikes.contains(currentUid);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PostDetailScreen(postId: postId),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // HEADER
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: (data['userAvatar'] != null && data['userAvatar'] != "")
                      ? NetworkImage(data['userAvatar'])
                      : null,
                  child: (data['userAvatar'] == null || data['userAvatar'] == "")
                      ? const Icon(Icons.person) : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['userName'] ?? "Ẩn danh",
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      
                      // --- GỌI HÀM FORMAT TIME TẠI ĐÂY ---
                      Text(
                        _formatTime(data['timestamp']),
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (isOwner)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit' && onEdit != null) {
                        onEdit!(postId, data['content']);
                      } else if (value == 'delete' && onDelete != null) {
                        onDelete!(postId);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text("Sửa")),
                      const PopupMenuItem(
                          value: 'delete',
                          child: Text("Xóa", style: TextStyle(color: Colors.red))),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // CONTENT
            Text(data['content'] ?? "", style: const TextStyle(fontSize: 16)),
            if (data['imageUrl'] != null && data['imageUrl'] != "")
              Padding(
                padding: const EdgeInsets.only(top: 10.0),
                child: Image.network(data['imageUrl'], fit: BoxFit.cover),
              ),

            const Divider(),

            // ACTIONS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextButton.icon(
                  icon: Icon(isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                      color: isLiked ? Colors.blue : Colors.grey),
                  label: Text("${likes.length}"),
                  onPressed: () => postViewModel.handleInteraction(
                      postId, data['userId'], 'like'),
                ),
                TextButton.icon(
                  icon: Icon(
                      isDisliked ? Icons.thumb_down : Icons.thumb_down_outlined,
                      color: isDisliked ? Colors.red : Colors.grey),
                  label: Text("${dislikes.length}"),
                  onPressed: () => postViewModel.handleInteraction(
                      postId, data['userId'], 'dislike'),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.comment_outlined),
                  label: Text("$commentCount"),
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CommentScreen(
                              postId: postId, postOwnerId: data['userId']),
                        ));
                  },
                ),
              ],
            )
          ],
        ),
      ),
      ),
    );
  }
}