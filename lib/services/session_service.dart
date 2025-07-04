import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../config/server_config.dart';

class SessionService {
  final String baseUrl;
  final String token;

  SessionService({
    required this.baseUrl,
    required this.token,
  });

  // 세션 생성
  Future<Map<String, dynamic>> createSession({
    required int roomId,
    required String topic,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/sessions/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'room_id': roomId,
          'topic': topic,
        }),
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data,
          'message': '세션이 생성되었습니다.',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '세션 생성에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 세션 조회
  Future<Map<String, dynamic>> getSession(int sessionId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/sessions/$sessionId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data,
          'message': '세션 정보를 조회했습니다.',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '세션 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 세션 메시지 조회
  Future<Map<String, dynamic>> getSessionMessages(int sessionId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/sessions/$sessionId/messages'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data,
          'message': '세션 메시지를 조회했습니다.',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '세션 메시지 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 세션 종료
  Future<Map<String, dynamic>> endSession(int sessionId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/sessions/$sessionId/end'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data,
          'message': '세션이 종료되었습니다.',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '세션 종료에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 세션 연장
  Future<Map<String, dynamic>> extendSession(int sessionId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/sessions/$sessionId/extend'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data,
          'message': '세션이 연장되었습니다.',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '세션 연장에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 세션 응답 (연장/종료 질문에 대한 응답)
  Future<Map<String, dynamic>> respondToSessionQuestion({
    required int sessionId,
    required String response,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/sessions/$sessionId/respond'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'response': response,
        }),
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data,
          'message': '응답이 전송되었습니다.',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '응답 전송에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 세션 타이머 관리
  Timer? _sessionTimer;
  Function()? _onTimerExpired;
  Function()? _onTimerWarning;

  void startSessionTimer({
    required Duration duration,
    required Function() onExpired,
    Function()? onWarning,
    Duration? warningTime,
  }) {
    _onTimerExpired = onExpired;
    _onTimerWarning = onWarning;

    _sessionTimer = Timer(duration, () {
      _onTimerExpired?.call();
    });

    if (warningTime != null && onWarning != null) {
      Timer(duration - warningTime, () {
        _onTimerWarning?.call();
      });
    }
  }

  void stopSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = null;
  }

  void cancelTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = null;
  }
}

// 세션 상태 관리자
class SessionStateManager {
  static final SessionStateManager _instance = SessionStateManager._internal();
  factory SessionStateManager() => _instance;
  SessionStateManager._internal();

  SessionState _currentState = SessionState.idle;
  final List<Function(SessionState)> _listeners = [];

  SessionState get currentState => _currentState;

  void addListener(Function(SessionState) listener) {
    _listeners.add(listener);
  }

  void removeListener(Function(SessionState) listener) {
    _listeners.remove(listener);
  }

  void updateState(SessionState newState) {
    _currentState = newState;
    for (final listener in _listeners) {
      listener(newState);
    }
  }

  void handleSessionEvent(String eventType, Map<String, dynamic> data) {
    switch (eventType) {
      case 'session_started':
        updateState(SessionState.active);
        break;
      case 'session_ended':
        updateState(SessionState.completed);
        break;
      case 'session_extended':
        updateState(SessionState.extended);
        break;
      case 'question_pending':
        updateState(SessionState.waitingForResponse);
        break;
      default:
        updateState(SessionState.idle);
    }
  }
}

enum SessionState {
  idle,
  active,
  extended,
  waitingForResponse,
  completed,
  error,
} 