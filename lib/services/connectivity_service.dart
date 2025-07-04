import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _connectionStatusController = StreamController<bool>.broadcast();
  
  bool _isConnected = true;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;

  Stream<bool> get connectionStatusStream => _connectionStatusController.stream;
  bool get isConnected => _isConnected;

  Future<void> initialize() async {
    // 초기 연결 상태 확인
    final result = await _connectivity.checkConnectivity();
    _updateConnectionStatus(result);

    // 연결 상태 변화 모니터링
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (ConnectivityResult result) {
        _updateConnectionStatus(result);
      },
    );
  }

  void _updateConnectionStatus(ConnectivityResult result) {
    final wasConnected = _isConnected;
    _isConnected = result != ConnectivityResult.none;
    
    // 연결 상태가 변경된 경우에만 스트림에 알림
    if (wasConnected != _isConnected) {
      _connectionStatusController.add(_isConnected);
      print('네트워크 상태 변경: ${_isConnected ? '온라인' : '오프라인'}');
    }
  }

  Future<bool> checkConnection() async {
    final result = await _connectivity.checkConnectivity();
    _updateConnectionStatus(result);
    return _isConnected;
  }

  void dispose() {
    _connectivitySubscription?.cancel();
    _connectionStatusController.close();
  }
}

// 오프라인 지원을 위한 메시지 큐 관리자
class OfflineMessageManager {
  static final OfflineMessageManager _instance = OfflineMessageManager._internal();
  factory OfflineMessageManager() => _instance;
  OfflineMessageManager._internal();

  final List<OfflineMessage> _pendingMessages = [];
  final StreamController<List<OfflineMessage>> _pendingMessagesController = 
      StreamController<List<OfflineMessage>>.broadcast();

  Stream<List<OfflineMessage>> get pendingMessagesStream => _pendingMessagesController.stream;
  List<OfflineMessage> get pendingMessages => List.unmodifiable(_pendingMessages);

  void addPendingMessage(OfflineMessage message) {
    _pendingMessages.add(message);
    _pendingMessagesController.add(_pendingMessages);
    print('오프라인 메시지 추가: ${message.content}');
  }

  void removePendingMessage(String messageId) {
    _pendingMessages.removeWhere((msg) => msg.messageId == messageId);
    _pendingMessagesController.add(_pendingMessages);
  }

  void clearPendingMessages() {
    _pendingMessages.clear();
    _pendingMessagesController.add(_pendingMessages);
  }

  void dispose() {
    _pendingMessagesController.close();
  }
}

class OfflineMessage {
  final String messageId;
  final int roomId;
  final String content;
  final DateTime timestamp;
  final String userId;

  OfflineMessage({
    required this.messageId,
    required this.roomId,
    required this.content,
    required this.timestamp,
    required this.userId,
  });

  Map<String, dynamic> toMap() {
    return {
      'messageId': messageId,
      'roomId': roomId,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
      'userId': userId,
    };
  }

  factory OfflineMessage.fromMap(Map<String, dynamic> map) {
    return OfflineMessage(
      messageId: map['messageId'],
      roomId: map['roomId'],
      content: map['content'],
      timestamp: DateTime.parse(map['timestamp']),
      userId: map['userId'],
    );
  }
} 