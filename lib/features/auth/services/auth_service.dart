import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api/api_client.dart';
import '../../../core/config/app_config.dart';
import '../models/user_model.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final ApiClient _apiClient = ApiClient();

  // 회원가입
  Future<AuthResponse> register(RegisterRequest request) async {
    try {
      final response = await _apiClient.post('/member/register', data: request.toJson());
      final authResponse = AuthResponse.fromJson(response.data);
      
      if (authResponse.success) {
        await _saveAuthData(authResponse.data);
      }
      
      return authResponse;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // 로그인
  Future<AuthResponse> login(LoginRequest request) async {
    try {
      final response = await _apiClient.post('/member/login', data: request.toJson());
      final authResponse = AuthResponse.fromJson(response.data);
      
      if (authResponse.success) {
        await _saveAuthData(authResponse.data);
      }
      
      return authResponse;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // 로그아웃
  Future<void> logout() async {
    try {
      await _apiClient.post('/auth/logout');
    } catch (e) {
      // 로그아웃 실패해도 로컬 데이터는 삭제
    } finally {
      await _clearAuthData();
    }
  }

  // 사용자 정보 조회
  Future<User> getProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final memberCode = prefs.getString(AppConfig.memberCodeKey);
      final memberId = prefs.getString(AppConfig.memberIdKey);
      final coupleStatus = prefs.getString(AppConfig.coupleStatusKey);
      final coupleId = prefs.getString(AppConfig.coupleIdKey);
      final memberRole = prefs.getString(AppConfig.memberRoleKey);
      final memberNickname = prefs.getString(AppConfig.memberNicknameKey);

      if (memberCode != null && memberId != null) {
        return User(
          memberId: int.parse(memberId),
          memberCode: memberCode,
          memberEmail: '', // 로컬에 저장되지 않음
          memberNickName: memberNickname ?? '',
          coupleStatus: coupleStatus ?? 'SINGLE',
          coupleId: coupleId != null ? int.parse(coupleId) : null,
          memberRole: memberRole ?? 'USER',
        );
      }

      // API 호출로 사용자 정보 조회
      final response = await _apiClient.get('/member/profile');
      return User.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // 커플 등록
  Future<AuthResponse> registerCouple(String targetMemberCode) async {
    try {
      final response = await _apiClient.post('/couple/register', data: {
        'targetMemberCode': targetMemberCode,
      });
      final authResponse = AuthResponse.fromJson(response.data);
      
      if (authResponse.success) {
        await _updateCoupleData(authResponse.data);
      }
      
      return authResponse;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // 이메일 인증 상태 확인
  Future<EmailVerificationStatus> checkEmailVerification(String email) async {
    try {
      final response = await _apiClient.get('/auth/check-verification/$email');
      return EmailVerificationStatus.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // 이메일 인증 메일 재발송
  Future<EmailVerificationResponse> resendVerificationEmail(String email) async {
    try {
      final request = EmailVerificationRequest(email: email);
      final response = await _apiClient.post('/auth/resend-verification', data: request.toJson());
      return EmailVerificationResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // 이메일 인증 처리 (웹뷰에서 호출)
  Future<AuthResponse> verifyEmail(String token) async {
    try {
      final response = await _apiClient.get('/auth/verify-email?token=$token');
      return AuthResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // 토큰 확인
  Future<bool> hasValidToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConfig.tokenKey);
    return token != null;
  }

  // 인증 데이터 저장
  Future<void> _saveAuthData(AuthData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConfig.tokenKey, data.accessToken);
    await prefs.setString(AppConfig.refreshTokenKey, data.refreshToken);
    await prefs.setString(AppConfig.memberCodeKey, data.memberInfo.memberCode);
    await prefs.setString(AppConfig.memberIdKey, data.memberInfo.memberId.toString());
    await prefs.setString(AppConfig.coupleStatusKey, data.memberInfo.coupleStatus);
    await prefs.setString(AppConfig.coupleIdKey, data.memberInfo.coupleId?.toString() ?? '');
    await prefs.setString(AppConfig.memberRoleKey, data.memberInfo.memberRole);
    await prefs.setString(AppConfig.memberNicknameKey, data.memberInfo.memberNickName);
  }

  // 커플 데이터 업데이트
  Future<void> _updateCoupleData(AuthData data) async {
    final prefs = await SharedPreferences.getInstance();
    if (data.accessToken.isNotEmpty) {
      await prefs.setString(AppConfig.tokenKey, data.accessToken);
    }
    if (data.memberInfo.coupleStatus.isNotEmpty) {
      await prefs.setString(AppConfig.coupleStatusKey, data.memberInfo.coupleStatus);
    }
    if (data.memberInfo.coupleId != null) {
      await prefs.setString(AppConfig.coupleIdKey, data.memberInfo.coupleId.toString());
    }
  }

  // 인증 데이터 삭제
  Future<void> _clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConfig.tokenKey);
    await prefs.remove(AppConfig.refreshTokenKey);
    await prefs.remove(AppConfig.memberCodeKey);
    await prefs.remove(AppConfig.memberIdKey);
    await prefs.remove(AppConfig.coupleStatusKey);
    await prefs.remove(AppConfig.coupleIdKey);
    await prefs.remove(AppConfig.memberRoleKey);
    await prefs.remove(AppConfig.memberNicknameKey);
  }

  // Dio 에러 처리
  String _handleDioError(DioException e) {
    if (e.response?.data != null && e.response?.data['message'] != null) {
      return e.response?.data['message'];
    }
    
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return '연결 시간이 초과되었습니다.';
      case DioExceptionType.sendTimeout:
        return '요청 시간이 초과되었습니다.';
      case DioExceptionType.receiveTimeout:
        return '응답 시간이 초과되었습니다.';
      case DioExceptionType.badResponse:
        return '서버 오류가 발생했습니다.';
      case DioExceptionType.cancel:
        return '요청이 취소되었습니다.';
      default:
        return '네트워크 오류가 발생했습니다.';
    }
  }

  // 이메일 인증 완료
  static Future<Map<String, dynamic>> verifyEmail(String token) async {
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl}/auth/verify-email?token=$token');
      final response = await http.get(url);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'] ?? '이메일 인증이 완료되었습니다.',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '이메일 인증에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 이메일 인증 재전송
  static Future<Map<String, dynamic>> resendVerification(String email) async {
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl}/auth/resend-verification');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? '인증 이메일이 재발송되었습니다.',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '재전송에 실패했습니다.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': '네트워크 오류: $e',
      };
    }
  }

  // 이메일 인증 상태 확인
  static Future<Map<String, dynamic>> checkVerification(String email) async {
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl}/auth/check-verification/$email');
      final response = await http.get(url);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data['data'],
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? '상태 확인에 실패했습니다.',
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