import 'package:flutter/material.dart';
import '../services/session_service.dart';
import '../app/theme.dart';
import '../features/auth/models/user_model.dart';

class SessionsScreen extends StatefulWidget {
  final String token;
  final User currentUser;
  
  const SessionsScreen({
    Key? key,
    required this.token,
    required this.currentUser,
  }) : super(key: key);
  
  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  final SessionService _sessionService = SessionService(
    baseUrl: 'http://127.0.0.1:8000',
    token: '',
  );
  
  List<Map<String, dynamic>> _sessions = [];
  bool _isLoading = true;
  String? _errorMessage;
  int? _selectedSessionId;

  @override
  void initState() {
    super.initState();
    _sessionService = SessionService(
      baseUrl: 'http://127.0.0.1:8000',
      token: widget.token,
    );
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 실제로는 백엔드에서 세션 목록을 가져와야 하지만
      // 현재 백엔드에 세션 목록 API가 없으므로 임시 데이터 사용
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _sessions = [
          {
            'session_id': 1,
            'room_id': 1,
            'topic': 'topic_1_situation',
            'start_time': DateTime.now().subtract(const Duration(hours: 2)),
            'end_time': DateTime.now().subtract(const Duration(hours: 1)),
            'is_active': false,
            'extension_used': false,
          },
          {
            'session_id': 2,
            'room_id': 1,
            'topic': 'topic_2_emotion',
            'start_time': DateTime.now().subtract(const Duration(minutes: 30)),
            'end_time': null,
            'is_active': true,
            'extension_used': true,
          },
        ];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = '세션 목록을 불러오는데 실패했습니다: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadSessionMessages(int sessionId) async {
    try {
      final result = await _sessionService.getSessionMessages(sessionId);
      
      if (result['success'] == true) {
        _showSessionDetails(sessionId, result['data']);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('메시지 로드 실패: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showSessionDetails(int sessionId, List<dynamic> messages) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('세션 $sessionId 상세'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(message['sender_id']?.toString() ?? 'AI'),
                        backgroundColor: message['is_ai_message'] == true 
                            ? Colors.blue 
                            : Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      title: Text(message['content']),
                      subtitle: Text(
                        DateTime.parse(message['timestamp']).toString(),
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }

  Future<void> _endSession(int sessionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('세션 종료'),
        content: const Text('정말로 이 세션을 종료하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('종료'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final result = await _sessionService.endSession(sessionId);
        
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.green,
            ),
          );
          _loadSessions();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('세션 종료 실패: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _getTopicDisplayName(String topic) {
    switch (topic) {
      case 'topic_1_situation':
        return '상황 대화';
      case 'topic_2_emotion':
        return '감정 대화';
      default:
        return topic;
    }
  }

  String _formatDuration(DateTime? startTime, DateTime? endTime) {
    if (startTime == null) return '알 수 없음';
    
    final end = endTime ?? DateTime.now();
    final duration = end.difference(startTime);
    
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    if (hours > 0) {
      return '${hours}시간 ${minutes}분';
    } else {
      return '${minutes}분';
    }
  }

  Color _getSessionStatusColor(bool isActive) {
    return isActive ? Colors.green : Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('상담 세션'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSessions,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSessions,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadSessions,
                          child: const Text('다시 시도'),
                        ),
                      ],
                    ),
                  )
                : _sessions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history, size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text(
                              '상담 세션이 없습니다',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '채팅방에서 대화를 시작해보세요!',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _sessions.length,
                        itemBuilder: (context, index) {
                          final session = _sessions[index];
                          final isActive = session['is_active'] == true;
                          
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _getSessionStatusColor(isActive),
                                child: Icon(
                                  isActive ? Icons.play_arrow : Icons.stop,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                '세션 ${session['session_id']}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_getTopicDisplayName(session['topic'])),
                                  Text(
                                    '시간: ${_formatDuration(session['start_time'], session['end_time'])}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  if (session['extension_used'] == true)
                                    const Text(
                                      '연장됨',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.orange,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.info),
                                    onPressed: () => _loadSessionMessages(session['session_id']),
                                    tooltip: '세션 상세',
                                  ),
                                  if (isActive)
                                    IconButton(
                                      icon: const Icon(Icons.stop, color: Colors.red),
                                      onPressed: () => _endSession(session['session_id']),
                                      tooltip: '세션 종료',
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
} 