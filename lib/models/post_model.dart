class PostModel {
  final String id;
  final String userId;
  final String userName;
  final String? userAvatar;
  final String content;
  final String? imageUrl;
  final DateTime timestamp;
  final int likeCount;
  final int commentCount;
  final List<String> likes;     // Thêm dòng này
  final List<String> dislikes;  // Thêm dòng này

  PostModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.userAvatar,
    required this.content,
    this.imageUrl,
    required this.timestamp,
    this.likeCount = 0,
    this.commentCount = 0,
    this.likes = const [],    // Thêm dòng này
    this.dislikes = const [], // Thêm dòng này
  });

  // Chuyển từ Object sang Map để lưu lên Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userAvatar': userAvatar,
      'content': content,
      'imageUrl': imageUrl,
      'timestamp': timestamp,
      'likeCount': likeCount,
      'commentCount': commentCount,
      'likes': likes,       // Thêm dòng này
      'dislikes': dislikes, // Thêm dòng này
    };
  }

  // Chuyển từ Map của Firestore về Object dùng trong app
  factory PostModel.fromMap(Map<String, dynamic> map) {
    return PostModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? 'No Name',
      userAvatar: map['userAvatar'],
      content: map['content'] ?? '',
      imageUrl: map['imageUrl'],
      timestamp: (map['timestamp'] as dynamic).toDate(),
      likeCount: map['likeCount'] ?? 0,
      commentCount: map['commentCount'] ?? 0,
      // Lưu ý ép kiểu về List<String> để tránh lỗi
      likes: List<String>.from(map['likes'] ?? []),        
      dislikes: List<String>.from(map['dislikes'] ?? []),
    );
  }
}