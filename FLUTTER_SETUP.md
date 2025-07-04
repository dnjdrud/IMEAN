# 🚀 Flutter 설치 및 I-mean 앱 설정 가이드

## 📱 Flutter 설치

### 1. Flutter SDK 설치

#### macOS
```bash
# Homebrew로 설치
brew install flutter

# 또는 수동 설치
cd ~/development
git clone https://github.com/flutter/flutter.git
export PATH="$PATH:~/development/flutter/bin"
```

#### Windows
```bash
# Flutter SDK 다운로드
# https://docs.flutter.dev/get-started/install/windows

# 환경변수 설정
# PATH에 flutter\bin 추가
```

#### Linux
```bash
# Flutter SDK 다운로드
cd ~/development
git clone https://github.com/flutter/flutter.git
export PATH="$PATH:~/development/flutter/bin"
```

### 2. Flutter 환경 확인
```bash
flutter doctor
```

### 3. 필요한 도구 설치
```bash
# Android Studio 설치 (Android 개발용)
# Xcode 설치 (iOS 개발용, macOS만)
# VS Code Flutter 확장 설치
```

## 🛠 프로젝트 설정

### 1. 프로젝트 생성
```bash
cd /path/to/your/project
flutter create i_mean_flutter_app
cd i_mean_flutter_app
```

### 2. 의존성 설치
```bash
flutter pub get
```

### 3. 코드 생성
```bash
# JSON 직렬화 코드 생성
flutter packages pub run build_runner build
```

## 📱 앱 실행

### 1. 디바이스 연결 확인
```bash
flutter devices
```

### 2. 앱 실행
```bash
# iOS 시뮬레이터
flutter run -d ios

# Android 에뮬레이터
flutter run -d android

# 웹 브라우저
flutter run -d chrome
```

## 🔧 백엔드 연동

### 1. 백엔드 서버 실행
```bash
cd I-mean-ai-chat-newdev
python start_server.py
```

### 2. API URL 설정
`lib/core/config/app_config.dart`에서 API URL 확인:
```dart
static const String apiBaseUrl = 'http://localhost:8000/api';
static const String websocketUrl = 'ws://localhost:8000/api/sessions/ws';
```

### 3. 네트워크 설정 (Android)
`android/app/src/main/AndroidManifest.xml`에 인터넷 권한 추가:
```xml
<uses-permission android:name="android.permission.INTERNET" />
```

## 📦 빌드 및 배포

### 1. 앱 빌드
```bash
# Android APK
flutter build apk

# Android App Bundle
flutter build appbundle

# iOS
flutter build ios
```

### 2. 앱 서명 (배포용)
```bash
# Android 키스토어 생성
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

# key.properties 파일 생성
# android/key.properties
storePassword=<password>
keyPassword=<password>
keyAlias=upload
storeFile=<path>/upload-keystore.jks
```

## 🎨 UI/UX 특징

### Material Design 3
- 최신 Material Design 가이드라인 적용
- 다크/라이트 모드 지원
- 반응형 디자인

### 커스텀 테마
- 브랜드 컬러 적용
- 일관된 디자인 시스템
- 접근성 고려

### 애니메이션
- 부드러운 화면 전환
- 로딩 애니메이션
- 인터랙션 피드백

## 🔄 기존 웹 앱과의 차이점

### 장점
- ✅ 네이티브 성능
- ✅ 오프라인 지원
- ✅ 푸시 알림
- ✅ 카메라/갤러리 접근
- ✅ 더 나은 사용자 경험

### 호환성
- ✅ 동일한 백엔드 API 사용
- ✅ 동일한 데이터 모델
- ✅ 동일한 비즈니스 로직

## 🐛 문제 해결

### 1. Flutter 설치 문제
```bash
flutter doctor --android-licenses
flutter clean
flutter pub get
```

### 2. 네트워크 연결 문제
- 백엔드 서버 실행 확인
- API URL 설정 확인
- 방화벽 설정 확인

### 3. 빌드 오류
```bash
flutter clean
flutter pub get
flutter build apk --debug
```

## 📱 플랫폼별 고려사항

### iOS
- App Store 배포 준비
- 인증서 및 프로비저닝 프로파일
- iOS 가이드라인 준수

### Android
- Google Play Store 배포 준비
- 앱 서명 설정
- Android 가이드라인 준수

### 웹
- PWA 지원
- 브라우저 호환성
- SEO 최적화

---

**Flutter로 변환하면 더 나은 모바일 경험을 제공할 수 있습니다! 🎉** 