import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../app/theme.dart';

class CoupleRegisterScreen extends StatefulWidget {
  final String token;

  const CoupleRegisterScreen({
    Key? key,
    required this.token,
  }) : super(key: key);

  @override
  State<CoupleRegisterScreen> createState() => _CoupleRegisterScreenState();
}

class _CoupleRegisterScreenState extends State<CoupleRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _coupleCodeController = TextEditingController();
  final _myCodeController = TextEditingController();
  
  bool _isLoading = false;
  bool _showMyCode = false;
  String? _myMemberCode;
  String? _coupleStatus;
  int? _myMemberId;

  @override
  void initState() {
    super.initState();
    _loadMyCoupleInfo();
  }

  Future<void> _loadMyCoupleInfo() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final userInfoResult = await ApiService.getUserInfo(widget.token);
      if (userInfoResult['success']) {
        _myMemberId = userInfoResult['data']['memberInfo']['memberId'];
      }
      final result = await ApiService.getMyCoupleCode(token: widget.token);
      if (result['success']) {
        setState(() {
          _myMemberCode = result['data']['memberCode'];
          _coupleStatus = result['data']['coupleStatus'];
          _myCodeController.text = _myMemberCode ?? '';
        });
      } else {
        _showErrorSnackBar(result['message']);
      }
    } catch (e) {
      _showErrorSnackBar('정보 로드 중 오류가 발생했습니다: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _registerCouple() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await ApiService.registerCouple(
        token: widget.token,
        memberId: _myMemberId ?? 0,
        coupleCode: _coupleCodeController.text.trim(),
      );

      if (result['success']) {
        _showSuccessSnackBar('커플 등록이 완료되었습니다!');
        Navigator.pop(context, true); // 성공 시 true 반환
      } else {
        _showErrorSnackBar(result['message']);
      }
    } catch (e) {
      _showErrorSnackBar('커플 등록 중 오류가 발생했습니다: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _breakUpCouple() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('커플 해제', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('정말로 커플을 해제하시겠습니까?\n이 작업은 되돌릴 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('해제'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await ApiService.breakUpCouple(token: widget.token);

      if (result['success']) {
        _showSuccessSnackBar('커플이 해제되었습니다.');
        await _loadMyCoupleInfo(); // 정보 새로고침
      } else {
        _showErrorSnackBar(result['message']);
      }
    } catch (e) {
      _showErrorSnackBar('커플 해제 중 오류가 발생했습니다: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _copyMyCode() {
    if (_myMemberCode != null) {
      Clipboard.setData(ClipboardData(text: _myMemberCode!));
      _showSuccessSnackBar('커플 코드가 클립보드에 복사되었습니다.');
    }
  }

  Future<void> _shareToKakaoTalk() async {
    if (_myMemberCode == null) return;

    final message = 'I-Mean 커플 코드: $_myMemberCode\n\n이 코드로 커플로 연결해주세요! 💕';
    final url = 'https://open.kakao.com/me?text=${Uri.encodeComponent(message)}';
    
    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        _showErrorSnackBar('카카오톡을 열 수 없습니다.');
      }
    } catch (e) {
      _showErrorSnackBar('공유 중 오류가 발생했습니다: $e');
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF6CB48C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  void dispose() {
    _coupleCodeController.dispose();
    _myCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FFF8),
      appBar: AppBar(
        title: const Text('커플 등록', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF6CB48C),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6CB48C)),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 현재 상태 표시
                    _buildStatusCard(),
                    const SizedBox(height: 24),
                    
                    // 내 커플 코드
                    _buildMyCodeCard(),
                    const SizedBox(height: 24),
                    
                    // 커플 등록/해제
                    if (_coupleStatus == 'SINGLE') ...[
                      _buildRegisterCard(),
                    ] else if (_coupleStatus == 'COUPLED') ...[
                      _buildBreakUpCard(),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatusCard() {
    Color statusColor;
    String statusText;
    IconData statusIcon;
    String statusDescription;

    switch (_coupleStatus) {
      case 'COUPLED':
        statusColor = const Color(0xFF6CB48C);
        statusText = '커플 상태';
        statusIcon = Icons.favorite;
        statusDescription = '파트너와 연결되어 있습니다 💕';
        break;
      case 'SINGLE':
        statusColor = Colors.grey;
        statusText = '싱글 상태';
        statusIcon = Icons.person;
        statusDescription = '파트너와 연결되어 있지 않습니다';
        break;
      default:
        statusColor = Colors.orange;
        statusText = '상태 확인 중';
        statusIcon = Icons.help;
        statusDescription = '상태를 확인하고 있습니다...';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [statusColor.withOpacity(0.1), statusColor.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(statusIcon, color: statusColor, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusDescription,
                  style: TextStyle(
                    color: statusColor.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyCodeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.qr_code, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '내 커플 코드',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          if (_myMemberCode != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [const Color(0xFF6CB48C).withOpacity(0.1), Colors.grey.shade50],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF6CB48C).withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _myMemberCode!,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                            color: Color(0xFF2E7D32),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      IconButton(
                        onPressed: _copyMyCode,
                        icon: const Icon(Icons.copy, color: Color(0xFF6CB48C)),
                        tooltip: '복사',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '이 코드를 파트너에게 공유하여 커플로 연결할 수 있습니다.',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // 공유 버튼들
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _shareToKakaoTalk,
                    icon: const Icon(Icons.share),
                    label: const Text('카카오톡 공유'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFEE500),
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copyMyCode,
                    icon: const Icon(Icons.copy),
                    label: const Text('복사'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF6CB48C),
                      side: const BorderSide(color: Color(0xFF6CB48C)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text(
                    '커플 코드를 불러오는 중...',
                    style: TextStyle(
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRegisterCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.person_add, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '커플 등록',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          TextFormField(
            controller: _coupleCodeController,
            decoration: InputDecoration(
              labelText: '파트너의 커플 코드',
              hintText: '12자리 커플 코드를 입력하세요',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.qr_code, color: Color(0xFF6CB48C)),
              filled: true,
              fillColor: Colors.grey.shade50,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return '커플 코드를 입력해주세요';
              }
              if (value.trim().length != 12) {
                return '커플 코드는 12자리여야 합니다';
              }
              return null;
            },
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
              LengthLimitingTextInputFormatter(12),
            ],
          ),
          const SizedBox(height: 20),
          
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _registerCouple,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6CB48C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '커플 등록하기',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakUpCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.person_remove, color: Colors.red),
              ),
              const SizedBox(width: 12),
              const Text(
                '커플 해제',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning, color: Colors.red),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '커플을 해제하면 파트너와의 연결이 끊어집니다.\n이 작업은 되돌릴 수 없습니다.',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _breakUpCouple,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '커플 해제하기',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 