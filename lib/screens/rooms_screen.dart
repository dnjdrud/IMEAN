import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../features/auth/models/user_model.dart';
import 'chat_screen.dart';

class RoomsScreen extends StatefulWidget {
  final String token;
  
  const RoomsScreen({
    Key? key,
    required this.token,
  }) : super(key: key);
  
  @override
  _RoomsScreenState createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  List<dynamic> rooms = [];
  bool isLoading = true;
  String? errorMessage;
  Map<String, dynamic>? userInfo;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _loadRooms();
  }

  Future<void> _loadUserInfo() async {
    try {
      final result = await ApiService.getUserInfo(token: widget.token);
      if (result['success']) {
        setState(() {
          userInfo = result['data']['memberInfo'];
        });
      }
    } catch (e) {
      print('사용자 정보 로드 오류: $e');
    }
  }

  Future<void> _loadRooms() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      // 실제로는 사용자의 커플 ID를 조회하여 해당 커플의 방을 가져와야 함
      final coupleStatus = userInfo?['coupleStatus'] ?? 'SINGLE';
      
      if (coupleStatus == 'SINGLE') {
        setState(() {
          isLoading = false;
          rooms = [];
          errorMessage = '커플 연결이 필요합니다.';
        });
      } else {
        // 커플이 연결된 경우 채팅방 목록 조회
        final result = await ApiService.getRooms(widget.token);
        setState(() {
          isLoading = false;
          if (result['success']) {
            rooms = result['data'] ?? [];
          } else {
            errorMessage = result['message'] ?? '채팅방 목록을 불러올 수 없습니다.';
          }
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = '네트워크 오류가 발생했습니다.';
      });
    }
  }

  Future<void> _createRoom() async {
    final roomNameController = TextEditingController();
    bool isCreating = false;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.add_circle, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '새 채팅방 만들기',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '채팅방 이름을 입력해주세요',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: roomNameController,
                decoration: InputDecoration(
                  labelText: '채팅방 이름',
                  hintText: '예: 우리의 첫 상담',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF6CB48C)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (value) {
                  if (value.isNotEmpty && !isCreating) {
                    _handleCreateRoom(roomNameController.text, setState);
                  }
                },
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF6CB48C).withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFF6CB48C), size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '채팅방 이름은 나중에 변경할 수 있습니다.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6CB48C),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isCreating ? null : () => Navigator.pop(context),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: isCreating || roomNameController.text.isEmpty
                  ? null
                  : () => _handleCreateRoom(roomNameController.text, setState),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6CB48C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: isCreating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text('생성'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      if (result['success'] == true) {
        await _loadRooms();
        _showSuccessSnackBar(result['message'] ?? '채팅방이 생성되었습니다.');
      } else {
        _showErrorSnackBar(result['message'] ?? '채팅방 생성에 실패했습니다.');
      }
    }
  }

  Future<void> _handleCreateRoom(String roomName, StateSetter setState) async {
    setState(() => isCreating = true);

    try {
      final coupleStatus = userInfo?['coupleStatus'] ?? 'SINGLE';
      
      if (coupleStatus == 'SINGLE') {
        Navigator.pop(context, {
          'success': false,
          'message': '커플 연결이 필요합니다.',
        });
        return;
      }

      // 실제 채팅방 생성 API 호출
      final result = await ApiService.createRoom(
        token: widget.token,
        roomName: roomName,
        coupleId: userInfo?['coupleId'] ?? 0,
        userId: userInfo?['memberId'] ?? 0,
      );

      Navigator.pop(context, result);
    } catch (e) {
      Navigator.pop(context, {
        'success': false,
        'message': '채팅방 생성 중 오류가 발생했습니다: $e',
      });
    }
  }

  Future<void> _handleRegisterCouple(String coupleCode, StateSetter setState) async {
    setState(() => isCreating = true);
    try {
      final memberId = userInfo?['memberId'] ?? 0;
      final result = await ApiService.registerCouple(
        token: widget.token,
        memberId: memberId,
        coupleCode: coupleCode,
      );
      Navigator.pop(context, result);
    } catch (e) {
      Navigator.pop(context, {
        'success': false,
        'message': '커플 등록 중 오류가 발생했습니다: $e',
      });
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FFF8),
      appBar: AppBar(
        title: const Text('AI 상담방', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF6CB48C),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (userInfo?['coupleStatus'] == 'COUPLED')
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _createRoom,
              tooltip: '새 채팅방 만들기',
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadRooms,
        color: const Color(0xFF6CB48C),
        child: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6CB48C)),
              ),
            )
          : errorMessage != null
            ? _buildErrorState()
            : rooms.isEmpty
              ? _buildEmptyState()
              : _buildRoomsList(),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.favorite_border,
                size: 64,
                color: Color(0xFF6CB48C),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '커플 연결이 필요합니다',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '커플과 연결한 후 AI 상담방을 이용할 수 있습니다.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.person_add),
              label: const Text('커플 연결하기'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6CB48C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF6CB48C).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.chat_bubble_outline,
                size: 64,
                color: Color(0xFF6CB48C),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '채팅방이 없습니다',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '새로운 AI 상담방을 만들어보세요!',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _createRoom,
              icon: const Icon(Icons.add),
              label: const Text('채팅방 만들기'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6CB48C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: rooms.length,
      itemBuilder: (context, index) {
        final room = rooms[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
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
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _navigateToChat(room),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6CB48C), Color(0xFF4CAF50)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.chat_bubble_outline,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            room['name'] ?? '이름 없음',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            room['description'] ?? 'AI 상담사와 함께하는 커플 상담',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.grey,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _navigateToChat(Map<String, dynamic> room) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          roomId: room['id'] ?? 0,
          roomName: room['name'] ?? '채팅방',
          token: widget.token,
        ),
      ),
    );
  }
} 