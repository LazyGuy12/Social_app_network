import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/chat_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Tạo hoặc lấy cuộc hội thoại 1-1
  Future<String> getOrCreateConversation(String otherUserId) async {
    try {
      String currentUserId = _auth.currentUser!.uid;
      
      // Tạo ID cuộc hội thoại từ 2 user ID (sắp xếp để đảm bảo unique)
      List<String> ids = [currentUserId, otherUserId]..sort();
      String conversationId = ids.join('_');

      // Kiểm tra xem cuộc hội thoại đã tồn tại chưa
      DocumentSnapshot doc = await _firestore.collection('conversations').doc(conversationId).get();

      if (!doc.exists) {
        // Lấy thông tin 2 user
        DocumentSnapshot currentUserDoc = await _firestore.collection('users').doc(currentUserId).get();
        DocumentSnapshot otherUserDoc = await _firestore.collection('users').doc(otherUserId).get();

        String currentUserName = currentUserDoc['displayName'] ?? 'Người dùng';
        String currentUserAvatar = currentUserDoc['photoUrl'] ?? '';
        String otherUserName = otherUserDoc['displayName'] ?? 'Người dùng';
        String otherUserAvatar = otherUserDoc['photoUrl'] ?? '';

        // Tạo cuộc hội thoại mới
        await _firestore.collection('conversations').doc(conversationId).set({
          'participantIds': [currentUserId, otherUserId],
          'participantNames': {
            currentUserId: currentUserName,
            otherUserId: otherUserName,
          },
          'participantAvatars': {
            currentUserId: currentUserAvatar,
            otherUserId: otherUserAvatar,
          },
          'lastMessage': '',
          'lastMessageSenderId': '',
          'lastMessageTime': DateTime.now(),
          'readStatus': {
            currentUserId: true,
            otherUserId: true,
          },
        });
      }

      return conversationId;
    } catch (e) {
      print("Lỗi tạo cuộc hội thoại: $e");
      rethrow;
    }
  }

  // Gửi tin nhắn
  Future<void> sendMessage(String conversationId, String content, String otherUserId) async {
    try {
      String currentUserId = _auth.currentUser!.uid;

      // Lấy thông tin user hiện tại
      DocumentSnapshot userDoc = await _firestore.collection('users').doc(currentUserId).get();
      String senderName = userDoc['displayName'] ?? 'Người dùng';
      String senderAvatar = userDoc['photoUrl'] ?? '';

      // Kiểm tra conversation tồn tại không, nếu chưa thì tạo
      DocumentSnapshot convDoc = await _firestore.collection('conversations').doc(conversationId).get();
      if (!convDoc.exists) {
        // Lấy thông tin người kia
        DocumentSnapshot otherUserDoc = await _firestore.collection('users').doc(otherUserId).get();
        String otherUserName = otherUserDoc['displayName'] ?? 'Người dùng';
        String otherUserAvatar = otherUserDoc['photoUrl'] ?? '';

        // Tạo conversation
        await _firestore.collection('conversations').doc(conversationId).set({
          'participantIds': [currentUserId, otherUserId],
          'participantNames': {
            currentUserId: senderName,
            otherUserId: otherUserName,
          },
          'participantAvatars': {
            currentUserId: senderAvatar,
            otherUserId: otherUserAvatar,
          },
          'lastMessage': '',
          'lastMessageSenderId': '',
          'lastMessageTime': DateTime.now(),
          'readStatus': {
            currentUserId: true,
            otherUserId: true,
          },
        });
      }

      // Thêm tin nhắn vào subcollection
      DocumentReference messageRef = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .add({
        'senderId': currentUserId,
        'senderName': senderName,
        'senderAvatar': senderAvatar,
        'content': content,
        'timestamp': DateTime.now(),
        'status': 'delivered', // Mặc định là delivered
        'seenBy': [currentUserId], // Người gửi đã xem
      });

      // Cập nhật thông tin cuộc hội thoại
      await _firestore.collection('conversations').doc(conversationId).update({
        'lastMessage': content,
        'lastMessageSenderId': currentUserId,
        'lastMessageTime': DateTime.now(),
        'readStatus.$currentUserId': true,
        'readStatus.$otherUserId': false, // Người nhận chưa đọc
      });

      // Tăng unread count
      await _firestore.collection('users').doc(otherUserId).update({
        'unreadChatCount': FieldValue.increment(1),
      });
    } catch (e) {
      print("Lỗi gửi tin nhắn: $e");
      rethrow;
    }
  }

  // Đánh dấu tin nhắn là đã xem
  Future<void> markMessagesAsSeen(String conversationId, List<String> messageIds) async {
    try {
      String currentUserId = _auth.currentUser!.uid;

      for (String messageId in messageIds) {
        await _firestore
            .collection('conversations')
            .doc(conversationId)
            .collection('messages')
            .doc(messageId)
            .update({
          'seenBy': FieldValue.arrayUnion([currentUserId]),
          'status': 'seen',
        });
      }

      // Cập nhật readStatus trong conversation
      await _firestore.collection('conversations').doc(conversationId).update({
        'readStatus.$currentUserId': true,
      });
    } catch (e) {
      print("Lỗi đánh dấu xem tin nhắn: $e");
    }
  }

  // Xóa tin nhắn
  Future<void> deleteMessage(String conversationId, String messageId) async {
    try {
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc(messageId)
          .delete();
    } catch (e) {
      print("Lỗi xóa tin nhắn: $e");
      rethrow;
    }
  }

  // Xóa cuộc hội thoại
  Future<void> deleteConversation(String conversationId) async {
    try {
      // Xóa tất cả tin nhắn
      QuerySnapshot messages = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .get();

      for (QueryDocumentSnapshot msg in messages.docs) {
        await msg.reference.delete();
      }

      // Xóa cuộc hội thoại
      await _firestore.collection('conversations').doc(conversationId).delete();
    } catch (e) {
      print("Lỗi xóa cuộc hội thoại: $e");
      rethrow;
    }
  }

  // Lấy danh sách cuộc hội thoại của user
  Stream<List<ConversationModel>> getConversations() {
    String currentUserId = _auth.currentUser!.uid;

    return _firestore
        .collection('conversations')
        .where('participantIds', arrayContains: currentUserId)
        .snapshots()
        .map((snapshot) {
      List<ConversationModel> conversations = snapshot.docs
          .map((doc) => ConversationModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
      
      // Sắp xếp theo lastMessageTime
      conversations.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
      return conversations;
    });
  }

  // Lấy danh sách tin nhắn trong cuộc hội thoại
  Stream<List<MessageModel>> getMessages(String conversationId) {
    return _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => MessageModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    });
  }

  // Lấy số lượng chat chưa đọc
  Stream<int> getUnreadChatCount() {
    String currentUserId = _auth.currentUser!.uid;

    return _firestore
        .collection('conversations')
        .where('participantIds', arrayContains: currentUserId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .where((doc) => doc['readStatus']?[currentUserId] == false)
          .length;
    });
  }
}
