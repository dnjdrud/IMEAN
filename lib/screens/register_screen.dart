import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'couple_register_screen.dart';

class RegisterScreen extends StatefulWidget {
  final String? token;
  
  const RegisterScreen({Key? key, this.token}) : super(key: key);

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _usernameController = TextEditingController();
  final _coupleCodeController = TextEditingController();
  final _emailCodeController = TextEditingController();
  
  bool _isLoading = false;
  String? _errorMessage;
  bool _isEmailVerified = false;
  bool _isCodeSent = false;
  bool _isVerifying = false;
  String? _emailVerifyMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _emailCodeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _usernameController.dispose();
    _coupleCodeController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final Map<String, dynamic> result = await ApiService.register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        username: _usernameController.text.trim(),
        phone: null, // 전화번호 필드는 현재 사용하지 않음
      );

      setState(() {
        _isLoading = false;
      });

      final bool isSuccess = result['success'] == true;
      if (isSuccess) {
        final String message = result['message'] ?? '회원가입이 완료되었습니다.';
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('커플 등록 안내', style: TextStyle(fontWeight: FontWeight.bold)),
            content: Text('아직 커플 등록을 하지 않으셨다면, 채팅을 위해 커플 등록을 진행해주세요!'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // 모달 닫기
                  Navigator.pop(context); // 회원가입 화면 닫기
                },
                child: Text('나중에'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // 모달 닫기
                  Navigator.pop(context); // 회원가입 화면 닫기
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CoupleRegisterScreen(token: widget.token ?? ''),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF6CB48C),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('커플 등록하러 가기', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      } else {
        final String errorMessage = result['message'] ?? '회원가입에 실패했습니다.';
        setState(() {
          _errorMessage = errorMessage;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = '오류가 발생했습니다: $e';
      });
    }
  }

  Future<void> _sendEmailCode() async {
    setState(() {
      _isCodeSent = false;
      _isEmailVerified = false;
      _emailVerifyMessage = null;
      _isVerifying = true;
    });
    final result = await ApiService.sendEmailVerification(_emailController.text.trim());
    setState(() {
      _isVerifying = false;
      _isCodeSent = result['success'] == true;
      _emailVerifyMessage = result['message'];
    });
  }

  Future<void> _verifyEmailCode() async {
    setState(() { _isVerifying = true; });
    final result = await ApiService.verifyEmailCode(_emailController.text.trim(), _emailCodeController.text.trim());
    setState(() {
      _isVerifying = false;
      _isEmailVerified = result['success'] == true;
      _emailVerifyMessage = result['message'];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('회원가입'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 20),
                
                // 이메일 입력 + 인증코드 발송 버튼
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        enabled: !_isEmailVerified,
                        decoration: InputDecoration(
                          labelText: '이메일',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return '이메일을 입력해주세요';
                          }
                          if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}\$').hasMatch(value)) {
                            return '올바른 이메일 형식을 입력해주세요';
                          }
                          return null;
                        },
                      ),
                    ),
                    SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isVerifying || _isEmailVerified ? null : _sendEmailCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFFFE07A),
                        foregroundColor: Colors.black87,
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: _isVerifying ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Text('인증코드 발송'),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                // 인증코드 입력 + 확인 버튼
                if (_isCodeSent && !_isEmailVerified)
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _emailCodeController,
                          enabled: !_isEmailVerified,
                          decoration: InputDecoration(
                            labelText: '인증코드 입력',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.verified),
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _isVerifying || _isEmailVerified ? null : _verifyEmailCode,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF6CB48C),
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isVerifying ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Text('확인'),
                      ),
                    ],
                  ),
                if (_emailVerifyMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _isEmailVerified ? Color(0xFFD6F5D6) : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _isEmailVerified ? Color(0xFF6CB48C) : Colors.blue.shade200),
                      ),
                      child: Text(
                        _emailVerifyMessage!,
                        style: TextStyle(
                          color: _isEmailVerified ? Color(0xFF2E7D32) : Colors.blue.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                
                SizedBox(height: 16),
                
                // 사용자명 입력
                TextFormField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: '사용자명',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '사용자명을 입력해주세요';
                    }
                    return null;
                  },
                ),
                
                SizedBox(height: 16),
                
                // 비밀번호 입력
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: '비밀번호',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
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
                
                SizedBox(height: 16),
                
                // 비밀번호 확인
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: '비밀번호 확인',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '비밀번호를 다시 입력해주세요';
                    }
                    if (value != _passwordController.text) {
                      return '비밀번호가 일치하지 않습니다';
                    }
                    return null;
                  },
                ),
                
                SizedBox(height: 16),
                
                // 커플 코드 입력 (선택사항)
                TextFormField(
                  controller: _coupleCodeController,
                  decoration: InputDecoration(
                    labelText: '커플 코드 (선택사항)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.favorite),
                    helperText: '커플 코드가 있다면 입력해주세요',
                  ),
                ),
                
                SizedBox(height: 20),
                
                // 에러 메시지 표시
                if (_errorMessage != null)
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      border: Border.all(color: Colors.red.shade200),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                  ),
                
                SizedBox(height: 20),
                
                // 회원가입 버튼
                ElevatedButton(
                  onPressed: _isLoading || !_isEmailVerified ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? CircularProgressIndicator(color: Colors.white)
                      : Text(
                          '회원가입',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
                
                SizedBox(height: 16),
                
                // 로그인 화면으로 이동
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    '이미 계정이 있으신가요? 로그인하기',
                    style: TextStyle(color: Colors.green),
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