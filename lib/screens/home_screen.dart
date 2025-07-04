import 'package:flutter/material.dart';
import '../features/auth/models/user_model.dart';
import '../services/api_service.dart';
import '../app/theme.dart';
import '../core/config/app_config.dart';
import 'rooms_screen.dart';
import 'sessions_screen.dart';
import 'couple_register_screen.dart';
import 'couple_profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final String token;
  final String userEmail;
  final String userNickname;

  const HomeScreen({
    Key? key,
    required this.token,
    required this.userEmail,
    required this.userNickname,
  }) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isTestingConnection = false;
  String? _connectionStatus;
  User? _currentUser;
  Map<String, dynamic>? _userInfo;
  bool _isLoading = true;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _testServerConnection();
    _loadUserInfo();
  }

  Future<void> _testServerConnection() async {
    setState(() {
      _isTestingConnection = true;
      _connectionStatus = null;
    });

    try {
      final Map<String, dynamic> result = await ApiService.testConnection();
      
      setState(() {
        // 타입 안전하게 처리
        final bool isSuccess = result['success'] == true;
        _connectionStatus = isSuccess
          ? '✅ 서버 연결 성공: ${result['data']?['status'] ?? '정상'}'
          : '❌ 서버 연결 실패: ${result['message'] ?? '알 수 없는 오류'}';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? '연결 테스트 완료'),
          backgroundColor: result['success'] == true ? const Color(0xFF6CB48C) : Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } catch (e) {
      setState(() {
        _connectionStatus = '❌ 테스트 중 오류 발생: $e';
      });
    } finally {
      setState(() {
        _isTestingConnection = false;
      });
    }
  }

  Future<void> _loadUserInfo() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final result = await ApiService.getUserInfo(token: widget.token);
      if (result['success']) {
        setState(() {
          _userInfo = result['data']['memberInfo'];
        });
      }
    } catch (e) {
      print('사용자 정보 로드 오류: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _navigateToCoupleRegister() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CoupleRegisterScreen(token: widget.token),
      ),
    );

    // 커플 등록이 성공하면 사용자 정보 새로고침
    if (result == true) {
      await _loadUserInfo();
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 1: // 채팅
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RoomsScreen(token: widget.token),
          ),
        );
        break;
      case 2: // 세션
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SessionsScreen(token: widget.token),
          ),
        );
        break;
      case 3: // 프로필
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CoupleProfileScreen(token: widget.token),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // 로그인 화면에서 전달받은 사용자 정보 확인
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null) {
      _currentUser = args['user'] as User?;
    }

    return Scaffold(
      backgroundColor: const Color(AppConfig.backgroundColor),
      body: Stack(
        children: [
          // 배경 이미지
          Positioned.fill(
            child: Image.asset(
              'assets/images/32446234562456.png',
              fit: BoxFit.cover,
            ),
          ),
          // 컨텐츠
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 32),
                  _buildUserInfoCard(),
                  const SizedBox(height: 24),
                  _buildCoupleStatusCard(),
                  const SizedBox(height: 32),
                  _buildFeatureCards(),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(AppConfig.cardBackgroundColor),
          boxShadow: [
            BoxShadow(
              color: const Color(AppConfig.shadowColor),
              blurRadius: 15,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: const Color(AppConfig.cardBackgroundColor),
          selectedItemColor: const Color(AppConfig.primaryColor),
          unselectedItemColor: const Color(AppConfig.textSecondaryColor),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: '홈',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              activeIcon: Icon(Icons.chat_bubble),
              label: '채팅',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history),
              label: '세션',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: '프로필',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 48,
              height: 18,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '안녕하세요!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  widget.userNickname.isNotEmpty ? widget.userNickname : '사용자',
                  style: const TextStyle(
                    fontSize: 20,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            switch (value) {
              case 'profile':
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CoupleProfileScreen(token: widget.token),
                  ),
                );
                break;
              case 'logout':
                _logout();
                break;
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'profile',
              child: Row(
                children: [
                  const Icon(Icons.person, color: Color(AppConfig.primaryColor)),
                  const SizedBox(width: 12),
                  const Text('프로필'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout, color: Colors.red),
                  SizedBox(width: 12),
                  Text('로그아웃'),
                ],
              ),
            ),
          ],
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
            ),
            child: const Icon(Icons.more_vert, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(AppConfig.cardBackgroundColor),
        borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
        boxShadow: [
          BoxShadow(
            color: const Color(AppConfig.shadowColor),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(AppConfig.primaryColor), Color(0xFF4CAF50)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: const Color(AppConfig.shadowColor),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                widget.userNickname.isNotEmpty 
                    ? widget.userNickname[0].toUpperCase()
                    : 'U',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.userNickname.isNotEmpty ? widget.userNickname : '사용자',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(AppConfig.textColor),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.userEmail,
                  style: const TextStyle(
                    color: Color(AppConfig.textSecondaryColor),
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

  Widget _buildCoupleStatusCard() {
    final coupleStatus = _userInfo?['coupleStatus'] ?? 'SINGLE';
    final isCoupled = coupleStatus == 'COUPLED';
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isCoupled 
            ? [const Color(AppConfig.primaryColor).withOpacity(0.1), const Color(0xFF4CAF50).withOpacity(0.05)]
            : [Colors.grey.withOpacity(0.1), Colors.grey.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
        border: Border.all(
          color: isCoupled 
            ? const Color(AppConfig.primaryColor).withOpacity(0.3)
            : Colors.grey.withOpacity(0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(AppConfig.shadowColor),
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
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCoupled 
                    ? const Color(AppConfig.primaryColor).withOpacity(0.2)
                    : Colors.grey.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
                ),
                child: Icon(
                  isCoupled ? Icons.favorite : Icons.person,
                  color: isCoupled ? const Color(AppConfig.primaryColor) : Colors.grey,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                isCoupled ? '커플 상태' : '싱글 상태',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isCoupled ? const Color(AppConfig.primaryColor) : Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isCoupled 
                ? '파트너와 연결되어 있습니다 💕'
                : '파트너와 연결되어 있지 않습니다',
            style: TextStyle(
              color: isCoupled 
                ? const Color(AppConfig.primaryColor).withOpacity(0.8)
                : Colors.grey,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _navigateToCoupleRegister,
              style: ElevatedButton.styleFrom(
                backgroundColor: isCoupled ? Colors.red : const Color(AppConfig.secondaryColor),
                foregroundColor: isCoupled ? Colors.white : const Color(AppConfig.textColor),
                elevation: 4,
                shadowColor: const Color(AppConfig.shadowColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
                ),
              ),
              child: Text(
                isCoupled ? '커플 관리' : '커플 등록',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '주요 기능',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(AppConfig.textColor),
          ),
        ),
        const SizedBox(height: 20),
        
        // 채팅방 카드
        _buildFeatureCard(
          title: 'AI 상담방',
          description: 'AI 상담사와 함께하는 커플 상담',
          icon: Icons.chat_bubble_outline,
          color: const Color(AppConfig.primaryColor),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RoomsScreen(token: widget.token),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        
        // 세션 관리 카드
        _buildFeatureCard(
          title: '세션 관리',
          description: '상담 세션 기록 및 통계',
          icon: Icons.history,
          color: const Color(0xFF4CAF50),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SessionsScreen(token: widget.token),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        
        // 감정 분석 카드
        _buildFeatureCard(
          title: '감정 분석',
          description: '대화 중 실시간 감정 상태 분석',
          icon: Icons.psychology,
          color: const Color(0xFF9C27B0),
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('감정 분석 기능은 상담방에서 이용할 수 있습니다.'),
                backgroundColor: const Color(AppConfig.primaryColor),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConfig.defaultRadius)),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(AppConfig.cardBackgroundColor),
        borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
        boxShadow: [
          BoxShadow(
            color: const Color(AppConfig.shadowColor),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppConfig.defaultRadius),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(AppConfig.textColor),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                          color: Color(AppConfig.textSecondaryColor),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: const Color(AppConfig.textSecondaryColor),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    if (widget.token.isNotEmpty) {
      try {
        await ApiService.logout(widget.token);
      } catch (e) {
        // 로그아웃 실패해도 로컬에서 로그아웃 처리
        print('Logout error: $e');
      }
    }
    
    // 로그인 화면으로 이동
    Navigator.pushReplacementNamed(context, '/login');
  }
} 