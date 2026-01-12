import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore
import 'package:firebase_auth/firebase_auth.dart';     // Import Auth
import 'package:provider/provider.dart';
import 'home_screen.dart'; 
import 'menu_tab.dart';
import 'friend_screen.dart'; // Lưu ý: kiểm tra tên file này trong project của bạn là friend_screen.dart hay friends_screen.dart
import 'search_screen.dart';
import 'notification_screen.dart';
import 'chat_list_screen.dart';
import '../viewmodels/chat_viewmodel.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Color fbBlue = const Color(0xFF1877F2);
    // Lấy ID người dùng hiện tại để query thông báo
    final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: Text(
            'SocialApp',
            style: TextStyle(
              color: fbBlue,
              fontSize: 28.0,
              fontWeight: FontWeight.bold,
              letterSpacing: -1.2,
            ),
          ),
          actions: [
            _buildCircleButton(Icons.add, onPressed: () {}),
            _buildCircleButton(Icons.search, onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            }),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 4.0),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: Consumer<ChatViewModel>(
                  builder: (context, chatViewModel, _) {
                    return _buildBadgeIcon(Icons.chat_bubble, chatViewModel.unreadChatCount);
                  },
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ChatListScreen()),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
          ],
          bottom: TabBar(
            indicatorColor: fbBlue,
            indicatorWeight: 3.0,
            labelColor: fbBlue,
            unselectedLabelColor: Colors.grey[600],
            tabs: [
              // Tab 1: Home
              const Tab(icon: Icon(Icons.home, size: 28)),
              
              // Tab 2: Friends (Đã sửa gọn lại dùng _buildBadgeIcon)
              Tab(
                icon: StreamBuilder<QuerySnapshot>(
                  stream: currentUserId != null 
                      ? FirebaseFirestore.instance
                          .collection('users')
                          .doc(currentUserId)
                          .collection('received_requests')
                          .snapshots()
                      : null, 
                  builder: (context, snapshot) {
                    int requestCount = 0;
                    if (snapshot.hasData) {
                      requestCount = snapshot.data!.docs.length;
                    }
                    // Gọi hàm tái sử dụng logic
                    return _buildBadgeIcon(Icons.people, requestCount);
                  },
                ),
              ),
              
              // Tab 3: Notifications (Đã sửa gọn lại dùng _buildBadgeIcon)
              Tab(
                icon: StreamBuilder<QuerySnapshot>(
                  stream: currentUserId != null 
                      ? FirebaseFirestore.instance
                          .collection('notifications')
                          .where('recipientId', isEqualTo: currentUserId)
                          .where('isRead', isEqualTo: false) // Chỉ đếm tin chưa đọc
                          .snapshots()
                      : null,
                  builder: (context, snapshot) {
                    int notiCount = snapshot.hasData ? snapshot.data!.docs.length : 0;
                    // Gọi hàm tái sử dụng logic
                    return _buildBadgeIcon(Icons.notifications, notiCount);
                  },
                ),
              ),
              
              // Tab 4: Menu
              const Tab(icon: Icon(Icons.menu, size: 28)), 
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            HomeScreen(), 
            FriendsScreen(), 
            NotificationScreen(),
            MenuTab(),    
          ],
        ),
      ),
    );
  }

  // --- HÀM 1: TẠO NÚT TRÒN TRÊN APPBAR ---
  Widget _buildCircleButton(IconData icon, {required VoidCallback onPressed}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4.0),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.black, size: 22),
        onPressed: onPressed,
      ),
    );
  }

  // --- HÀM 2: TẠO ICON CÓ BADGE CHẤM ĐỎ (MỚI THÊM) ---
  Widget _buildBadgeIcon(IconData icon, int count) {
    return Stack(
      children: [
        Icon(icon, size: 28),
        if (count > 0) // Chỉ hiện khi số lượng > 0
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
      ],
    );
  }
}