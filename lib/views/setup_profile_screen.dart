import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // Cần cài package này
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../viewmodels/profile_viewmodel.dart';
import '../services/auth_service.dart'; // Để check username
import 'main_screen.dart'; // Trang chủ
import '../services/storage_service.dart';

class SetupProfileScreen extends StatefulWidget {
  const SetupProfileScreen({super.key});

  @override
  State<SetupProfileScreen> createState() => _SetupProfileScreenState();
}

class _SetupProfileScreenState extends State<SetupProfileScreen> {
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final AuthService _authService = AuthService();
  
  File? _imageFile;
  String? _googlePhotoUrl; // Lưu URL ảnh từ Google
  bool _isLoading = false;
  String? _usernameError;

  @override
  void initState() {
    super.initState();
    _loadCurrentUserInfo();
  }

  // Load thông tin user hiện tại (từ Firebase Auth + Firestore)
  Future<void> _loadCurrentUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        // Lấy displayName từ Auth
        _displayNameController.text = user.displayName ?? '';
        // Lưu ảnh Google
        _googlePhotoUrl = user.photoURL;
        // Username luôn để trống để người dùng nhập
        _usernameController.text = '';
      });
    }
  }

  // Hàm chọn ảnh
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() {
        _imageFile = File(image.path);
        // Khi chọn ảnh mới, bỏ ảnh Google cũ
      });
    }
  }

  // Hàm xử lý Lưu
  Future<void> _submitProfile() async {
    setState(() { _isLoading = true; _usernameError = null; });
    
    final String displayName = _displayNameController.text.trim();
    final String username = _usernameController.text.trim().toLowerCase(); // Username thường viết thường

    // 1. Validate cơ bản
    if (displayName.isEmpty || username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập đủ thông tin")),
      );
      setState(() => _isLoading = false);
      return;
    }

    // 2. Validate Username (không dấu cách, ký tự đặc biệt)
    final validCharacters = RegExp(r'^[a-zA-Z0-9._]+$');
    if (!validCharacters.hasMatch(username)) {
       setState(() {
        _usernameError = "Username chỉ chứa chữ, số, dấu chấm và gạch dưới";
        _isLoading = false;
      });
      return;
    }

    // 3. Kiểm tra trùng Username trên Server
    bool isTaken = await _authService.isUsernameTaken(username);
    if (isTaken) {
      setState(() {
        _usernameError = "Username này đã được sử dụng, vui lòng chọn tên khác";
        _isLoading = false;
      });
      return;
    }

    // 4. Xử lý upload ảnh (nếu có ảnh mới hoặc Google)
    String photoUrl = "";
    
    // Nếu chọn ảnh mới từ gallery
    if (_imageFile != null) {
      String? url = await StorageService().uploadImage(_imageFile!);
      if (url != null) {
        photoUrl = url;
      }
    } 
    // Nếu không chọn ảnh mới, dùng ảnh từ Google
    else if (_googlePhotoUrl != null && _googlePhotoUrl!.isNotEmpty) {
      photoUrl = _googlePhotoUrl!;
    }

    // 5. Khởi tạo profile mới (Gọi qua ViewModel)
    final profileViewModel = context.read<ProfileViewModel>();
    
    bool success = await profileViewModel.initializeNewProfile(
      displayName: displayName,
      username: username,
      bio: '',
      photoUrl: photoUrl,
    );

    if (success && mounted) {
      // Chuyển sang trang chủ và xóa các trang trước đó
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
        (route) => false,
      );
    } else {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Có lỗi xảy ra, vui lòng thử lại")),
      );
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Hoàn tất hồ sơ"), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Avatar Picker
            GestureDetector(
              onTap: _pickImage,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.grey[300],
                    backgroundImage: _imageFile != null 
                      ? FileImage(_imageFile!) 
                      : (_googlePhotoUrl != null ? NetworkImage(_googlePhotoUrl!) : null),
                    child: (_imageFile == null && _googlePhotoUrl == null)
                      ? const Icon(Icons.person, size: 60, color: Colors.grey) 
                      : null,
                  ),
                  Positioned(
                    bottom: 0, right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 30),
            
            // Tên hiển thị (Display Name)
            TextField(
              controller: _displayNameController,
              decoration: const InputDecoration(
                labelText: "Tên hiển thị (Tên profile)",
                hintText: "Ví dụ: Km Nguyen",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.badge),
              ),
            ),
            const SizedBox(height: 20),
            
            // Username (Handle)
            TextField(
              controller: _usernameController,
              decoration: InputDecoration(
                labelText: "Username (ID duy nhất)",
                hintText: "Ví dụ: kmnguyen.1234",
                border: const OutlineInputBorder(),
                prefixText: "@ ", // Hiển thị chữ @ phía trước
                prefixStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                errorText: _usernameError,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Username dùng để tìm kiếm và định danh bạn trên hệ thống.",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitProfile,
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text("Hoàn thành"),
              ),
            )
          ],
        ),
      ),
    );
  }
}