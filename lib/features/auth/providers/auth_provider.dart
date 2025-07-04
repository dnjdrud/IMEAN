import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService = AuthService();

  AuthNotifier() : super(AuthState.initial());

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      state = state.copyWith(isLoading: true);
      
      final response = await _authService.login(
        LoginRequest(
          memberEmail: email,
          memberPass: password,
        ),
      );

      if (response.success && response.data.memberInfo != null) {
        state = state.copyWith(
          user: response.data.memberInfo,
          isAuthenticated: true,
          isLoading: false,
        );
      }

      return response;
    } catch (e) {
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  Future<AuthResponse> register({
    required String email,
    required String password,
    required String nickname,
    String? phone,
  }) async {
    try {
      state = state.copyWith(isLoading: true);
      
      final response = await _authService.register(
        RegisterRequest(
          memberEmail: email,
          memberPass: password,
          memberNickName: nickname,
          memberPhone: phone,
        ),
      );

      // 회원가입 성공 시 이메일 인증 대기 상태로 설정
      if (response.success) {
        state = state.copyWith(
          pendingEmail: email,
          pendingNickname: nickname,
          isLoading: false,
        );
      }

      return response;
    } catch (e) {
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _authService.logout();
      state = AuthState.initial();
    } catch (e) {
      // 로그아웃 실패해도 로컬 상태는 초기화
      state = AuthState.initial();
    }
  }

  Future<EmailVerificationStatus> checkEmailVerification(String email) async {
    try {
      return await _authService.checkEmailVerification(email);
    } catch (e) {
      rethrow;
    }
  }

  Future<EmailVerificationResponse> resendVerificationEmail(String email) async {
    try {
      return await _authService.resendVerificationEmail(email);
    } catch (e) {
      rethrow;
    }
  }

  Future<AuthResponse> verifyEmail(String token) async {
    try {
      final response = await _authService.verifyEmail(token);
      
      if (response.success && response.data.memberInfo != null) {
        state = state.copyWith(
          user: response.data.memberInfo,
          isAuthenticated: true,
          pendingEmail: null,
          pendingNickname: null,
        );
      }

      return response;
    } catch (e) {
      rethrow;
    }
  }

  void clearPendingEmail() {
    state = state.copyWith(
      pendingEmail: null,
      pendingNickname: null,
    );
  }
}

class AuthState {
  final User? user;
  final bool isAuthenticated;
  final bool isLoading;
  final String? pendingEmail;
  final String? pendingNickname;

  const AuthState({
    this.user,
    this.isAuthenticated = false,
    this.isLoading = false,
    this.pendingEmail,
    this.pendingNickname,
  });

  factory AuthState.initial() => const AuthState();

  AuthState copyWith({
    User? user,
    bool? isAuthenticated,
    bool? isLoading,
    String? pendingEmail,
    String? pendingNickname,
  }) {
    return AuthState(
      user: user ?? this.user,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      pendingEmail: pendingEmail ?? this.pendingEmail,
      pendingNickname: pendingNickname ?? this.pendingNickname,
    );
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
}); 