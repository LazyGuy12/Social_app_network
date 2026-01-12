import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart'; // Đảm bảo đã import StorageService
import '../models/post_model.dart';
import '../models/user_model.dart';

class PostViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notiService = NotificationService();
  final StorageService _storageService = StorageService();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // --- 1. LOGIC ĐĂNG BÀI (Code cũ phục hồi lại) ---
  Future<bool> createPost(String content, File? imageFile) async {
    _isLoading = true;
    notifyListeners();

    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) throw Exception("Chưa đăng nhập");

      DocumentSnapshot userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      UserModel userModel = UserModel.fromMap(userDoc.data() as Map<String, dynamic>);

      String imageUrl = '';
      if (imageFile != null) {
        String? url = await _storageService.uploadImage(imageFile);
        if (url != null) {
          imageUrl = url;
        } else {
          _isLoading = false;
          notifyListeners();
          return false;
        }
      }

      DocumentReference docRef = _firestore.collection('posts').doc();

      PostModel newPost = PostModel(
        id: docRef.id,
        userId: userModel.uid,
        userName: userModel.displayName,
        userAvatar: userModel.photoUrl,
        content: content,
        imageUrl: imageUrl,
        timestamp: DateTime.now(),
        likeCount: 0,
        commentCount: 0,
        likes: [],      // Thêm khởi tạo mảng rỗng
        dislikes: [],   // Thêm khởi tạo mảng rỗng
      );

      await docRef.set(newPost.toMap());

      // Gửi thông báo cho bạn bè
      await _notiService.sendNewPostNotificationToFriends(userModel.uid, docRef.id);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print("Lỗi đăng bài: $e");
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // --- 2. LOGIC TƯƠNG TÁC (Like/Dislike) ---
  Future<void> handleInteraction(String postId, String postOwnerId, String type) async {
    String currentUid = FirebaseAuth.instance.currentUser!.uid;
    DocumentReference postRef = _firestore.collection('posts').doc(postId);

    try {
      await _firestore.runTransaction((transaction) async {
        DocumentSnapshot snapshot = await transaction.get(postRef);
        if (!snapshot.exists) return;

        Map<String, dynamic> data = snapshot.data() as Map<String, dynamic>;
        List<String> likes = List<String>.from(data['likes'] ?? []);
        List<String> dislikes = List<String>.from(data['dislikes'] ?? []);

        if (type == 'like') {
          if (likes.contains(currentUid)) {
            // UNLIKE: Xóa UID khỏi mảng likes + Xóa thông báo Like
            likes.remove(currentUid);
            _notiService.deleteNotification(
              senderId: currentUid, recipientId: postOwnerId, type: 'like', postId: postId
            );
          } else {
            // LIKE MỚI: Thêm UID + Gửi thông báo Like
            likes.add(currentUid);
            
            // Nếu đang Dislike thì bỏ Dislike đi + Xóa thông báo Dislike (nếu có)
            if (dislikes.contains(currentUid)) {
               dislikes.remove(currentUid);
               _notiService.deleteNotification(
                 senderId: currentUid, recipientId: postOwnerId, type: 'dislike', postId: postId
               );
            }

            _notiService.sendNotification(
              senderId: currentUid, recipientId: postOwnerId, type: 'like', postId: postId, message: "đã thích bài viết của bạn."
            );
          }
        } else if (type == 'dislike') {
          if (dislikes.contains(currentUid)) {
            // UN-DISLIKE
            dislikes.remove(currentUid);
            _notiService.deleteNotification(
              senderId: currentUid, recipientId: postOwnerId, type: 'dislike', postId: postId
            );
          } else {
            // DISLIKE MỚI
            dislikes.add(currentUid);
            
             // Nếu đang Like thì bỏ Like đi + Xóa thông báo Like (nếu có)
            if (likes.contains(currentUid)) {
              likes.remove(currentUid);
              _notiService.deleteNotification(
                senderId: currentUid, recipientId: postOwnerId, type: 'like', postId: postId
              );
            }

            _notiService.sendNotification(
              senderId: currentUid, recipientId: postOwnerId, type: 'dislike', postId: postId, message: "không thích bài viết của bạn."
            );
          }
        }

        transaction.update(postRef, {
          'likes': likes,
          'dislikes': dislikes,
          'likeCount': likes.length,
        });
      });
    } catch (e) {
      print("Lỗi tương tác: $e");
    }
  }

  // --- 3. LOGIC COMMENT ---
  Future<void> sendComment(String postId, String postOwnerId, String content) async {
    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      DocumentSnapshot userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      String userName = userDoc['displayName'] ?? "Người dùng"; 
      String userAvatar = userDoc['photoUrl'] ?? "";

      await _firestore.collection('posts').doc(postId).collection('comments').add({
        'userId': currentUser.uid,
        'userName': userName,
        'userAvatar': userAvatar,
        'content': content,
        'timestamp': DateTime.now(),
      });

      await _firestore.collection('posts').doc(postId).update({
        'commentCount': FieldValue.increment(1)
      });

      await _notiService.sendNotification(
        senderId: currentUser.uid,
        recipientId: postOwnerId,
        type: 'comment',
        postId: postId,
        message: "đã bình luận: \"$content\""
      );
    } catch (e) {
      print("Lỗi comment: $e");
    }
  }
}