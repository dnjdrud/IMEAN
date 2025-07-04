# 💚 I-mean Flutter App

AI 기반 커플 상담형 챗 앱의 Flutter 버전입니다.

## 📱 프로젝트 구조

```
lib/
├── main.dart                 # 앱 진입점
├── app/
│   ├── app.dart             # 앱 설정
│   └── theme.dart           # 테마 설정
├── features/
│   ├── auth/                # 인증 기능
│   │   ├── screens/         # 인증 화면
│   │   ├── widgets/         # 인증 위젯
│   │   ├── models/          # 인증 모델
│   │   └── services/        # 인증 서비스
│   ├── chat/                # 채팅 기능
│   │   ├── screens/         # 채팅 화면
│   │   ├── widgets/         # 채팅 위젯
│   │   ├── models/          # 채팅 모델
│   │   └── services/        # 채팅 서비스
│   └── home/                # 홈 화면
├── shared/
│   ├── constants/           # 상수
│   ├── utils/               # 유틸리티
│   ├── widgets/             # 공통 위젯
│   └── services/            # 공통 서비스
└── core/
    ├── api/                 # API 클라이언트
    ├── websocket/           # WebSocket 클라이언트
    └── storage/             # 로컬 저장소
```

## 🛠 기술 스택

- **Framework**: Flutter 3.x
- **Language**: Dart
- **State Management**: Riverpod
- **HTTP Client**: Dio
- **WebSocket**: web_socket_channel
- **Local Storage**: SharedPreferences
- **UI Components**: Material Design 3

## 🚀 설치 및 실행

### 1. Flutter 환경 설정
```bash
# Flutter SDK 설치 확인
flutter doctor

# 의존성 설치
flutter pub get
```

### 2. 환경변수 설정
`lib/core/config/app_config.dart` 파일에서 API URL 설정:
```dart
class AppConfig {
  static const String apiBaseUrl = 'http://localhost:8000/api';
  static const String websocketUrl = 'ws://localhost:8000/api/sessions/ws';
}
```

### 3. 앱 실행
```bash
# iOS 시뮬레이터
flutter run -d ios

# Android 에뮬레이터
flutter run -d android

# 웹 브라우저
flutter run -d chrome
```

## 📱 주요 기능

### 🔐 인증 시스템
- 회원가입
- 로그인/로그아웃
- JWT 토큰 관리
- 자동 로그인

### 💬 채팅 시스템
- 실시간 채팅
- WebSocket 연결
- 메시지 히스토리
- AI 응답

### 👫 커플 관리
- 커플 등록
- 커플 코드 생성
- 커플 상태 관리

## 🔧 API 연동

### 인증 API
- `POST /api/member/register` - 회원가입
- `POST /api/member/login` - 로그인
- `POST /api/auth/logout` - 로그아웃
- `POST /api/couple/register` - 커플 등록

### 채팅 API
- `POST /api/rooms` - 채팅방 생성
- `GET /api/rooms/couple/{couple_id}` - 채팅방 조회

### WebSocket
- `ws://localhost:8000/api/sessions/ws/{room_id}?token={token}`

## 📦 의존성

```yaml
dependencies:
  flutter:
    sdk: flutter
  dio: ^5.0.0
  web_socket_channel: ^2.4.0
  shared_preferences: ^2.2.0
  riverpod: ^2.4.0
  flutter_riverpod: ^2.4.0
  go_router: ^10.0.0
  json_annotation: ^4.8.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.0
  json_serializable: ^6.7.0
```

## 🎨 UI/UX 특징

- **Material Design 3** 적용
- **다크/라이트 모드** 지원
- **반응형 디자인**
- **애니메이션** 효과
- **접근성** 고려

## 🔄 백엔드 연동

기존 FastAPI 백엔드와 완벽 호환:
- 동일한 API 엔드포인트 사용
- JWT 토큰 인증
- WebSocket 실시간 통신
- 동일한 데이터 모델

## 📱 플랫폼 지원

- ✅ iOS
- ✅ Android
- ✅ Web (선택적)
- ✅ Desktop (선택적)

---

**Flutter로 변환하면 더 나은 모바일 경험과 네이티브 성능을 제공할 수 있습니다! 🚀** 