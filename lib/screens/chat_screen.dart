import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:async';
import '../services/websocket_service.dart' as ws;
import '../services/session_service.dart';
import '../services/emotion_service.dart';
import '../features/auth/models/user_model.dart';
import '../app/theme.dart';
import '../core/config/app_config.dart';
import 'emotion_report_screen.dart' as er;
import '../services/database_service.dart';
import 'session_analytics_screen.dart';
import '../services/connectivity_service.dart';
import '../services/notification_service.dart';
import '../services/api_service.dart';

// 세션 이벤트 열거형
enum SessionEvent {
  sessionStarted,
  timerExpired,
  extensionRequested,
  extensionAccepted,
  extensionRejected,
  topicChanged,
  sessionEnded,
}

// 세션 상태 열거형
enum SessionState {
  idle,
  situation,
  emotion,
  waitingForResponse,
  ended,
}

class ChatScreen extends StatefulWidget {
  final int roomId;
  final String roomName;
  final String token;
  
  const ChatScreen({
    Key? key,
    required this.roomId,
    required this.roomName,
    required this.token,
  }) : super(key: key);
  
  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<ws.ChatMessage> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  ws.WebSocketService? _webSocketService;
  SessionService? _sessionService;
  SessionStateManager? _sessionStateManager;
  
  bool _isConnected = false;
  bool _isTyping = false;
  String? _errorMessage;
  bool _isLoading = true;
  
  // 타이핑 상태 관리
  Map<String, bool> _typingUsers = {};
  Timer? _typingTimer;
  
  // 세션 상태
  SessionState _sessionState = SessionState.idle;
  String? _currentTopic;
  bool _showExtensionDialog = false;

  String _connectionStatus = 'online';
  String? _currentSessionTopic;
  Map<String, dynamic>? _userInfo;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _initializeServices();
  }

  @override
  void dispose() {
    _webSocketService?.disconnect();
    _sessionService?.cancelTimer();
    _messageController.dispose();
    _scrollController.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserInfo() async {
    try {
      final result = await ApiService.getUserInfo(token: widget.token);
      if (result['success']) {
        setState(() {
          _userInfo = result['data']['memberInfo'];
        });
      }
    } catch (e) {
      print('사용자 정보 로드 오류: $e');
    }
  }

  void _initializeServices() {
    _webSocketService = ws.WebSocketService(
      baseUrl: 'ws://127.0.0.1:8000',
      token: widget.token,
      roomId: widget.roomId,
    );

    _sessionService = SessionService(
      baseUrl: 'http://127.0.0.1:8000',
      token: widget.token,
    );

    _setupWebSocketListeners();
    _initializeWebSocket();
    _loadLocalMessages();
  }

  void _initializeWebSocket() async {
    await _webSocketService?.initialize();
    await _connectWebSocket();
  }

  Future<void> _loadLocalMessages() async {
    try {
      final databaseService = DatabaseService();
      final localMessages = await databaseService.getMessagesForRoom(widget.roomId);
      
      setState(() {
        _messages = localMessages.map((msg) => ws.ChatMessage(
          userId: msg.userId,
          content: msg.content,
          timestamp: msg.timestamp,
          role: msg.role,
          emotionAnalysis: msg.emotionAnalysis,
          isAI: msg.isAI,
          isMediation: msg.isMediation,
        )).toList();
      });
      
      _scrollToBottom();
    } catch (e) {
      print('로컬 메시지 로드 실패: $e');
    }
  }

  Future<void> _connectWebSocket() async {
    try {
      final success = await _webSocketService!.connect(
        token: widget.token,
        roomId: widget.roomId,
        userId: _userInfo?['memberId']?.toString() ?? '0',
        onMessage: _handleMessage,
        onConnected: _handleConnected,
        onDisconnected: _handleDisconnected,
        onError: _handleError,
      );
      
      if (!success) {
        setState(() {
          _errorMessage = 'WebSocket 연결에 실패했습니다.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = '연결 오류: $e';
        _isLoading = false;
      });
    }
  }

  void _handleConnected() {
    setState(() {
      _isConnected = true;
      _isLoading = false;
      _errorMessage = null;
    });
    
    // 연결 성공 시 세션 시작
    _startSession();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('채팅방에 연결되었습니다.'),
        backgroundColor: const Color(0xFF6CB48C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _handleDisconnected() {
    setState(() {
      _isConnected = false;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('채팅방 연결이 끊어졌습니다.'),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _handleError(String error) {
    setState(() {
      _errorMessage = error;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('오류: $error'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _handleMessage(dynamic data) {
    final message = ws.ChatMessage.fromJson(data);
    
    setState(() {
      switch (message.type) {
        case MessageType.message:
          _messages.add(message);
          break;
        case MessageType.chatHistory:
          if (message.content != null) {
            final history = jsonDecode(message.content!);
            if (history is List) {
              for (final msg in history) {
                _messages.add(ws.ChatMessage.fromJson(msg));
              }
            }
          }
          break;
        case MessageType.typing:
          if (message.userId != null) {
            _typingUsers[message.userId!] = message.isTyping ?? false;
          }
          break;
        case MessageType.systemMessage:
          _messages.add(message);
          break;
        case MessageType.question:
          _messages.add(message);
          _showExtensionDialog = true;
          break;
        case MessageType.pong:
          // Ping-Pong 응답 처리
          break;
      }
    });
    
    // 스크롤을 맨 아래로
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSessionEvent(SessionEvent event, Map<String, dynamic>? data) {
    setState(() {
      switch (event) {
        case SessionEvent.sessionStarted:
          _sessionState = data?['topic'] == 'topic_1_situation' 
            ? SessionState.situation 
            : SessionState.emotion;
          _currentTopic = data?['topic'];
          break;
        case SessionEvent.timerExpired:
          _sessionState = SessionState.waitingForResponse;
          _showExtensionDialog = true;
          break;
        case SessionEvent.extensionRequested:
          _showExtensionDialog = true;
          break;
        case SessionEvent.extensionAccepted:
          _showExtensionDialog = false;
          break;
        case SessionEvent.extensionRejected:
          _showExtensionDialog = false;
          break;
        case SessionEvent.topicChanged:
          _currentTopic = data?['topic'];
          _sessionState = data?['topic'] == 'topic_1_situation' 
            ? SessionState.situation 
            : SessionState.emotion;
          break;
        case SessionEvent.sessionEnded:
          _sessionState = SessionState.ended;
          _showExtensionDialog = false;
          break;
      }
    });
  }

  Future<void> _startSession() async {
    if (_sessionService != null) {
      final success = await _sessionService!.startSession(
        token: widget.token,
        roomId: widget.roomId,
        topic: 'topic_1_situation', // 상황 채팅부터 시작
        onTimerExpired: () {
          setState(() {
            _showExtensionDialog = true;
          });
        },
        onSessionEnded: (message) {
          // 세션 종료 메시지 추가
          _messages.add(ws.ChatMessage(
            type: MessageType.systemMessage,
            content: message,
          ));
          
          // 3초 후 채팅방 나가기
          Timer(const Duration(seconds: 3), () {
            Navigator.pop(context);
          });
        },
        onError: (error) {
          _handleError(error);
        },
      );
      
      if (success) {
        _sessionStateManager?.startSession('topic_1_situation');
      }
    }
  }

  void _sendMessage() {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    _messageController.clear();
    _webSocketService?.sendMessage(message);
    
    // 타이핑 상태 해제
    _webSocketService?.sendTypingStatus(false);
    _isTyping = false;
  }

  void _onTypingChanged(String text) {
    if (!_isTyping && text.isNotEmpty) {
      _isTyping = true;
      _webSocketService?.sendTypingStatus(true);
    } else if (_isTyping && text.isEmpty) {
      _isTyping = false;
      _webSocketService?.sendTypingStatus(false);
    }
    
    // 타이핑 타이머 재설정
    _typingTimer?.cancel();
    if (text.isNotEmpty) {
      _typingTimer = Timer(const Duration(seconds: 2), () {
        if (_isTyping) {
          _isTyping = false;
          _webSocketService?.sendTypingStatus(false);
        }
      });
    }
  }

  void _sendResponse(bool isYes) {
    _webSocketService?.sendResponse(isYes);
    _sessionService?.handleExtensionResponse(isYes);
    
    if (isYes) {
      _sessionStateManager?.acceptExtension();
    } else {
      _sessionStateManager?.rejectExtension();
    }
    
    setState(() {
      _showExtensionDialog = false;
    });
  }

  void _showEmotionReport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => er.EmotionReportScreen(
          roomId: widget.roomId,
          token: widget.token,
        ),
      ),
    );
  }

  void _showSessionAnalytics() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SessionAnalyticsScreen(
          roomId: widget.roomId,
          token: widget.token,
        ),
      ),
    );
  }

  void _setupWebSocketListeners() {
    _webSocketService?.onConnectionStatusChanged.listen((status) {
      setState(() {
        _connectionStatus = status;
      });
    });

    _webSocketService?.onSessionTopicChanged.listen((topic) {
      setState(() {
        _currentSessionTopic = topic;
      });
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final myInitial = (_userInfo?['memberNickName'] as String?)?.substring(0, 1) ?? 'N';
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: SafeArea(
        child: Column(
          children: [
            // 상단 AppBar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFFDBF5D6), // 연녹색
                border: Border(
                  bottom: BorderSide(color: Color(0xFFEDEDED), width: 1),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios, color: Color(0xFF5A5A5A)),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Center(
                      child: Text(
                        widget.roomName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF5A5A5A),
                        ),
                      ),
                    ),
                  ),
                  // 연결상태(초록점)
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: _isConnected ? const Color(0xFF5A9B5A) : Colors.grey,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                  // AI 이모지
                  const CircleAvatar(
                    backgroundColor: Color(0xFFF4E6A1),
                    radius: 18,
                    child: Text('😊', style: TextStyle(fontSize: 20)),
                  ),
                ],
              ),
            ),
            // 채팅 메시지 리스트
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  return _buildMessageWidget(_messages[index]);
                },
              ),
            ),
            // 하단 입력창
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
              color: Colors.transparent,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // 내 이니셜 원
                  Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEDEDED),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        myInitial,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF5A5A5A),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  // 입력창
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _messageController,
                        onChanged: _onTypingChanged,
                        decoration: const InputDecoration(
                          hintText: '메시지 입력',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          hintStyle: TextStyle(
                            color: Color(0xFF999999),
                            fontSize: 15,
                          ),
                        ),
                        maxLines: null,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        style: const TextStyle(fontSize: 15, color: Color(0xFF5A5A5A)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // 전송 버튼
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _messageController.text.trim().isNotEmpty
                            ? const Color(0xFF5A9B5A)
                            : const Color(0xFFEDEDED),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.send,
                        color: _messageController.text.trim().isNotEmpty
                            ? Colors.white
                            : const Color(0xFF999999),
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageWidget(ws.ChatMessage message) {
    final isMyMessage = message.userId == _userInfo?['memberId']?.toString();
    final isAIMessage = message.isAI == true;
    
    switch (message.type) {
      case MessageType.message:
        return _buildChatMessage(message, isMyMessage, isAIMessage);
      case MessageType.systemMessage:
        return _buildSystemMessage(message);
      case MessageType.question:
        return _buildQuestionMessage(message);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildChatMessage(ws.ChatMessage message, bool isMyMessage, bool isAIMessage) {
    final isPartner = !isMyMessage && !isAIMessage;
    final messageColor = isAIMessage
        ? const Color(0xFFF4E6A1) // AI: 노란색 말풍선
        : isMyMessage
            ? const Color(0xFF5A9B5A) // 내 메시지: 연녹색
            : const Color(0xFFEDEDED); // 파트너: 연회색
    final textColor = isMyMessage ? Colors.white : const Color(0xFF5A5A5A);
    final timeColor = Colors.grey.shade500;
    final senderName = isAIMessage
        ? 'AI 상담사'
        : isMyMessage
            ? (_userInfo?['memberNickName'] as String?) ?? '나'
            : '파트너';
    final senderInitial = isAIMessage
        ? '😊'
        : isMyMessage
            ? ((_userInfo?['memberNickName'] as String?) ?? 'N').substring(0, 1)
            : '상';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            isMyMessage ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          // AI/파트너 아바타
          if (!isMyMessage)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: isAIMessage
                  ? Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF4E6A1),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text('😊', style: TextStyle(fontSize: 24)),
                      ),
                    )
                  : Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEDEDED),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          senderInitial,
                          style: const TextStyle(
                            fontSize: 18,
                            color: Color(0xFF5A5A5A),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
            ),
          // 말풍선 + 이름/시간
          Flexible(
            child: Column(
              crossAxisAlignment: isMyMessage
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                // 이름
                if (isAIMessage || isPartner)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child: Text(
                      senderName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF999999),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                // 말풍선
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: messageColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(isMyMessage ? 20 : 4),
                      bottomRight: Radius.circular(isMyMessage ? 4 : 20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.content ?? '',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ),
                // 시간
                if (message.timestamp != null)
                  Padding(
                    padding: EdgeInsets.only(
                      left: isMyMessage ? 0 : 4,
                      right: isMyMessage ? 4 : 0,
                      top: 4,
                    ),
                    child: Text(
                      _formatTimestamp(message.timestamp!),
                      style: TextStyle(
                        fontSize: 11,
                        color: timeColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // 내 메시지 아바타(이니셜)
          if (isMyMessage)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFF5A9B5A),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    senderInitial,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSystemMessage(ws.ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF6CB48C).withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF6CB48C).withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: const Color(0xFF6CB48C),
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message.content ?? '',
                style: const TextStyle(
                  color: Color(0xFF6CB48C),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionMessage(ws.ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.orange.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.help_outline,
                  color: Colors.orange.shade700,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  '세션 연장',
                  style: TextStyle(
                    color: Colors.orange.shade700,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message.content ?? '',
              style: TextStyle(
                color: Colors.orange.shade700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            if (message.options != null)
              Row(
                children: message.options!.map((option) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () => _sendResponse(option['value'] == 'extend_yes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: Text(
                          option['text'] ?? '',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(String timestamp) {
    try {
      final dateTime = DateTime.parse(timestamp);
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }

  String _getSessionTopicDisplayName(String topic) {
    switch (topic) {
      case 'topic_1_situation':
        return '상황 대화';
      case 'topic_2_emotion':
        return '감정 대화';
      default:
        return topic;
    }
  }

  // 세션 연장/종료/응답 다이얼로그
  Future<void> _showSessionTimeoutDialog(int sessionId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('세션 종료 안내'),
          content: const Text('세션 시간이 만료되었습니다. 연장하시겠습니까?'),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _respondToSession(sessionId, '아니오');
                await _endSession(sessionId);
              },
              child: const Text('종료'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _respondToSession(sessionId, '네');
                await _extendSession(sessionId);
              },
              child: const Text('연장'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _respondToSession(int sessionId, String response) async {
    // 실제 API 연동
    await ApiService.respondToSessionQuestion(
      token: widget.token,
      sessionId: sessionId,
      response: response,
    );
  }

  Future<void> _endSession(int sessionId) async {
    await ApiService.endSession(
      token: widget.token,
      sessionId: sessionId,
    );
  }

  Future<void> _extendSession(int sessionId) async {
    await ApiService.extendSession(
      token: widget.token,
      sessionId: sessionId,
    );
  }
} 