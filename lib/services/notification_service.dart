import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. Gửi thông báo (Sửa logic tạo ID)
  Future<void> sendNotification({
    required String senderId,
    required String recipientId,
    required String type, // 'like', 'dislike', 'comment', 'new_post'
    required String postId,
    required String message,
  }) async {
    if (senderId == recipientId) return;

    try {
      DocumentSnapshot userDoc = await _firestore.collection('users').doc(senderId).get();
      UserModel sender = UserModel.fromMap(userDoc.data() as Map<String, dynamic>);

      // --- LOGIC QUAN TRỌNG MỚI ---
      String notificationId;
      
      // Nếu là like hoặc dislike, ta ép buộc ID phải cố định để không bị trùng lặp
      if (type == 'like' || type == 'dislike') {
        notificationId = "${senderId}_${postId}_${type}";
      } else {
        // Comment hoặc bài viết mới thì cho phép tạo nhiều, nên dùng ID ngẫu nhiên
        notificationId = _firestore.collection('notifications').doc().id;
      }
      // ----------------------------

      NotificationModel noti = NotificationModel(
        id: notificationId,
        senderId: senderId,
        senderName: sender.displayName,
        senderAvatar: sender.photoUrl,
        recipientId: recipientId,
        type: type,
        postId: postId,
        message: message,
        timestamp: DateTime.now(),
        isRead: false,
      );

      // Dùng .set() để ghi đè nếu đã tồn tại (tránh spam)
      await _firestore.collection('notifications').doc(notificationId).set(noti.toMap());
      
    } catch (e) {
      print("Lỗi gửi thông báo: $e");
    }
  }

  // 2. Xóa thông báo (Sửa lại để xóa theo ID cố định -> Nhanh và chính xác tuyệt đối)
  Future<void> deleteNotification({
    required String senderId,
    required String recipientId, // Giữ tham số này cho thống nhất nhưng logic like không cần dùng đến
    required String type,
    required String postId,
  }) async {
    try {
      if (type == 'like' || type == 'dislike') {
        // Tái tạo lại cái ID cố định lúc nãy để xóa
        String notificationId = "${senderId}_${postId}_${type}";
        await _firestore.collection('notifications').doc(notificationId).delete();
      } else {
        // Giữ logic cũ cho các loại khác nếu cần (ít dùng)
      }
    } catch (e) {
      print("Lỗi xóa thông báo: $e");
    }
  }

  // ... (Giữ nguyên hàm sendNewPostNotificationToFriends) ...
   Future<void> sendNewPostNotificationToFriends(String currentUserId, String postId) async {
    try {
      QuerySnapshot friendQuery = await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('friends')
          .get();

      for (var doc in friendQuery.docs) {
        String friendId = doc.id;
        await sendNotification(
          senderId: currentUserId, 
          recipientId: friendId, 
          type: 'new_post', 
          postId: postId, 
          message: "vừa đăng một bài viết mới."
        );
      }
    } catch (e) {
      print("Lỗi gửi thông báo bạn bè: $e");
    }
  }

  // 1. ĐÁNH DẤU TẤT CẢ ĐÃ ĐỌC
  Future<void> markAllAsRead(String recipientId) async {
    try {
      // Tìm tất cả thông báo CHƯA đọc của user này
      QuerySnapshot snapshot = await _firestore
          .collection('notifications')
          .where('recipientId', isEqualTo: recipientId)
          .where('isRead', isEqualTo: false)
          .get();

      if (snapshot.docs.isEmpty) return;

      // Dùng Batch để update một lần
      WriteBatch batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
      
    } catch (e) {
      print("Lỗi đánh dấu đã đọc: $e");
    }
  }

  // 2. XÓA TẤT CẢ THÔNG BÁO ĐÃ ĐỌC
  Future<void> deleteAllRead(String recipientId) async {
    try {
      // Tìm tất cả thông báo ĐÃ đọc
      QuerySnapshot snapshot = await _firestore
          .collection('notifications')
          .where('recipientId', isEqualTo: recipientId)
          .where('isRead', isEqualTo: true)
          .get();

      if (snapshot.docs.isEmpty) return;

      // Dùng Batch để xóa một lần
      WriteBatch batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

    } catch (e) {
      print("Lỗi xóa thông báo: $e");
    }
  }

}