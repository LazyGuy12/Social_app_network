import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String displayName; //Ten hien thi
  final String username; //Ten dinh danh (khong trung)
  final String photoUrl;
  final String bio;
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.username,
    this.photoUrl = '',
    this.bio = '',
    this.createdAt,
  });

  // Chuyển từ Map (Firestore) sang UserModel
  factory UserModel.fromMap(Map<String, dynamic> map) {
    // Handle Firestore Timestamp for createdAt
    DateTime? createdAtDateTime;
    if (map['createdAt'] != null) {
      final createdAtValue = map['createdAt'];
      if (createdAtValue is Timestamp) {
        createdAtDateTime = createdAtValue.toDate();
      } else if (createdAtValue is String) {
        createdAtDateTime = DateTime.parse(createdAtValue);
      }
    }
    
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'] ?? 'Người dùng',
      username: map['username'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      bio: map['bio'] ?? '',
      createdAt: createdAtDateTime,
    );
  }

  // Chuyển từ UserModel sang Map (để lưu vào Firestore)
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'username': username,
      'photoUrl': photoUrl,
      'bio': bio,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  // Copy with method để tạo bản sao với một số thay đổi
  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? username,
    String? photoUrl,
    String? bio,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
