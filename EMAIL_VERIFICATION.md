# 📧 이메일 인증 시스템 가이드

## 개요

I-Mean AI Chat 서비스에 이메일 인증 기능이 추가되었습니다. 사용자는 회원가입 후 이메일 인증을 완료해야 서비스를 이용할 수 있습니다.

## 🚀 빠른 시작

### 1. 환경 설정

`.env.dev` 파일에 이메일 설정을 추가하세요:

```env
# Email Configuration
MAIL_USERNAME=your_email@gmail.com
MAIL_PASSWORD=your_app_password
MAIL_FROM=your_email@gmail.com
MAIL_PORT=587
MAIL_SERVER=smtp.gmail.com
MAIL_TLS=True
MAIL_SSL=False
```

### 2. Gmail 앱 비밀번호 설정

1. [Google 계정 설정](https://myaccount.google.com/) 접속
2. **보안** → **2단계 인증** 활성화
3. **앱 비밀번호** 생성:
   - 앱 선택: **메일**
   - 기기 선택: **기타 (맞춤 이름)**
   - 이름 입력: `I-Mean AI Chat`
4. 생성된 16자리 비밀번호를 `MAIL_PASSWORD`에 설정

### 3. 데이터베이스 마이그레이션

```bash
python migrate_email_verification.py
```

## 📋 API 엔드포인트

### 회원가입 (이메일 인증 포함)
```http
POST /member/register
Content-Type: application/json

{
  "memberEmail": "user@example.com",
  "memberPass": "password123",
  "memberNickName": "사용자",
  "memberPhone": "010-1234-5678"
}
```

**응답:**
```json
{
  "success": true,
  "message": "회원가입이 완료되었습니다. 이메일을 확인하여 인증을 완료해주세요.",
  "data": {
    "memberId": 1,
    "memberEmail": "user@example.com",
    "memberNickName": "사용자",
    "isEmailVerified": false
  }
}
```

### 이메일 인증
```http
GET /auth/verify-email?token=verification_token_here
```

**응답:**
```json
{
  "success": true,
  "message": "이메일 인증이 완료되었습니다!",
  "data": {
    "memberId": 1,
    "memberEmail": "user@example.com",
    "memberNickName": "사용자",
    "isEmailVerified": true
  }
}
```

### 인증 메일 재발송
```http
POST /auth/resend-verification
Content-Type: application/json

{
  "email": "user@example.com"
}
```

### 인증 상태 확인
```http
GET /auth/check-verification/user@example.com
```

### 로그인 (인증 완료 후)
```http
POST /member/login
Content-Type: application/json

{
  "memberEmail": "user@example.com",
  "memberPass": "password123"
}
```

## 🔄 사용자 플로우

### 1. 회원가입
1. 사용자가 회원가입 폼 작성
2. 시스템에서 이메일 중복 확인
3. 인증 토큰 생성 및 저장
4. 인증 이메일 발송
5. 회원 정보 저장 (미인증 상태)

### 2. 이메일 인증
1. 사용자가 이메일에서 인증 링크 클릭
2. 토큰 검증
3. 이메일 인증 상태 업데이트
4. 환영 이메일 발송
5. 로그인 가능 상태로 변경

### 3. 로그인
1. 사용자가 로그인 시도
2. 이메일/비밀번호 검증
3. **이메일 인증 상태 확인** (새로 추가)
4. 인증 완료된 경우에만 로그인 허용

## 🛠 개발자 가이드

### 이메일 서비스 사용법

```python
from app.services.email_service import EmailService

# 이메일 서비스 초기화
email_service = EmailService()

# 인증 이메일 발송
success = await email_service.send_verification_email(
    email="user@example.com",
    nickname="사용자",
    verification_token="token_here",
    base_url="http://localhost:8000"
)

# 환영 이메일 발송
success = await email_service.send_welcome_email(
    email="user@example.com",
    nickname="사용자"
)
```

### 데이터베이스 스키마

```sql
ALTER TABLE member 
ADD COLUMN is_email_verified BOOLEAN DEFAULT FALSE,
ADD COLUMN email_verification_token VARCHAR(255) NULL,
ADD COLUMN email_verified_at DATETIME NULL;
```

### 환경 변수

| 변수명 | 설명 | 예시 |
|--------|------|------|
| `MAIL_USERNAME` | 이메일 계정 | `your_email@gmail.com` |
| `MAIL_PASSWORD` | 앱 비밀번호 | `abcd efgh ijkl mnop` |
| `MAIL_FROM` | 발신자 이메일 | `your_email@gmail.com` |
| `MAIL_PORT` | SMTP 포트 | `587` |
| `MAIL_SERVER` | SMTP 서버 | `smtp.gmail.com` |
| `MAIL_TLS` | TLS 사용 여부 | `True` |
| `MAIL_SSL` | SSL 사용 여부 | `False` |

## 🔧 문제 해결

### 이메일 발송 실패
1. Gmail 앱 비밀번호가 올바른지 확인
2. 2단계 인증이 활성화되어 있는지 확인
3. 방화벽에서 SMTP 포트(587) 차단 여부 확인

### 인증 토큰 만료
- 토큰은 24시간 후 만료됩니다
- 만료된 경우 재발송 API를 사용하세요

### 데이터베이스 오류
```bash
# 마이그레이션 재실행
python migrate_email_verification.py

# 롤백 (필요시)
python migrate_email_verification.py --rollback
```

## 📧 이메일 템플릿

### 인증 이메일
- 제목: `[I-Mean] 이메일 인증을 완료해주세요`
- 내용: HTML 형식의 인증 링크 포함
- 만료 시간: 24시간

### 환영 이메일
- 제목: `[I-Mean] 가입이 완료되었습니다!`
- 내용: 서비스 이용 안내 및 환영 메시지

## 🔒 보안 고려사항

1. **토큰 보안**: UUID4를 사용하여 예측 불가능한 토큰 생성
2. **토큰 만료**: 24시간 후 자동 만료
3. **토큰 재사용 방지**: 인증 완료 후 토큰 삭제
4. **이메일 검증**: 실제 이메일 주소 형식 검증
5. **중복 인증 방지**: 이미 인증된 이메일 재인증 차단

## 📝 로그

이메일 관련 로그는 `logs/app.log`에 기록됩니다:

```
2024-01-01 12:00:00 - email_service - INFO - Verification email sent to user@example.com
2024-01-01 12:00:00 - email_service - INFO - Welcome email sent to user@example.com
2024-01-01 12:00:00 - email_service - ERROR - Failed to send verification email to user@example.com: SMTPAuthenticationError
``` 