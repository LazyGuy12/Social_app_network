import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../viewmodels/profile_viewmodel.dart';
import '../viewmodels/chat_viewmodel.dart';
import 'create_post_screen.dart';
import 'chat_detail_screen.dart';
import '../widgets/post_item.dart';

class ProfileScreen extends StatefulWidget {
  final String? visitedUserId; // ID người cần xem (null = xem chính mình)

  const ProfileScreen({super.key, this.visitedUserId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Lấy ID hiện tại của người đang đăng nhập
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  
  // Các biến xác định trạng thái
  late bool isMe;
  late String targetUid;

  @override
  void initState() {
    super.initState();
    
    // Logic: Nếu visitedUserId null hoặc trùng với ID mình -> Là chính mình
    targetUid = widget.visitedUserId ?? currentUserId;
    isMe = targetUid == currentUserId;

    // Load dữ liệu ngay khi màn hình hiện lên
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final viewModel = context.read<ProfileViewModel>();
      
      // 1. Load thông tin cá nhân (Tên, ảnh, bio...)
      viewModel.loadUserProfile(targetUid);
      
      // 2. Kiểm tra trạng thái bạn bè (Bạn bè, Đã gửi, Đã nhận...)
      viewModel.checkFriendStatus(currentUserId, targetUid); 
    });
  }

  // --- HÀM 1: Xóa bài viết ---
  Future<void> _deletePost(String postId) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Xóa bài viết?"),
        content: const Text("Bạn có chắc chắn muốn xóa bài viết này không?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Hủy"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Xóa", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      try {
        await FirebaseFirestore.instance.collection('posts').doc(postId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Đã xóa bài viết")),
          );
        }
      } catch (e) {
        print("Lỗi xóa bài: $e");
      }
    }
  }

  // --- HÀM 2: Chỉnh sửa bài viết ---
  Future<void> _editPost(String postId, String currentContent) async {
    TextEditingController editController = TextEditingController(text: currentContent);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Chỉnh sửa bài viết"),
        content: TextField(
          controller: editController,
          maxLines: 5,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Hủy"),
          ),
          ElevatedButton(
            onPressed: () async {
              if (editController.text.trim().isNotEmpty) {
                await FirebaseFirestore.instance
                    .collection('posts')
                    .doc(postId)
                    .update({'content': editController.text.trim()});
                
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
    return Consumer<ProfileViewModel>(
      builder: (context, profileViewModel, child) {
        // Màn hình loading khi chưa tải xong
        if (profileViewModel.isLoading) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final userProfile = profileViewModel.userProfile;
        
        // Xử lý dữ liệu hiển thị (tránh null)
        final String avatarUrl = (userProfile?.photoUrl?.isNotEmpty == true ? userProfile?.photoUrl : null) ?? "";
        final String displayName = userProfile?.displayName ?? "Người dùng";
        final String username = userProfile?.username ?? "username";
        final String bio = userProfile?.bio ?? "Chưa có tiểu sử";
        // final String coverUrl = ""; // Có thể thêm logic ảnh bìa sau này

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              displayName, 
              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
            actions: [
              // Chỉ hiện nút tìm kiếm nếu là profile của chính mình
              if (isMe) 
                IconButton(icon: const Icon(Icons.search, color: Colors.black), onPressed: () {}),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                // --- PHẦN 1: HEADER (Ảnh bìa + Avatar) ---
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomLeft,
                  children: [
                    Container(height: 200, color: Colors.grey[300]), // Ảnh bìa xám tạm thời
                    Positioned(
                      bottom: -50, left: 20,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.grey[300],
                          backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
                          child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 60, color: Colors.grey) : null,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 60),

                // --- PHẦN 2: THÔNG TIN VÀ NÚT BẤM ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      Text("@$username", style: const TextStyle(fontSize: 14, color: Colors.grey)),
                      const SizedBox(height: 8),
                      Text(bio, style: const TextStyle(fontSize: 16, color: Colors.black54)),
                      const SizedBox(height: 20),
                      
                      // --- LOGIC ĐỔI NÚT DỰA TRÊN TRẠNG THÁI ---
                      Builder(
                        builder: (context) {
                          // Lấy trạng thái từ ViewModel
                          String status = profileViewModel.friendStatus; // 'none', 'sent', 'received', 'friend'

                          // Cấu hình giao diện nút mặc định
                          String btnText = "Kết bạn";
                          IconData btnIcon = Icons.person_add;
                          Color btnColor = const Color(0xFF1877F2); // Xanh Facebook

                          if (isMe) {
                            btnText = "Thêm bài viết";
                            btnIcon = Icons.add;
                          } else {
                            switch (status) {
                              case 'sent':
                                btnText = "Hủy lời mời";
                                btnIcon = Icons.cancel_schedule_send;
                                btnColor = Colors.grey;
                                break;
                              case 'received':
                                btnText = "Chấp nhận";
                                btnIcon = Icons.check;
                                btnColor = Colors.green;
                                break;
                              case 'friend':
                                btnText = "Bạn bè";
                                btnIcon = Icons.people;
                                btnColor = Colors.green;
                                break;
                              default: // 'none'
                                btnText = "Kết bạn";
                                btnIcon = Icons.person_add;
                                btnColor = const Color(0xFF1877F2);
                            }
                          }

                          return Row(
                            children: [
                              // NÚT 1: HÀNH ĐỘNG CHÍNH (Kết bạn/Thêm bài)
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    if (isMe) {
                                      Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePostScreen()));
                                    } else {
                                      // Gọi hàm xử lý kết bạn trong ViewModel
                                      await profileViewModel.handleFriendAction(currentUserId, targetUid);
                                    }
                                  },
                                  icon: Icon(btnIcon, color: Colors.white),
                                  label: Text(btnText, style: const TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(backgroundColor: btnColor),
                                ),
                              ),
                              
                              const SizedBox(width: 10),

                              // NÚT 2: HÀNH ĐỘNG PHỤ (Nhắn tin/Sửa profile)
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    if (isMe) {
                                      // TODO: Chức năng chỉnh sửa profile
                                    } else {
                                      // Nhắn tin - tạo hoặc lấy conversation
                                      try {
                                        final chatViewModel = context.read<ChatViewModel>();
                                        final conversationId = await chatViewModel.getOrCreateConversation(targetUid);
                                        
                                        if (mounted) {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => ChatDetailScreen(
                                                conversationId: conversationId,
                                                otherUserId: targetUid,
                                                otherUserName: displayName,
                                                otherUserAvatar: avatarUrl,
                                              ),
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text("Lỗi: $e")),
                                          );
                                        }
                                      }
                                    }
                                  },
                                  icon: Icon(isMe ? Icons.edit : Icons.chat, color: Colors.black),
                                  label: Text(isMe ? "Chỉnh sửa" : "Nhắn tin", style: const TextStyle(color: Colors.black)),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[300], elevation: 0),
                                ),
                              ),
                            ],
                          );
                        }
                      ), 
                    ],
                  ),
                ),
                
                const Divider(height: 30, thickness: 1),

                // --- PHẦN 3: DANH SÁCH BÀI VIẾT ---
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('posts')
                      .where('userId', isEqualTo: targetUid) // Lọc theo người đang xem
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator());
                    }
                    
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Padding(padding: EdgeInsets.all(20), child: Text("Chưa có bài viết nào"));
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        var post = snapshot.data!.docs[index];
                        return PostItem(
                          data: post.data() as Map<String, dynamic>,
                          postId: post.id,
                          isOwner: isMe, // Quan trọng: Chỉ hiện nút xóa/sửa nếu là chính mình
                          onEdit: _editPost,   // Đã gắn hàm sửa
                          onDelete: _deletePost, // Đã gắn hàm xóa
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}