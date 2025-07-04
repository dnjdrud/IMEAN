import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';

class AuthService {
  // AppConfig에서 설정 가져오기
  static const String baseUrl = AppConfig.apiBaseUrl;
  
  // 회원가입 API
  static Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String username,
    String? coupleCode, // 커플 코드 (선택사항)
  }) async {
    try {
      final url = Uri.parse('$baseUrl/member/register');
      
      print('회원가입 요청 URL: $url'); // 디버깅용
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'memberEmail': email,
          'memberPass': password,
          'memberNickName': username,
          'memberPhone': null,
        }),
      );

      print('응답 상태 코드: ${response.statusCode}'); // 디버깅용
      print('응답 내용: ${response.body}'); // 디버깅용

      if (response.statusCode == 201 || response.statusCode == 200) {
        // 회원가입 성공
        final responseData = jsonDecode(response.body);
        return {
          'success': responseData['success'] ?? true,
          'data': responseData['data'] ?? responseData,
          'message': responseData['message'] ?? '회원가입이 완료되었습니다.',
        };
      } else {
        // 회원가입 실패
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'message': errorData['detail'] ?? '회원가입에 실패했습니다.',
        };
      }
    } catch (e) {
      print('회원가입 오류: $e'); // 디버깅용
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 로그인 API
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/member/login');
      
      print('로그인 요청 URL: $url'); // 디버깅용
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'memberEmail': email,
          'memberPass': password,
        }),
      );

      print('응답 상태 코드: ${response.statusCode}'); // 디버깅용
      print('응답 내용: ${response.body}'); // 디버깅용

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return {
          'success': responseData['success'] ?? true,
          'data': responseData['data'] ?? responseData,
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
      print('로그인 오류: $e'); // 디버깅용
      return {
        'success': false,
        'message': '네트워크 오류가 발생했습니다: $e',
      };
    }
  }

  // 서버 연결 테스트
  static Future<bool> testConnection() async {
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl.replaceAll('/api', '')}/health');
      final response = await http.get(url);
      return response.statusCode == 200;
    } catch (e) {
      print('서버 연결 테스트 실패: $e');
      return false;
    }
  }
  
  // 서버 정보 가져오기
  static Future<Map<String, dynamic>> getServerInfo() async {
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl.replaceAll('/api', '')}/');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'error': '서버 응답 오류'};
    } catch (e) {
      return {'error': '연결 오류: $e'};
    }
  }
} 