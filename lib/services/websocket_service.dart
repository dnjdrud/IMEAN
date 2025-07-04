import 'dart:convert';
import 'dart:async';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'emotion_service.dart';
import 'database_service.dart';
import 'connectivity_service.dart';
import 'notification_service.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  StreamController<Map<String, dynamic>>? _messageController;
  StreamController<String>? _connectionStatusController;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  Timer? _syncTimer;
  Timer? _heartbeatTimer;
  
  final String baseUrl;
  final String token;
  final int roomId;
  
  bool _isConnected = false;
  bool _isReconnecting = false;
  int _reconnectAttempts = 0;
  static const int maxReconnectAttempts = 5;
  static const Duration reconnectDelay = Duration(seconds: 3);
  static const Duration heartbeatInterval = Duration(seconds: 30);
  static const Duration syncInterval = Duration(minutes: 5);

  // 서비스 인스턴스들
  final DatabaseService _databaseService = DatabaseService();
  final ConnectivityService _connectivityService = ConnectivityService();
  final NotificationService _notificationService = NotificationService();
  final OfflineMessageManager _offlineManager = OfflineMessageManager();

  // 성능 최적화를 위한 변수들
  final List<Map<String, dynamic>> _messageBuffer = [];
  static const int maxBufferSize = 100;
  bool _isProcessingMessages = false;

  WebSocketService({
    required this.baseUrl,
    required this.token,
    required this.roomId,
  });

  Stream<Map<String, dynamic>> get messageStream => 
      _messageController?.stream ?? Stream.empty();
  
  Stream<String> get connectionStatusStream => 
      _connectionStatusController?.stream ?? Stream.empty();
  
  bool get isConnected => _isConnected;

  Future<void> initialize() async {
    // 서비스 초기화
    await _notificationService.initialize();
    await _connectivityService.initialize();
    
    // 연결 상태 모니터링
    _connectivityService.connectionStatusStream.listen((isConnected) {
      if (isConnected && !_isConnected) {
        _connectWebSocket();
      } else if (!isConnected && _isConnected) {
        _handleOfflineMode();
      }
    });

    // 오프라인 메시지 모니터링
    _offlineManager.pendingMessagesStream.listen((messages) {
      if (messages.isNotEmpty && _isConnected) {
        _syncOfflineMessages();
      }
    });

    // 주기적 동기화
    _syncTimer = Timer.periodic(syncInterval, (timer) {
      if (_isConnected) {
        _syncWithServer();
      }
    });
  }

  Future<void> connect() async {
    if (_isConnected || _isReconnecting) return;

    // 네트워크 연결 확인
    final isNetworkConnected = await _connectivityService.checkConnection();
    if (!isNetworkConnected) {
      _handleOfflineMode();
      return;
    }

    try {
      // WebSocket URL을 백엔드 명세에 맞게 수정
      final wsUrl = '$baseUrl/sessions/ws/$roomId?token=$token';
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      
      _messageController = StreamController<Map<String, dynamic>>.broadcast();
      _connectionStatusController = StreamController<String>.broadcast();
      
      _channel!.stream.listen(
        (data) => _handleMessage(data),
        onError: (error) => _handleError(error),
        onDone: () => _handleDisconnect(),
      );

      _isConnected = true;
      _reconnectAttempts = 0;
      _isReconnecting = false;
      
      _connectionStatusController?.add('connected');
      _startPingTimer();
      _startHeartbeatTimer();
      
      // 오프라인 메시지 동기화
      await _syncOfflineMessages();
      
      print('✅ WebSocket connected to room $roomId');
    } catch (e) {
      print('❌ WebSocket connection failed: $e');
      _connectionStatusController?.add('error');
      _scheduleReconnect();
    }
  }

  void _handleMessage(dynamic data) {
    try {
      Map<String, dynamic> message;
      
      if (data is String) {
        message = jsonDecode(data);
      } else if (data is Map<String, dynamic>) {
        message = data;
      } else {
        print('❌ Unknown message format: $data');
        return;
      }

      // 메시지 버퍼링으로 성능 최적화
      _messageBuffer.add(message);
      
      if (_messageBuffer.length >= maxBufferSize && !_isProcessingMessages) {
        _processMessageBuffer();
      }

      final messageType = message['type'];
      
      switch (messageType) {
        case 'pong':
          // Ping-pong 응답 처리
          break;
          
        case 'chat_history':
          // 채팅 히스토리 처리
          _messageController?.add(message);
          _saveMessagesToLocal(message['messages']);
          break;
          
        case 'message':
          // 일반 메시지 처리
          _processMessage(message);
          break;
          
        case 'typing':
          // 타이핑 상태 처리
          _messageController?.add(message);
          break;
          
        case 'session_started':
          // 세션 시작 처리
          _handleSessionStarted(message);
          break;
          
        case 'session_ended':
          // 세션 종료 처리
          _messageController?.add(message);
          break;
          
        case 'error':
          // 에러 메시지 처리
          print('❌ WebSocket error: ${message['content']}');
          _messageController?.add(message);
          break;
          
        default:
          // 기타 메시지 처리
          _messageController?.add(message);
          break;
      }
    } catch (e) {
      print('❌ Error handling WebSocket message: $e');
    }
  }

  void _processMessageBuffer() async {
    if (_isProcessingMessages) return;
    
    _isProcessingMessages = true;
    
    try {
      final messages = List<Map<String, dynamic>>.from(_messageBuffer);
      _messageBuffer.clear();
      
      for (final message in messages) {
        _processMessage(message);
      }
    } catch (e) {
      print('❌ Error processing message buffer: $e');
    } finally {
      _isProcessingMessages = false;
    }
  }

  void _processMessage(Map<String, dynamic> message) {
    final content = message['content'] as String?;
    final userId = message['user_id'] as String?;
    final role = message['role'] as String?;
    
    if (content != null && userId != null) {
      // AI 메시지인 경우 감정 분석 결과 추가
      if (userId == 'AI' || userId == 'AI_Mediation') {
        message['isAI'] = true;
        message['isMediation'] = userId == 'AI_Mediation';
        
        // 감정 분석 결과 추가 (AI 응답의 경우)
        if (userId == 'AI') {
          message['emotionAnalysis'] = {
            'isGptResponse': true,
            'triggeredByEmotion': true,
          };
          
          // AI 응답 알림
          _notificationService.showAIResponseNotification(
            body: content,
            roomId: roomId,
          );
        } else if (userId == 'AI_Mediation') {
          message['emotionAnalysis'] = {
            'isMediationResponse': true,
            'triggeredByBadWord': true,
          };
          
          // 중재 메시지 알림
          _notificationService.showMediationNotification(
            body: content,
            roomId: roomId,
          );
        }
      } else {
        // 사용자 메시지 알림 (다른 사용자의 메시지인 경우)
        _notificationService.showNewMessageNotification(
          title: '새 메시지',
          body: content,
          roomId: roomId,
          payload: jsonEncode({'roomId': roomId, 'userId': userId}),
        );
      }
    }
    
    // 로컬 DB에 저장
    _saveMessageToLocal(message);
    
    // 메시지 스트림으로 전송
    _messageController?.add(message);
  }

  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_isConnected && _channel != null) {
        _channel!.sink.add(jsonEncode({'type': 'ping'}));
      }
    });
  }

  void _startHeartbeatTimer() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(heartbeatInterval, (timer) {
      if (_isConnected) {
        _sendHeartbeat();
      }
    });
  }

  void _sendHeartbeat() {
    if (_channel != null && _isConnected) {
      try {
        _channel!.sink.add(jsonEncode({
          'type': 'heartbeat',
          'room_id': roomId,
          'timestamp': DateTime.now().toIso8601String(),
        }));
      } catch (e) {
        print('❌ Failed to send heartbeat: $e');
        _handleDisconnect();
      }
    }
  }

  void _handleError(dynamic error) {
    print('❌ WebSocket error: $error');
    _connectionStatusController?.add('error');
    
    if (_isConnected) {
      _handleDisconnect();
    }
  }

  void _handleDisconnect() {
    print('🔌 WebSocket disconnected from room $roomId');
    _isConnected = false;
    _connectionStatusController?.add('disconnected');
    
    _pingTimer?.cancel();
    _heartbeatTimer?.cancel();
    
    if (!_isReconnecting) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_isReconnecting || _reconnectAttempts >= maxReconnectAttempts) {
      print('❌ Max reconnection attempts reached');
      _connectionStatusController?.add('failed');
      return;
    }

    _isReconnecting = true;
    _reconnectAttempts++;
    
    final delay = Duration(seconds: reconnectDelay.inSeconds * _reconnectAttempts);
    print('🔄 Scheduling reconnection attempt $_reconnectAttempts in ${delay.inSeconds}s');
    
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      _isReconnecting = false;
      connect();
    });
  }

  void _handleOfflineMode() {
    print('📱 Entering offline mode');
    _connectionStatusController?.add('offline');
    
    // 오프라인 메시지 저장
    if (_messageBuffer.isNotEmpty) {
      _saveMessagesToLocal(_messageBuffer);
      _messageBuffer.clear();
    }
  }

  Future<void> _syncOfflineMessages() async {
    try {
      final pendingMessages = await _offlineManager.getPendingMessages();
      if (pendingMessages.isNotEmpty) {
        print('📤 Syncing ${pendingMessages.length} offline messages');
        
        for (final message in pendingMessages) {
          await sendMessage(message['content']);
          await _offlineManager.markMessageAsSynced(message['id']);
        }
      }
    } catch (e) {
      print('❌ Failed to sync offline messages: $e');
    }
  }

  Future<void> _syncWithServer() async {
    try {
      // 서버와 동기화 로직
      await _databaseService.syncWithServer();
    } catch (e) {
      print('❌ Failed to sync with server: $e');
    }
  }

  Future<void> sendMessage(String content) async {
    if (!_isConnected) {
      // 오프라인 모드에서 메시지 저장
      await _offlineManager.addPendingMessage(content, roomId);
      return;
    }

    try {
      final message = {
        'type': 'message',
        'content': content,
        'room_id': roomId,
        'timestamp': DateTime.now().toIso8601String(),
      };

      _channel?.sink.add(jsonEncode(message));
      print('📤 Message sent: ${content.substring(0, content.length > 50 ? 50 : content.length)}...');
    } catch (e) {
      print('❌ Failed to send message: $e');
      // 오프라인 저장
      await _offlineManager.addPendingMessage(content, roomId);
    }
  }

  Future<void> _saveMessageToLocal(Map<String, dynamic> message) async {
    try {
      await _databaseService.insertMessage(ChatMessage.fromMap(message));
    } catch (e) {
      print('❌ Failed to save message to local DB: $e');
    }
  }

  Future<void> _saveMessagesToLocal(List<dynamic> messages) async {
    try {
      for (final messageData in messages) {
        await _databaseService.insertMessage(ChatMessage.fromMap(messageData));
      }
    } catch (e) {
      print('❌ Failed to save messages to local DB: $e');
    }
  }

  void _handleSessionStarted(Map<String, dynamic> message) {
    _messageController?.add(message);
    print('🎬 Session started: ${message['session_id']}');
  }

  void disconnect() {
    print('🔌 Manually disconnecting WebSocket');
    _isConnected = false;
    _isReconnecting = false;
    
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();
    _syncTimer?.cancel();
    _heartbeatTimer?.cancel();
    
    _channel?.sink.close();
    _messageController?.close();
    _connectionStatusController?.close();
  }
}

// 오프라인 메시지 관리자
class OfflineMessageManager {
  final DatabaseService _databaseService = DatabaseService();
  final StreamController<List<Map<String, dynamic>>> _pendingMessagesController = 
      StreamController<List<Map<String, dynamic>>>.broadcast();

  Stream<List<Map<String, dynamic>>> get pendingMessagesStream => _pendingMessagesController.stream;

  Future<void> addPendingMessage(String content, int roomId) async {
    try {
      final message = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'content': content,
        'room_id': roomId,
        'timestamp': DateTime.now().toIso8601String(),
        'synced': false,
      };
      
      await _databaseService.addToSyncQueue(message);
      _notifyPendingMessages();
    } catch (e) {
      print('❌ Failed to add pending message: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getPendingMessages() async {
    try {
      return await _databaseService.getPendingMessages();
    } catch (e) {
      print('❌ Failed to get pending messages: $e');
      return [];
    }
  }

  Future<void> markMessageAsSynced(String messageId) async {
    try {
      await _databaseService.markMessageAsSynced(messageId);
      _notifyPendingMessages();
    } catch (e) {
      print('❌ Failed to mark message as synced: $e');
    }
  }

  void _notifyPendingMessages() async {
    try {
      final messages = await getPendingMessages();
      _pendingMessagesController.add(messages);
    } catch (e) {
      print('❌ Failed to notify pending messages: $e');
    }
  }
}

// 메시지 타입 정의
class MessageType {
  static const String message = 'message';
  static const String typing = 'typing';
  static const String response = 'response';
  static const String ping = 'ping';
  static const String pong = 'pong';
  static const String chatHistory = 'chat_history';
  static const String systemMessage = 'system_message';
  static const String question = 'question';
  static const String error = 'error';
}

// 메시지 모델
class ChatMessage {
  final String type;
  final String? content;
  final String? userId;
  final String? timestamp;
  final String? sessionId;
  final String? role;
  final bool? isTyping;
  final List<Map<String, dynamic>>? options;
  
  ChatMessage({
    required this.type,
    this.content,
    this.userId,
    this.timestamp,
    this.sessionId,
    this.role,
    this.isTyping,
    this.options,
  });
  
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      type: json['type'] ?? '',
      content: json['content'],
      userId: json['user_id'],
      timestamp: json['timestamp'],
      sessionId: json['session_id']?.toString(),
      role: json['role'],
      isTyping: json['is_typing'],
      options: json['options'] != null 
        ? List<Map<String, dynamic>>.from(json['options'])
        : null,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'content': content,
      'user_id': userId,
      'timestamp': timestamp,
      'session_id': sessionId,
      'role': role,
      'is_typing': isTyping,
      'options': options,
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      type: map['type'] ?? '',
      content: map['content'],
      userId: map['user_id'],
      timestamp: map['timestamp'],
      sessionId: map['session_id']?.toString(),
      role: map['role'],
      isTyping: map['is_typing'],
      options: map['options'] != null ? List<Map<String, dynamic>>.from(map['options']) : null,
    );
  }
} 