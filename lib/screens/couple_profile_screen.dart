import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../app/theme.dart';
import '../features/auth/models/user_model.dart';

class CoupleProfileScreen extends StatefulWidget {
  final String token;
  final User currentUser;

  const CoupleProfileScreen({
    Key? key,
    required this.token,
    required this.currentUser,
  }) : super(key: key);

  @override
  State<CoupleProfileScreen> createState() => _CoupleProfileScreenState();
}

class _CoupleProfileScreenState extends State<CoupleProfileScreen> {
  final ApiService _apiService = ApiService();
  
  CoupleInfo? _coupleInfo;
  bool _isLoading = true;
  bool _isEditing = false;
  
  final TextEditingController _nicknameController = TextEditingController();
  final TextEditingController _anniversaryController = TextEditingController();
  DateTime? _selectedAnniversary;

  @override
  void initState() {
    super.initState();
    _loadCoupleInfo();
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _anniversaryController.dispose();
    super.dispose();
  }

  Future<void> _loadCoupleInfo() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final coupleInfo = await _apiService.getCoupleInfo(widget.token);
      setState(() {
        _coupleInfo = coupleInfo;
        _nicknameController.text = coupleInfo?.nickname ?? '';
        if (coupleInfo?.anniversary != null) {
          _selectedAnniversary = DateTime.parse(coupleInfo!.anniversary!);
          _anniversaryController.text = _formatDate(_selectedAnniversary!);
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('커플 정보 로드 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateCoupleProfile() async {
    if (_nicknameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('커플 닉네임을 입력해주세요.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      await _apiService.updateCoupleProfile(
        widget.token,
        nickname: _nicknameController.text.trim(),
        anniversary: _selectedAnniversary?.toIso8601String(),
      );

      setState(() {
        _isEditing = false;
      });

      await _loadCoupleInfo();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('프로필이 업데이트되었습니다.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('프로필 업데이트 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _selectAnniversary() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedAnniversary ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _selectedAnniversary = picked;
        _anniversaryController.text = _formatDate(picked);
      });
    }
  }

  Future<void> _breakupCouple() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('커플 관계 해제'),
        content: const Text(
          '정말로 커플 관계를 해제하시겠습니까?\n이 작업은 되돌릴 수 없습니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('해제'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _apiService.breakupCouple(widget.token);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('커플 관계가 해제되었습니다.'),
            backgroundColor: Colors.orange,
          ),
        );
        
        Navigator.of(context).pop();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('커플 관계 해제 실패: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}년 ${date.month}월 ${date.day}일';
  }

  int _calculateDaysSinceAnniversary() {
    if (_selectedAnniversary == null) return 0;
    return DateTime.now().difference(_selectedAnniversary!).inDays;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('커플 프로필'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (_coupleInfo != null)
            IconButton(
              icon: Icon(_isEditing ? Icons.save : Icons.edit),
              onPressed: _isEditing ? _updateCoupleProfile : () {
                setState(() {
                  _isEditing = true;
                });
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 24),
            Image.asset(
              'assets/images/logo.png',
              width: 120,
              height: 40,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 16),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _coupleInfo == null
                    ? const Center(child: Text('커플 정보가 없습니다.'))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 커플 기본 정보
                            _buildCoupleInfoCard(),
                            const SizedBox(height: 16),
                            
                            // 관계 통계
                            _buildRelationshipStatsCard(),
                            const SizedBox(height: 16),
                            
                            // 커플 코드
                            _buildCoupleCodeCard(),
                            const SizedBox(height: 16),
                            
                            // 관계 관리
                            _buildRelationshipManagementCard(),
                          ],
                        ),
                      ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoupleInfoCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.favorite, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Text(
                  '커플 정보',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // 커플 닉네임
            _buildInfoField(
              label: '커플 닉네임',
              value: _coupleInfo?.nickname ?? '설정되지 않음',
              icon: Icons.people,
            ),
            
            const SizedBox(height: 16),
            
            // 기념일
            _buildInfoField(
              label: '기념일',
              value: _coupleInfo?.anniversary != null 
                  ? _formatDate(DateTime.parse(_coupleInfo!.anniversary!))
                  : '설정되지 않음',
              icon: Icons.calendar_today,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelationshipStatsCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Text(
                  '관계 통계',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    '연결일',
                    _coupleInfo?.createdAt != null 
                        ? _formatDate(DateTime.parse(_coupleInfo!.createdAt!))
                        : '알 수 없음',
                    Icons.link,
                    Colors.blue,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    '상담 세션',
                    '${_coupleInfo?.sessionCount ?? 0}',
                    Icons.psychology,
                    Colors.green,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    '총 메시지',
                    '${_coupleInfo?.messageCount ?? 0}',
                    Icons.message,
                    Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoupleCodeCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.qr_code, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Text(
                  '커플 코드',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '커플 코드',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _coupleInfo?.coupleCode ?? '알 수 없음',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('커플 코드가 복사되었습니다.'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy),
                    tooltip: '복사',
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 8),
            Text(
              '이 코드를 상대방에게 공유하여 커플로 연결할 수 있습니다.',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelationshipManagementCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.settings, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Text(
                  '관계 관리',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // 커플 연결 해제
            ListTile(
              leading: const Icon(Icons.link_off, color: Colors.red),
              title: const Text('커플 관계 해제'),
              subtitle: const Text('상대방과의 연결을 해제합니다'),
              onTap: _breakupCouple,
            ),
            
            const Divider(),
            
            // 상담 기록 보기
            ListTile(
              leading: const Icon(Icons.history, color: Colors.blue),
              title: const Text('상담 기록'),
              subtitle: const Text('이전 상담 세션을 확인합니다'),
              onTap: () {
                // 상담 기록 화면으로 이동
                Navigator.pushNamed(context, '/sessions');
              },
            ),
            
            const Divider(),
            
            // 관계 개선 팁
            ListTile(
              leading: const Icon(Icons.lightbulb, color: Colors.orange),
              title: const Text('관계 개선 팁'),
              subtitle: const Text('건강한 관계를 위한 조언을 받습니다'),
              onTap: () {
                _showRelationshipTips();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoField({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(12.0),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(4.0),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.grey.shade400, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          textAlign: TextAlign.center,
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.grey,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  void _showRelationshipTips() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('관계 개선 팁'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '건강한 커플 관계를 위한 조언:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('• 매일 서로의 하루를 공유하세요'),
              Text('• 감사한 마음을 표현하세요'),
              Text('• 함께 새로운 경험을 해보세요'),
              Text('• 갈등이 있을 때는 차분히 대화하세요'),
              Text('• 서로의 개인 시간을 존중하세요'),
              Text('• 정기적으로 데이트를 계획하세요'),
              Text('• 상대방의 관심사를 이해하려 노력하세요'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }
}

class CoupleInfo {
  final int coupleId;
  final String? nickname;
  final String? anniversary;
  final String? createdAt;
  final int? sessionCount;
  final int? messageCount;
  final String? coupleCode;

  CoupleInfo({
    required this.coupleId,
    this.nickname,
    this.anniversary,
    this.createdAt,
    this.sessionCount,
    this.messageCount,
    this.coupleCode,
  });

  factory CoupleInfo.fromJson(Map<String, dynamic> json) {
    return CoupleInfo(
      coupleId: json['couple_id'],
      nickname: json['nickname'],
      anniversary: json['anniversary'],
      createdAt: json['created_at'],
      sessionCount: json['session_count'],
      messageCount: json['message_count'],
      coupleCode: json['couple_code'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'couple_id': coupleId,
      'nickname': nickname,
      'anniversary': anniversary,
      'created_at': createdAt,
      'session_count': sessionCount,
      'message_count': messageCount,
      'couple_code': coupleCode,
    };
  }
} 