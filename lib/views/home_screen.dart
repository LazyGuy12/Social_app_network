import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'create_post_screen.dart';
import '../widgets/post_item.dart'; // <--- QUAN TRỌNG: Import Widget PostItem

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  // --- Hàm hỗ trợ Xóa bài (Copy từ logic cũ hoặc Profile) ---
  Future<void> _deletePost(String postId) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Xóa bài viết?"),
        content: const Text("Hành động này không thể hoàn tác."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Hủy")),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Xóa", style: TextStyle(color: Colors.red))),
        ],
      ),
    ) ?? false;

    if (confirm) {
      await _firestore.collection('posts').doc(postId).delete();
    }
  }

  // --- Hàm hỗ trợ Sửa bài ---
  Future<void> _editPost(String postId, String currentContent) async {
    TextEditingController editController = TextEditingController(text: currentContent);
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Sửa bài viết"),
        content: TextField(controller: editController, maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () async {
              if (editController.text.trim().isNotEmpty) {
                await _firestore.collection('posts').doc(postId).update({'content': editController.text.trim()});
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text("Lưu"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreatePostScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder(
        stream: _firestore
            .collection('posts')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Lỗi: ${snapshot.error}"));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Chưa có bài viết nào."));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var post = snapshot.data!.docs[index];
              Map<String, dynamic> data = post.data() as Map<String, dynamic>;

              // --- THAY ĐỔI Ở ĐÂY: Dùng PostItem thay vì Card thủ công ---
              return PostItem(
                data: data,
                postId: post.id,
                isOwner: data['userId'] == currentUserId, // Kiểm tra chính chủ để hiện nút xóa/sửa
                onDelete: _deletePost, // Truyền hàm xóa
                onEdit: _editPost,     // Truyền hàm sửa
              );
              // -----------------------------------------------------------
            },
          );
        },
      ),
    );
  }
}