import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import '../../../core/config/app_config.dart';

class EmailVerificationScreen extends StatefulWidget {
  final String email;
  final String? verificationToken;

  const EmailVerificationScreen({
    Key? key,
    required this.email,
    this.verificationToken,
  }) : super(key: key);

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  bool _isResending = false;
  EmailVerificationStatusData? _verificationStatus;
  bool isVerifying = false;
  bool isChecking = false;
  String? statusMessage;
  bool? isVerified;

  @override
  void initState() {
    super.initState();
    _checkVerificationStatus();
  }

  Future<void> _checkVerificationStatus() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final status = await _authService.checkEmailVerification(widget.email);
      setState(() {
        _verificationStatus = status.data;
      });

      // 인증이 완료된 경우 로그인 화면으로 이동
      if (status.data.isEmailVerified) {
        _showSuccessDialog();
      }
    } catch (e) {
      _showErrorDialog(e.toString());
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _resendVerificationEmail() async {
    setState(() {
      _isResending = true;
    });

    try {
      final response = await _authService.resendVerificationEmail(widget.email);
      if (response.success) {
        _showSuccessSnackBar('인증 메일이 재발송되었습니다.');
      } else {
        _showErrorSnackBar(response.message);
      }
    } catch (e) {
      _showErrorSnackBar(e.toString());
    } finally {
      setState(() {
        _isResending = false;
      });
    }
  }

  Future<void> _openEmailApp() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: widget.email,
    );

    if (await canLaunchUrl(emailLaunchUri)) {
      await launchUrl(emailLaunchUri);
    } else {
      _showErrorSnackBar('이메일 앱을 열 수 없습니다.');
    }
  }

  Future<void> _verifyEmail() async {
    setState(() { isVerifying = true; statusMessage = null; });
    final result = await AuthService.verifyEmail(widget.verificationToken ?? '');
    setState(() {
      isVerifying = false;
      statusMessage = result['message'];
      isVerified = result['success'];
    });
  }

  Future<void> _resendVerification() async {
    setState(() { isResending = true; statusMessage = null; });
    final result = await AuthService.resendVerification(widget.email);
    setState(() {
      isResending = false;
      statusMessage = result['message'];
    });
  }

  Future<void> _checkVerification() async {
    setState(() { isChecking = true; statusMessage = null; });
    final result = await AuthService.checkVerification(widget.email);
    setState(() {
      isChecking = false;
      statusMessage = result['message'] ?? (result['data']?['isEmailVerified'] == true ? '이메일 인증 완료' : '아직 인증되지 않음');
      isVerified = result['data']?['isEmailVerified'] == true;
    });
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('🎉 인증 완료!'),
          content: const Text('이메일 인증이 완료되었습니다.\n이제 로그인할 수 있습니다.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushReplacementNamed('/login');
              },
              child: const Text('로그인하기'),
            ),
          ],
        );
      },
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('오류'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('확인'),
            ),
          ],
        );
      },
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('이메일 인증'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 이메일 아이콘
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(60),
                    ),
                    child: const Icon(
                      Icons.email_outlined,
                      size: 60,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // 제목
                  const Text(
                    '이메일을 확인해주세요',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // 설명
                  Text(
                    '${widget.email}로 인증 메일을 발송했습니다.\n이메일을 확인하여 인증을 완료해주세요.',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),

                  // 이메일 앱 열기 버튼
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openEmailApp,
                      icon: const Icon(Icons.email),
                      label: const Text('이메일 앱 열기'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 재발송 버튼
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isResending ? null : _resendVerificationEmail,
                      icon: _isResending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                      label: Text(_isResending ? '발송 중...' : '인증 메일 재발송'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 상태 확인 버튼
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: _checkVerification,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('인증 상태 확인'),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // 도움말
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '💡 도움말',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '• 스팸 메일함도 확인해보세요\n'
                          '• 인증 링크는 24시간 후 만료됩니다\n'
                          '• 메일이 오지 않으면 재발송 버튼을 눌러주세요',
                          style: TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
} 