import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'login_screen.dart';
import 'profile_screen.dart';

class MenuTab extends StatefulWidget {
  const MenuTab({super.key});

  @override
  State<MenuTab> createState() => _MenuTabState();
}

class _MenuTabState extends State<MenuTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Container(
      color: const Color(0xFFF0F2F5), // Màu nền xám đặc trưng Facebook
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Menu",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            // --- THẺ PROFILE (Bấm vào để sang trang cá nhân) ---
            if (user != null)
              StreamBuilder<DocumentSnapshot>(
                stream: _firestore.collection('users').doc(user.uid).snapshots(),
                builder: (context, snapshot) {
                  String displayName = "Người dùng";
                  String photoUrl = user.photoURL ?? "";
                  
                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    displayName = data['displayName'] ?? "Người dùng";
                    // Check for empty string in photoUrl
                    final dbPhotoUrl = data['photoUrl'] as String?;
                    photoUrl = (dbPhotoUrl?.isNotEmpty == true ? dbPhotoUrl : null) ?? photoUrl;
                  }
                  
                  return GestureDetector(
                    onTap: () {
                      // Chuyển sang trang ProfileScreen
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ProfileScreen()),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))
                        ],
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.grey[300],
                            backgroundImage: photoUrl.isEmpty ? null : NetworkImage(photoUrl),
                            child: photoUrl.isEmpty
                                ? const Icon(Icons.person, color: Colors.grey)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded( // <--- BẮT BUỘC PHẢI CÓ EXPANDED
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                  // Không thêm maxLines hay overflow để nó tự động xuống dòng
                                ),
                                const Text(
                                  "Xem trang cá nhân của bạn",
                                  style: TextStyle(color: Colors.grey),
                                  // Dòng này nếu muốn cắt bớt thì để ellipsis, muốn xuống dòng thì xóa 2 dòng dưới đi
                                  overflow: TextOverflow.ellipsis, 
                                  maxLines: 1, 
                                ),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: 20),
            
            // --- CÁC MỤC KHÁC (Demo GridView) ---
            const Text("Lối tắt", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 3, // Hình chữ nhật ngang
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                _buildMenuItem(Icons.groups, "Nhóm", Colors.blue),
                _buildMenuItem(Icons.access_time, "Kỷ niệm", Colors.blue),
                _buildMenuItem(Icons.bookmark, "Đã lưu", Colors.purple),
                _buildMenuItem(Icons.video_library, "Video", Colors.blue),
                _buildMenuItem(Icons.store, "Marketplace", Colors.blue),
                _buildMenuItem(Icons.feed, "Bảng feed", Colors.blue),
              ],
            ),

            const SizedBox(height: 20),
            
            // --- NÚT ĐĂNG XUẤT ---
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[300],
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  // Không cần Navigator.push vì StreamBuilder ở main.dart sẽ tự lo
                },
                child: const Text("Đăng xuất", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Hàm tạo item nhỏ trong menu
  Widget _buildMenuItem(IconData icon, String label, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 1))],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}