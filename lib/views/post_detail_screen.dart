// views/post_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/post_item.dart';
import '../viewmodels/post_viewmodel.dart'; // Để dùng hàm delete/edit nếu cần

class PostDetailScreen extends StatefulWidget {
  final String postId;

  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();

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

  Future<void> _sendComment(String postOwnerId) async {
    if (_commentController.text.trim().isEmpty) return;

    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      
      String userName = userDoc['displayName'] ?? "Người dùng";
      String userAvatar = userDoc['photoUrl'] ?? "";

      await FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .add({
        'userId': currentUser.uid,
        'userName': userName,
        'userAvatar': userAvatar,
        'content': _commentController.text.trim(),
        'timestamp': Timestamp.now(),
      });

      await FirebaseFirestore.instance.collection('posts').doc(widget.postId).update({
        'commentCount': FieldValue.increment(1)
      });

      _commentController.clear();
      FocusScope.of(context).unfocus();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Lỗi gửi bình luận: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("Chi tiết bài viết")),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('posts').doc(widget.postId).get(),
        builder: (context, snapshot) {
          // 1. Trạng thái đang tải
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Nếu có lỗi hoặc bài viết không tồn tại (đã bị xóa)
          if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text("Bài viết này không tồn tại hoặc đã bị xóa."),
            );
          }

          // 3. Hiển thị bài viết
          var postData = snapshot.data!.data() as Map<String, dynamic>;
          String postOwnerId = postData['userId'] ?? "";
          
          return Column(
            children: [
              // PHẦN BÀI VIẾT
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      PostItem(
                        data: postData,
                        postId: widget.postId,
                        isOwner: postData['userId'] == currentUid,
                        onEdit: (id, content) {/* Logic edit */},
                        onDelete: (id) {
                          Navigator.pop(context);
                        },
                      ),
                      const Divider(thickness: 1, height: 20),
                      // PHẦN BÌNH LUẬN
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Text("Bình luận", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                            StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('posts')
                                  .doc(widget.postId)
                                  .collection('comments')
                                  .snapshots(),
                              builder: (context, commentSnapshot) {
                                if (commentSnapshot.connectionState == ConnectionState.waiting) {
                                  return const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: CircularProgressIndicator(),
                                  );
                                }

                                if (!commentSnapshot.hasData) {
                                  return const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: Text("Chưa có bình luận nào"),
                                  );
                                }

                                var comments = commentSnapshot.data!.docs;
                                if (comments.isEmpty) {
                                  return const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: Text("Chưa có bình luận nào"),
                                  );
                                }

                                _sortComments(comments);

                                return ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: comments.length,
                                  itemBuilder: (context, index) {
                                    var commentDoc = comments[index];
                                    var data = commentDoc.data() as Map<String, dynamic>;

                                    String name = data['userName'] ?? "Ẩn danh";
                                    String avatar = data['userAvatar'] ?? "";
                                    String content = data['content'] ?? "";
                                    String userId = data['userId'] ?? "";
                                    Timestamp? timestamp = data['timestamp'] as Timestamp?;
                                    bool isOwnComment = userId == currentUid;

                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          CircleAvatar(
                                            radius: 16,
                                            backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                                            child: avatar.isEmpty ? const Icon(Icons.person, size: 16) : null,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(
                                                            name,
                                                            style: const TextStyle(
                                                              fontWeight: FontWeight.bold,
                                                              fontSize: 13,
                                                            ),
                                                          ),
                                                          const SizedBox(height: 2),
                                                          Text(
                                                            content,
                                                            style: const TextStyle(fontSize: 14),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    if (isOwnComment)
                                                      PopupMenuButton<String>(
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
                                                                Icon(Icons.delete, color: Colors.red, size: 18),
                                                                SizedBox(width: 8),
                                                                Text("Xóa", style: TextStyle(fontSize: 13)),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _formatTime(timestamp),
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
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // PHẦN INPUT BÌNH LUẬN
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        decoration: const InputDecoration(
                          hintText: "Viết bình luận...",
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send, color: Colors.blue),
                      onPressed: () => _sendComment(postOwnerId),
                    )
                  ],
                ),
              )
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }
}