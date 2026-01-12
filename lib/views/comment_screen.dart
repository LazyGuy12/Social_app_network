// views/comment_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../viewmodels/post_viewmodel.dart';

class CommentScreen extends StatefulWidget {
  final String postId;
  final String postOwnerId;

  const CommentScreen({super.key, required this.postId, required this.postOwnerId});

  @override
  State<CommentScreen> createState() => _CommentScreenState();
}

class _CommentScreenState extends State<CommentScreen> {
  final TextEditingController _controller = TextEditingController();

  Future<void> _deleteComment(String commentId) async {
    try {
      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .doc(commentId)
          .delete();

      await FirebaseFirestore.instance.collection('posts').doc(widget.postId).update({
        'commentCount': FieldValue.increment(-1)
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Xóa bình luận thành công")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Lỗi xóa bình luận: $e")),
        );
      }
    }
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return "Vừa xong";
    
    DateTime commentTime = timestamp.toDate();
    DateTime now = DateTime.now();
    Duration difference = now.difference(commentTime);
    
    if (difference.inSeconds < 60) {
      return "Vừa xong";
    } else if (difference.inMinutes < 60) {
      return "${difference.inMinutes} phút trước";
    } else if (difference.inHours < 24) {
      return "${difference.inHours} giờ trước";
    } else if (difference.inDays < 7) {
      return "${difference.inDays} ngày trước";
    } else {
      return "${commentTime.day}/${commentTime.month}/${commentTime.year}";
    }
  }

  void _sortComments(List<QueryDocumentSnapshot> comments) {
    String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";
    
    comments.sort((a, b) {
      var dataA = a.data() as Map<String, dynamic>;
      var dataB = b.data() as Map<String, dynamic>;
      
      String userIdA = dataA['userId'] ?? "";
      String userIdB = dataB['userId'] ?? "";
      
      // Nếu một trong hai là bình luận của user hiện tại
      if (userIdA == currentUserId && userIdB != currentUserId) return -1;
      if (userIdA != currentUserId && userIdB == currentUserId) return 1;
      
      // Nếu cùng user hiện tại, hoặc cùng không phải user hiện tại, sắp xếp theo timestamp (mới nhất trước)
      Timestamp tsA = dataA['timestamp'] as Timestamp? ?? Timestamp.now();
      Timestamp tsB = dataB['timestamp'] as Timestamp? ?? Timestamp.now();
      return tsB.compareTo(tsA);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Bình luận")),
      body: Column(
        children: [
          // 1. DANH SÁCH COMMENT
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .doc(widget.postId)
                  .collection('comments')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                var comments = snapshot.data!.docs;
                if (comments.isEmpty) return const Center(child: Text("Chưa có bình luận nào"));

                // Sắp xếp bình luận
                _sortComments(comments);

                return ListView.builder(
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    var commentDoc = comments[index];
                    var data = commentDoc.data() as Map<String, dynamic>;
                    
                    // Lấy dữ liệu an toàn
                    String name = data['userName'] ?? "Ẩn danh";
                    String avatar = data['userAvatar'] ?? "";
                    String content = data['content'] ?? "";
                    String userId = data['userId'] ?? "";
                    Timestamp? timestamp = data['timestamp'] as Timestamp?;
                    String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";
                    bool isOwnComment = userId == currentUserId;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                        child: avatar.isEmpty ? const Icon(Icons.person) : null,
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          ),
                          Text(_formatTime(timestamp), 
                            style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                      subtitle: Text(content, style: const TextStyle(fontSize: 16, color: Colors.black87)),
                      trailing: isOwnComment
                          ? PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'delete') {
                                  showDialog(
                                    context: context,
                                    builder: (BuildContext context) => AlertDialog(
                                      title: const Text("Xóa bình luận?"),
                                      content: const Text("Bạn có chắc chắn muốn xóa bình luận này?"),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context),
                                          child: const Text("Hủy"),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            _deleteComment(commentDoc.id);
                                          },
                                          child: const Text("Xóa"),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                              },
                              itemBuilder: (BuildContext context) => [
                                const PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete, color: Colors.red),
                                      SizedBox(width: 8),
                                      Text("Xóa"),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : null,
                    );
                  },
                );
              },
            ),
          ),
          
          // 2. Ô NHẬP COMMENT
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: "Viết bình luận...",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: () {
                    if (_controller.text.trim().isNotEmpty) {
                      context.read<PostViewModel>().sendComment(
                        widget.postId, 
                        widget.postOwnerId, 
                        _controller.text.trim()
                      );
                      _controller.clear();
                      FocusScope.of(context).unfocus();
                    }
                  },
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}