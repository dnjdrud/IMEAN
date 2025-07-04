class ServerConfig {
  // 개발 환경별 서버 주소 설정
  static const String baseUrl = 'http://127.0.0.1:8000';
  
  // 또는 환경변수로 설정
  // static const String baseUrl = String.fromEnvironment(
  //   'API_BASE_URL',
  //   defaultValue: 'http://127.0.0.1:8000',
  // );
} 