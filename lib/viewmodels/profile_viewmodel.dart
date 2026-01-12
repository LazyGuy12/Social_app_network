import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
// Sửa dòng này thành đường dẫn tương đối cho an toàn
import '../services/friend_service.dart'; 
import '../models/user_model.dart';

class ProfileViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FriendService _friendService = FriendService();

  // --- PHẦN QUẢN LÝ BẠN BÈ ---
  String _friendStatus = 'none'; // none, sent, friend, received, me

  String get friendStatus => _friendStatus;
  
  // Hàm kiểm tra trạng thái khi vào trang Profile
  Future<void> checkFriendStatus(String currentUserId, String targetUserId) async {
    if (currentUserId == targetUserId) {
      _friendStatus = 'me'; // Là chính mình
    } else {
      _friendStatus = await _friendService.checkFriendStatus(currentUserId, targetUserId);
    }
    notifyListeners();
  }
  
  // Các hành động Button gọi vào đây (Gửi, Hủy, Chấp nhận, Xóa)
  Future<void> handleFriendAction(String currentUserId, String targetUserId) async {
    // 1. Chưa là gì -> Gửi lời mời
    if (_friendStatus == 'none') {
      await _friendService.sendFriendRequest(currentUserId, targetUserId);
      _friendStatus = 'sent';
    } 
    // 2. Đã gửi -> Hủy lời mời
    else if (_friendStatus == 'sent') {
      await _friendService.cancelFriendRequest(currentUserId, targetUserId);
      _friendStatus = 'none';
    } 
    // 3. Được mời -> Chấp nhận
    else if (_friendStatus == 'received') {
      await _friendService.acceptFriendRequest(currentUserId, targetUserId);
      _friendStatus = 'friend';
    } 
    // 4. Đã là bạn -> Hủy kết bạn (Unfriend)
    else if (_friendStatus == 'friend') {
      await _friendService.unfriend(currentUserId, targetUserId);
      _friendStatus = 'none';
    }
    notifyListeners();
  }

  // --- PHẦN QUẢN LÝ PROFILE CŨ (GIỮ NGUYÊN) ---
  UserModel? _userProfile;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Lấy thông tin profile từ Firestore
  Future<void> loadUserProfile(String uid) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      
      if (doc.exists) {
        _userProfile = UserModel.fromMap(doc.data() as Map<String, dynamic>);
      } else {
        // Nếu document không tồn tại, tạo UserModel từ FirebaseAuth (Fallback)
        final user = FirebaseAuth.instance.currentUser;
        if (user != null && user.uid == uid) {
          _userProfile = UserModel(
            uid: user.uid,
            email: user.email ?? '',
            displayName: user.displayName ?? 'Người dùng',
            username: '',
            photoUrl: user.photoURL ?? '',
            bio: 'Chưa có tiểu sử',
          );
        }
      }
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = "Không thể tải thông tin người dùng: $e";
      notifyListeners();
    }
  }

  // Khởi tạo profile mới cho người dùng vừa đăng ký
  Future<bool> initializeNewProfile({
    required String displayName,
    required String username,
    String bio = '',
    String photoUrl = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _isLoading = false;
        _errorMessage = "Không tìm thấy người dùng hiện tại";
        notifyListeners();
        return false;
      }

      // Tạo UserModel mới
      _userProfile = UserModel(
        uid: user.uid,
        email: user.email ?? '',
        displayName: displayName,
        username: username,
        photoUrl: photoUrl,
        bio: bio,
        createdAt: DateTime.now(),
      );

      // Lưu vào Firestore
      await _firestore.collection('users').doc(user.uid).update({
        'displayName': displayName,
        'username': username,
        'bio': bio,
        'photoUrl': photoUrl,
      });

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = "Lỗi khởi tạo profile: $e";
      notifyListeners();
      return false;
    }
  }

  // Cập nhật thông tin profile
  Future<bool> updateProfile({
    String? displayName,
    String? username,
    String? bio,
    String? photoUrl,
  }) async {
    if (_userProfile == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      Map<String, dynamic> updates = {};
      
      if (displayName != null) updates['displayName'] = displayName;
      if (username != null) updates['username'] = username;
      if (bio != null) updates['bio'] = bio;
      if (photoUrl != null) updates['photoUrl'] = photoUrl;

      await _firestore.collection('users').doc(_userProfile!.uid).update(updates);
      
      // Cập nhật local state
      _userProfile = _userProfile!.copyWith(
        displayName: displayName ?? _userProfile!.displayName,
        username: username ?? _userProfile!.username,
        bio: bio ?? _userProfile!.bio,
        photoUrl: photoUrl ?? _userProfile!.photoUrl,
      );
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = "Không thể cập nhật profile: $e";
      notifyListeners();
      return false;
    }
  }

  // Load profile của current user
  Future<void> loadCurrentUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await loadUserProfile(user.uid);
    }
  }
}