import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'profile_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: TextField(
          controller: _searchController,
          autofocus: true, // Tự động bật bàn phím
          decoration: const InputDecoration(
            hintText: "Tìm kiếm tên hoặc @username...",
            border: InputBorder.none,
          ),
          onChanged: (value) {
            setState(() {
              _searchQuery = value.toLowerCase(); // Chuyển về chữ thường để so sánh
            });
          },
        ),
      ),
      body: _searchQuery.isEmpty
          ? const Center(child: Text("Nhập tên để tìm kiếm"))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                // Lọc dữ liệu Client-side (Phù hợp với project nhỏ/sinh viên)
                // Vì Firestore không hỗ trợ tìm kiếm "OR" (hoặc tên, hoặc username) dễ dàng
                final results = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['displayName'] ?? "").toString().toLowerCase();
                  final username = (data['username'] ?? "").toString().toLowerCase();
                  
                  return name.contains(_searchQuery) || username.contains(_searchQuery);
                }).toList();

                if (results.isEmpty) {
                  return const Center(child: Text("Không tìm thấy người dùng nào"));
                }

                return ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final data = results[index].data() as Map<String, dynamic>;
                    final String uid = results[index].id;
                    
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: data['photoUrl'] != null && data['photoUrl'] != ""
                            ? NetworkImage(data['photoUrl'])
                            : null,
                        child: data['photoUrl'] == null || data['photoUrl'] == "" 
                            ? const Icon(Icons.person) : null,
                      ),
                      title: Text(data['displayName'] ?? "Người dùng"),
                      subtitle: Text("@${data['username'] ?? ""}"),
                      onTap: () {
                        // Bấm vào thì chuyển sang ProfileScreen của người đó
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ProfileScreen(visitedUserId: uid),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
    );
  }
}