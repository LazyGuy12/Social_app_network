// models/notification_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String senderId;      // Người gây ra hành động (người like/comment)
  final String senderName;
  final String senderAvatar;
  final String recipientId;   // Người nhận thông báo (chủ bài viết hoặc bạn bè)
  final String type;          // 'like', 'dislike', 'comment', 'new_post'
  final String postId;        // ID bài viết liên quan
  final String message;       // Nội dung hiển thị (VD: "đã bình luận bài viết của bạn")
  final DateTime timestamp;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderAvatar,
    required this.recipientId,
    required this.type,
    required this.postId,
    required this.message,
    required this.timestamp,
    this.isRead = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'senderAvatar': senderAvatar,
      'recipientId': recipientId,
      'type': type,
      'postId': postId,
      'message': message,
      'timestamp': timestamp,
      'isRead': isRead,
    };
  }
}