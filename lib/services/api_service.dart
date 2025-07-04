import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // 서버 주소 설정 (iPhone에서 테스트할 때는 Mac의 IP 주소 사용)
  static const String baseUrl = 'http://127.0.0.1:8000';
  
  // 공통 헤더
  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // 토큰이 있는 경우 헤더에 추가
  static Map<String, String> _getAuthHeaders(String? token) {
    final headers = Map<String, String>.from(_headers);
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // ==================== 기본 API ====================
  
  // 서버 연결 테스트
  static Future<Map<String, dynamic>> testConnection() async {
    try {
      final url = Uri.parse('$baseUrl/health');
      final response = await http.get(url, headers: _headers);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': jsonDecode(response.body),
          'message': '서버 연결 성공',
        };
      } else {
        return {
          'success': false,
          'message': '서버 응답 오류: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '연결 오류: $e',
      };
    }
  }

  // 서버 정보 가져오기
  static Future<Map<String, dynamic>> getServerInfo() async {
    try {
      final url = Uri.parse('$baseUrl/');
      final response = await http.get(url, headers: _headers);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': jsonDecode(response.body),
          'message': '서버 정보 조회 성공',
        };
      } else {
        return {
          'success': false,
          'message': '서버 정보 조회 실패',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '연결 오류: $e',
      };
    }
  }

  // ==================== 인증 관련 API ====================
  
  // 회원가입 - 백엔드 엔드포인트에 맞게 수정
  static Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String username,
    String? phone,
    String? coupleCode,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/auth/member/register');
      
      final body = <String, dynamic>{
        'memberEmail': email,
        'memberPass': password,
        'memberNickName': username,
      };
      
      if (phone != null && phone.isNotEmpty) {
        body['memberPhone'] = phone;
      }
      
      final response = await http.post(
        url,
        headers: _headers,
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return {
          'success': responseData['success'] ?? true,
          'data': responseData['data'],
          'message': responseData['message'] ?? '회원가입이 완료되었습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '회원가입에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 로그인 - 백엔드 엔드포인트에 맞게 수정
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/auth/member/login');
      
      final response = await http.post(
        url,
        headers: _headers,
        body: jsonEncode({
          'memberEmail': email,
          'memberPass': password,
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return {
          'success': responseData['success'] ?? true,
          'data': responseData['data'],
          'message': responseData['message'] ?? '로그인 성공',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '로그인에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 로그아웃 - 백엔드 엔드포인트에 맞게 수정
  static Future<Map<String, dynamic>> logout(String token) async {
    try {
      final url = Uri.parse('$baseUrl/auth/logout');
      
      final response = await http.post(
        url,
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return {
          'success': responseData['success'] ?? true,
          'message': responseData['message'] ?? '로그아웃되었습니다.',
        };
      } else {
        return {
          'success': false,
          'message': '로그아웃에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 사용자 정보 조회 - 백엔드에 맞게 수정
  static Future<Map<String, dynamic>> getUserInfo(String token) async {
    try {
      final url = Uri.parse('$baseUrl/auth/member/me');
      
      final response = await http.get(
        url,
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return {
          'success': responseData['success'] ?? true,
          'data': responseData['data'],
          'message': responseData['message'] ?? '사용자 정보 조회 성공',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '사용자 정보 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // ==================== 커플 관련 API ====================
  
  // 커플 등록
  static Future<Map<String, dynamic>> registerCouple({
    required String token,
    required int memberId,
    required String coupleCode,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/couple/register'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'memberId': memberId,
          'coupleCode': coupleCode,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '커플 등록에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 커플 정보 조회
  static Future<Map<String, dynamic>> getCoupleInfo({
    required String token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth/member/me'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '커플 정보 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 커플 해제
  static Future<Map<String, dynamic>> breakUpCouple({
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/couple/breakup'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '커플 해제에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 내 커플 코드 조회
  static Future<Map<String, dynamic>> getMyCoupleCode({
    required String token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth/member/me'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        final memberInfo = data['data'];
        return {
          'success': true,
          'data': {
            'memberCode': memberInfo['memberCode'],
            'coupleStatus': memberInfo['coupleStatus'],
            'coupleId': memberInfo['coupleId'],
          },
          'message': data['message'],
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '커플 코드 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // ==================== 채팅방 관련 API ====================
  
  // 채팅방 목록 조회 - 백엔드 엔드포인트에 맞게 수정
  static Future<Map<String, dynamic>> getRooms(String token) async {
    try {
      // 사용자 정보를 먼저 조회하여 couple_id를 얻음
      final userInfo = await getUserInfo(token);
      if (!userInfo['success']) {
        return userInfo;
      }
      
      final coupleId = userInfo['data']['coupleId'];
      if (coupleId == null) {
        return {
          'success': true,
          'data': [],
          'message': '커플이 등록되지 않았습니다.',
        };
      }
      
      final url = Uri.parse('$baseUrl/rooms/');
      final response = await http.get(
        url,
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': jsonDecode(response.body),
          'message': '채팅방 목록 조회 성공',
        };
      } else {
        return {
          'success': false,
          'message': '채팅방 목록 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 채팅방 생성 - 백엔드 엔드포인트에 맞게 수정
  static Future<Map<String, dynamic>> createRoom({
    required String token,
    required String roomName,
    required int coupleId,
    required int userId,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/rooms/');
      
      final body = <String, dynamic>{
        'room_name': roomName,
        'couple_id': coupleId,
        'user_id': userId,
      };
      
      final response = await http.post(
        url,
        headers: _getAuthHeaders(token),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': jsonDecode(response.body),
          'message': '채팅방이 생성되었습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '채팅방 생성에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 채팅방 상세 정보 조회 - 백엔드 엔드포인트에 맞게 수정
  static Future<Map<String, dynamic>> getRoomDetail({
    required String token,
    required int roomId,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/rooms/$roomId');
      
      final response = await http.get(
        url,
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': jsonDecode(response.body),
          'message': '채팅방 정보 조회 성공',
        };
      } else {
        return {
          'success': false,
          'message': '채팅방 정보 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 채팅방 삭제 - 백엔드에 엔드포인트 추가됨
  static Future<Map<String, dynamic>> deleteRoom({
    required String token,
    required int roomId,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/rooms/$roomId');
      
      final response = await http.delete(
        url,
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? '채팅방이 삭제되었습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '채팅방 삭제에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // ==================== 채팅 메시지 관련 API ====================
  
  // 채팅 메시지 전송 - WebSocket으로 변경 예정
  static Future<Map<String, dynamic>> sendMessage({
    required String token,
    required int roomId,
    required String message,
  }) async {
    try {
      return {
        'success': false,
        'message': '메시지 전송은 WebSocket을 통해 처리됩니다.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 채팅 메시지 목록 조회 - 백엔드 엔드포인트에 맞게 수정
  static Future<Map<String, dynamic>> getMessages({
    required String token,
    required int sessionId,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/chat/logs/$sessionId');
      
      final response = await http.get(
        url,
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': jsonDecode(response.body),
          'message': '메시지 목록 조회 성공',
        };
      } else {
        return {
          'success': false,
          'message': '메시지 목록 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // ==================== 감정 분석 관련 API ====================
  
  // 감정 분석 - 백엔드에 엔드포인트 없음 (WebSocket에서 처리)
  static Future<Map<String, dynamic>> analyzeEmotion({
    required String token,
    required String text,
  }) async {
    try {
      return {
        'success': false,
        'message': '감정 분석은 WebSocket을 통해 실시간으로 처리됩니다.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 감정 분석 리포트 생성 - 백엔드에 엔드포인트 없음
  static Future<Map<String, dynamic>> generateEmotionReport({
    required String token,
    required int roomId,
    String? startDate,
    String? endDate,
  }) async {
    try {
      return {
        'success': false,
        'message': '감정 분석 리포트 기능은 백엔드에 엔드포인트가 없습니다.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // ==================== 세션 관련 API ====================
  
  // 세션 목록 조회
  static Future<Map<String, dynamic>> getSessions({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/sessions/'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': '세션 목록을 조회했습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '세션 목록 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 세션 생성
  static Future<Map<String, dynamic>> createSession({
    required String token,
    required int roomId,
    required String topic,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/sessions/'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'room_id': roomId,
          'topic': topic,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': '세션이 생성되었습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '세션 생성에 실패했습니다.',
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
  static Future<Map<String, dynamic>> getSession({
    required String token,
    required int sessionId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/sessions/$sessionId'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': '세션 정보를 조회했습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '세션 조회에 실패했습니다.',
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
  static Future<Map<String, dynamic>> getSessionMessages({
    required String token,
    required int sessionId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/sessions/$sessionId/messages'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': '세션 메시지를 조회했습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '세션 메시지 조회에 실패했습니다.',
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
  static Future<Map<String, dynamic>> endSession({
    required String token,
    required int sessionId,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/sessions/$sessionId/end'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': '세션이 종료되었습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '세션 종료에 실패했습니다.',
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
  static Future<Map<String, dynamic>> extendSession({
    required String token,
    required int sessionId,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/sessions/$sessionId/extend'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': '세션이 연장되었습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '세션 연장에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 세션 질문 응답
  static Future<Map<String, dynamic>> respondToSessionQuestion({
    required String token,
    required int sessionId,
    required String response,
  }) async {
    try {
      final httpResponse = await http.post(
        Uri.parse('$baseUrl/sessions/$sessionId/respond'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'response_value': response,
        }),
      );

      if (httpResponse.statusCode == 200) {
        final data = jsonDecode(httpResponse.body);
        return {
          'success': true,
          'data': data,
          'message': '응답이 전송되었습니다.',
        };
      } else {
        final errorData = jsonDecode(httpResponse.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '응답 전송에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // ==================== 감정 분석 API ====================
  
  // 감정 로그 조회
  static Future<Map<String, dynamic>> getRecentEmotions({
    required String token,
    required int roomId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/emotion/emotions/$roomId'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': '감정 로그를 조회했습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '감정 로그 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // ==================== 추가 유틸리티 메서드 ====================
  
  // 세션 ID 목록 조회
  static Future<Map<String, dynamic>> getSessionIds({
    required String token,
    required int roomId,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/chat/sessions/$roomId');
      
      final response = await http.get(
        url,
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': jsonDecode(response.body),
          'message': '세션 ID 목록 조회 성공',
        };
      } else {
        return {
          'success': false,
          'message': '세션 ID 목록 조회에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 세션 응답 전송
  static Future<Map<String, dynamic>> sendSessionResponse({
    required String token,
    required int sessionId,
    required String response,
  }) async {
    try {
      final httpResponse = await http.post(
        Uri.parse('$baseUrl/sessions/$sessionId/respond'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'response_value': response,
        }),
      );

      if (httpResponse.statusCode == 200) {
        final data = jsonDecode(httpResponse.body);
        return {
          'success': true,
          'data': data,
          'message': '응답이 전송되었습니다.',
        };
      } else {
        final errorData = jsonDecode(httpResponse.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '응답 전송에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 커플 정보 조회 (인스턴스 메서드)
  Future<Map<String, dynamic>?> getCoupleInfoInstance(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth/member/me'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('커플 정보 조회 실패: $e');
      return null;
    }
  }

  // 커플 프로필 업데이트
  Future<bool> updateCoupleProfile(
    String token, {
    String? nickname,
    String? anniversary,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (nickname != null) data['nickname'] = nickname;
      if (anniversary != null) data['anniversary'] = anniversary;

      final response = await http.put(
        Uri.parse('$baseUrl/auth/member/me'),
        headers: _getAuthHeaders(token),
        body: jsonEncode(data),
      );
      
      return response.statusCode == 200;
    } catch (e) {
      print('커플 프로필 업데이트 실패: $e');
      return false;
    }
  }

  // 커플 관계 해제
  Future<bool> breakupCouple(String token) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/couple/breakup'),
        headers: _getAuthHeaders(token),
      );
      
      return response.statusCode == 200;
    } catch (e) {
      print('커플 관계 해제 실패: $e');
      return false;
    }
  }

  // 이메일 인증코드 발송
  static Future<Map<String, dynamic>> sendEmailVerification(String email) async {
    try {
      final url = Uri.parse('$baseUrl/member/send-verification-code');
      final response = await http.post(
        url,
        headers: _headers,
        body: jsonEncode({'email': email}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': data['success'] ?? true,
          'message': data['message'] ?? '인증 코드가 발송되었습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '인증 코드 발송에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 이메일 인증코드 확인
  static Future<Map<String, dynamic>> verifyEmailCode(String email, String code) async {
    try {
      final url = Uri.parse('$baseUrl/member/verify-code');
      final response = await http.post(
        url,
        headers: _headers,
        body: jsonEncode({'memberEmail': email, 'code': code}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': data['success'] ?? true,
          'message': data['message'] ?? '이메일 인증이 완료되었습니다.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '이메일 인증에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }
} 