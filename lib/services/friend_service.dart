import 'package:cloud_firestore/cloud_firestore.dart';

class FriendService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection tham chiếu
  CollectionReference _usersCol = FirebaseFirestore.instance.collection('users');

  // 1. Gửi lời mời kết bạn
  Future<void> sendFriendRequest(String currentUserId, String targetUserId) async {
    // Thêm vào danh sách "đã gửi" của mình
    await _usersCol.doc(currentUserId).collection('sent_requests').doc(targetUserId).set({});
    // Thêm vào danh sách "nhận được" của người kia
    await _usersCol.doc(targetUserId).collection('received_requests').doc(currentUserId).set({});
  }

  // 2. Hủy lời mời (khi mình đã gửi nhưng đổi ý)
  Future<void> cancelFriendRequest(String currentUserId, String targetUserId) async {
    await _usersCol.doc(currentUserId).collection('sent_requests').doc(targetUserId).delete();
    await _usersCol.doc(targetUserId).collection('received_requests').doc(currentUserId).delete();
  }

  // 3. Từ chối lời mời (khi người ta gửi cho mình)
  Future<void> declineFriendRequest(String currentUserId, String targetUserId) async {
    // Xóa trong danh sách nhận của mình
    await _usersCol.doc(currentUserId).collection('received_requests').doc(targetUserId).delete();
    // Xóa trong danh sách gửi của họ
    await _usersCol.doc(targetUserId).collection('sent_requests').doc(currentUserId).delete();
  }

  // 4. Chấp nhận kết bạn
  Future<void> acceptFriendRequest(String currentUserId, String targetUserId) async {
    // Xóa các request cũ
    await declineFriendRequest(currentUserId, targetUserId);

    // Thêm vào danh sách bạn bè của CẢ HAI
    await _usersCol.doc(currentUserId).collection('friends').doc(targetUserId).set({});
    await _usersCol.doc(targetUserId).collection('friends').doc(currentUserId).set({});

    // Tạo notification cho người gửi lời mời (targetUserId)
    // Lấy thông tin người chấp nhận (currentUserId)
    DocumentSnapshot accepterDoc = await _usersCol.doc(currentUserId).get();
    String accepterName = accepterDoc['displayName'] ?? 'Người dùng';
    String accepterAvatar = accepterDoc['photoUrl'] ?? '';

    // Tạo notification
    await _firestore.collection('notifications').add({
      'recipientId': targetUserId, // Người nhận thông báo (người gửi lời mời)
      'senderId': currentUserId, // Người gửi thông báo (người chấp nhận)
      'senderName': accepterName,
      'senderAvatar': accepterAvatar,
      'type': 'friend_accept', // Loại thông báo
      'message': '$accepterName đã chấp nhận lời mời kết bạn của bạn',
      'isRead': false,
      'timestamp': DateTime.now(),
      'relatedUserId': currentUserId, // ID bạn bè vừa kết
    });
  }

  // 5. Hủy kết bạn (Unfriend)
  Future<void> unfriend(String currentUserId, String targetUserId) async {
    await _usersCol.doc(currentUserId).collection('friends').doc(targetUserId).delete();
    await _usersCol.doc(targetUserId).collection('friends').doc(currentUserId).delete();
  }

  // 6. Kiểm tra trạng thái mối quan hệ
  // Trả về: 'friend', 'sent', 'received', hoặc 'none'
  Future<String> checkFriendStatus(String currentUserId, String targetUserId) async {
    // Check xem có phải bạn không
    DocumentSnapshot friendDoc = await _usersCol.doc(currentUserId).collection('friends').doc(targetUserId).get();
    if (friendDoc.exists) return 'friend';

    // Check xem mình có gửi lời mời không
    DocumentSnapshot sentDoc = await _usersCol.doc(currentUserId).collection('sent_requests').doc(targetUserId).get();
    if (sentDoc.exists) return 'sent';

    // Check xem người ta có gửi cho mình không
    DocumentSnapshot receivedDoc = await _usersCol.doc(currentUserId).collection('received_requests').doc(targetUserId).get();
    if (receivedDoc.exists) return 'received';

    return 'none';
  }
}