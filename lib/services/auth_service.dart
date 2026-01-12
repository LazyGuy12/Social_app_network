import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // 2. Khởi tạo Firestore

  Future<bool> isUsernameTaken(String username) async {
    try {
      // Tìm trong collection users xem có ai dùng username này chưa
      final QuerySnapshot result = await _firestore
          .collection('users')
          .where('username', isEqualTo: username)
          .get();
      
      // Nếu danh sách kết quả không rỗng => Đã có người dùng
      return result.docs.isNotEmpty;
    } catch (e) {
      print("Lỗi kiểm tra username: $e");
      return true; // Giả sử lỗi là trùng để an toàn
    }
  }

  // Hàm hỗ trợ: Lưu thông tin người dùng vào Firestore
  Future<void> _saveUserToFirestore(User user) async {
    try {
      // Kiểm tra xem user đã có trong Firestore chưa
      DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();

      // Nếu chưa có (người dùng mới), thì tạo mới
      if (!doc.exists) {
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'displayName': user.displayName ?? 'Người dùng mới', // Lấy tên hoặc để mặc định
          'username': '', // Thêm trường username, để trống hoặc xử lý sau
          'photoUrl': user.photoURL ?? '', // Lấy ảnh Google hoặc để trống
          'bio': 'Chưa có tiểu sử',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print("Lỗi lưu user vào Firestore: $e");
    }
  }

  // Đăng ký tài khoản bằng Email/Pass
  Future<User?> signUp(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      
      User? user = result.user;
      
      // 3. Gọi hàm lưu vào Firestore ngay sau khi đăng ký thành công
      if (user != null) {
        await _saveUserToFirestore(user);
      }

      return user;
    } catch (e) {
      print("Lỗi Đăng ký: ${e.toString()}");
      return null;
    }
  }

  /// Đăng nhập bằng Email/Pass
  Future<User?> signIn(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      
      User? user = result.user;

      // BỔ SUNG QUAN TRỌNG:
      // Kiểm tra và tạo dữ liệu cho tài khoản cũ nếu họ chưa có trong Firestore
      if (user != null) {
        await _saveUserToFirestore(user);
      }

      return user;
    } catch (e) {
      print("Lỗi Đăng nhập: ${e.toString()}");
      return null;
    }
  }

  // Đăng xuất
  Future signOut() async {
    await _auth.signOut();
  }

  // Đăng nhập với Google
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      
      if (googleUser == null) {
        print("Người dùng hủy đăng nhập Google");
        return null;
      }
      
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        print("Lỗi: Không lấy được token từ Google");
        return null;
      }
      
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Đăng nhập vào Firebase
      UserCredential result = await _auth.signInWithCredential(credential);
      User? user = result.user;

      // Lưu vào Firestore
      if (user != null) {
        await _saveUserToFirestore(user);
        print("Đăng nhập Google thành công: ${user.email}");
      }
      
      return user;
    } catch (e) {
      print("Lỗi Google Sign-In chi tiết: $e");
      return null;
    }
  }
}