import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../viewmodels/auth_viewmodel.dart';
// import 'login_screen.dart';
import 'setup_profile_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authViewModel, child) {
        return Scaffold(
          appBar: AppBar(title: Text("Đăng Ký")),
          body: Padding(
            padding: EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 40),
                  Text(
                    'Tạo Tài Khoản Mới',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 30),
                  TextField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: "Email",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: "Mật khẩu",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                    obscureText: true,
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: _confirmPasswordController,
                    decoration: InputDecoration(
                      labelText: "Xác nhận mật khẩu",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    obscureText: true,
                  ),
                  SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: authViewModel.isLoading ? null : () async {
                        // Validate inputs
                        if (_emailController.text.isEmpty || 
                            _passwordController.text.isEmpty ||
                            _confirmPasswordController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Vui lòng điền đầy đủ thông tin"))
                          );
                          return;
                        }
                        
                        if (_passwordController.text != _confirmPasswordController.text) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Mật khẩu không khớp"))
                          );
                          return;
                        }
                        
                        if (_passwordController.text.length < 6) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Mật khẩu phải có ít nhất 6 ký tự"))
                          );
                          return;
                        }
                        
                        bool success = await authViewModel.signUpWithEmailPassword(
                          _emailController.text.trim(), 
                          _passwordController.text
                        );
                        
                        if (success && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Đăng ký thành công!"),
                              backgroundColor: Colors.green,
                            )
                          );
                          // Chuyển đến màn hình cập nhật thông tin
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SetupProfileScreen(),
                            ),
                          );
                        } else if (!success && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(authViewModel.errorMessage ?? "Đăng ký thất bại"),
                              backgroundColor: Colors.red,
                            )
                          );
                        }
                      },
                      child: authViewModel.isLoading 
                        ? CircularProgressIndicator(color: Colors.white)
                        : Text("Đăng Ký", style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  SizedBox(height: 16),
                  Divider(thickness: 1),
                  SizedBox(height: 10),
                  // Google Sign In
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black87,
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: SvgPicture.asset(
                        'assets/google_logo.svg',
                        height: 24,
                        width: 24,
                      ),
                      label: Text("Đăng ký với Google", style: TextStyle(fontSize: 15)),
                      onPressed: authViewModel.isLoading ? null : () async {
                        bool success = await authViewModel.signInWithGoogle();
                        
                        if (success && mounted) {
                          // Check xem user đã có username chưa
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            final doc = await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .get();
                            
                            final username = doc.data()?['username'] ?? '';
                            
                            if (username.isEmpty) {
                              // Chưa có username → Chuyển đến SetupProfileScreen
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => SetupProfileScreen(),
                                ),
                              );
                            } else {
                              // Đã có username → Đăng nhập thành công
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Đăng nhập Google thành công!"),
                                  backgroundColor: Colors.green,
                                )
                              );
                            }
                          }
                        } else if (!success && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(authViewModel.errorMessage ?? "Đăng nhập Google thất bại"),
                              backgroundColor: Colors.red,
                              duration: Duration(seconds: 4),
                            )
                          );
                        }
                      },
                    ),
                  ),
                  SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context); 
                    },
                    child: Text("Đã có tài khoản? Đăng nhập ngay"),
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}
