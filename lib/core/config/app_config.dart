class AppConfig {
  // API 설정
  static const String apiBaseUrl = 'http://localhost:8000/api';
  static const String websocketUrl = 'ws://localhost:8000/api/sessions/ws';
  
  // 앱 설정
  static const String appName = 'I:mean';
  static const String appVersion = '1.0.0';
  
  // 토큰 설정
  static const String tokenKey = 'imean_access_token';
  static const String refreshTokenKey = 'imean_refresh_token';
  static const String memberCodeKey = 'imean_member_code';
  static const String memberIdKey = 'imean_member_id';
  static const String coupleIdKey = 'imean_couple_id';
  static const String memberRoleKey = 'imean_member_role';
  static const String coupleStatusKey = 'imean_couple_status';
  static const String memberNicknameKey = 'imean_member_nickname';
  
  // WebSocket 설정
  static const int websocketReconnectAttempts = 5;
  static const int websocketReconnectInterval = 3000; // 3초
  static const int websocketHeartbeatInterval = 30000; // 30초
  
  // UI 설정
  static const double defaultPadding = 16.0;
  static const double defaultRadius = 16.0; // 더 둥근 모서리
  static const Duration defaultAnimationDuration = Duration(milliseconds: 300);
  
  // 색상 테마 (Next.js 프론트엔드 스타일 반영)
  static const int primaryColor = 0xFF5A9B5A; // 메인 녹색
  static const int secondaryColor = 0xFFF4E6A1; // 노란색 버튼
  static const int backgroundColor = 0xFFF0F8F0; // 연한 녹색 배경
  static const int textColor = 0xFF5A5A5A; // 메인 텍스트
  static const int textSecondaryColor = 0xFF999999; // 보조 텍스트
  static const int cardBackgroundColor = 0xFFFFFFFF; // 카드 배경
  static const int inputBackgroundColor = 0xCCFFFFFF; // 반투명 입력 필드
  static const int shadowColor = 0x1A000000; // 그림자 색상
} 