import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../features/auth/models/user_model.dart';
import '../core/config/app_config.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await ApiService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (result['success'] == true) {
        // 로그인 성공
        final authData = result['data'];
        final accessToken = authData['accessToken'];
        final memberInfo = authData['memberInfo'];
        
        // 사용자 정보를 User 모델로 변환
        final user = User(
          id: memberInfo['memberId'],
          email: memberInfo['memberEmail'],
          nickname: memberInfo['memberNickName'],
          profileImage: null,
          role: memberInfo['memberRole'],
          createdAt: DateTime.now(), // 실제 값으로 교체 필요
          updatedAt: DateTime.now(), // 실제 값으로 교체 필요
        );

        // 로그인 성공 후 홈 화면으로 이동
        Navigator.pushReplacementNamed(context, '/home', arguments: {
          'user': user,
          'token': accessToken,
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('로그인 성공! ${user.nickname}님 환영합니다.'),
            backgroundColor: const Color(AppConfig.primaryColor),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
            ),
          ),
        );
      } else {
        // 로그인 실패
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? '로그인에 실패했습니다.'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('네트워크 오류가 발생했습니다: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
          ),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(AppConfig.backgroundColor),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 로고 섹션
                Container(
                  margin: const EdgeInsets.only(bottom: 48),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/logo.png',
                        width: 180,
                        height: 60,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                
                // 입력 필드들
                Container(
                  margin: const EdgeInsets.only(bottom: 32),
                  child: Column(
                    children: [
                      // 이메일 입력 필드
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(AppConfig.shadowColor),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: '이메일',
                            prefixIcon: Icon(
                              Icons.email_outlined,
                              color: Color(AppConfig.textSecondaryColor),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return '이메일을 입력해주세요';
                            }
                            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                              return '올바른 이메일 형식을 입력해주세요';
                            }
                            return null;
                          },
                        ),
                      ),
                      
                      // 비밀번호 입력 필드
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(AppConfig.shadowColor),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            hintText: '비밀번호',
                            prefixIcon: const Icon(
                              Icons.lock_outlined,
                              color: Color(AppConfig.textSecondaryColor),
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                color: const Color(AppConfig.textSecondaryColor),
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return '비밀번호를 입력해주세요';
                            }
                            if (value.length < 6) {
                              return '비밀번호는 6자 이상이어야 합니다';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                
                // 로그인 버튼
                Container(
                  margin: const EdgeInsets.only(bottom: 24),
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(AppConfig.shadowColor),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(AppConfig.secondaryColor),
                      foregroundColor: const Color(AppConfig.textColor),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Color(AppConfig.textColor)),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.lock_outlined, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                '로그인',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(AppConfig.textColor),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                
                // 링크들
                Container(
                  child: Column(
                    children: [
                      TextButton(
                        onPressed: () {
                          // 비밀번호 찾기 페이지로 이동
                        },
                        child: const Text(
                          '로그인 정보를 잊으셨나요?',
                          style: TextStyle(
                            color: Color(AppConfig.primaryColor),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            '계정이 없으신가요? ',
                            style: TextStyle(
                              color: Color(AppConfig.textSecondaryColor),
                              fontSize: 14,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, '/register'),
                            child: const Text(
                              '회원가입',
                              style: TextStyle(
                                color: Color(AppConfig.primaryColor),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 