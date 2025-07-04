# 🗄️ IMEAN 데이터베이스 설정 가이드

## 📋 데이터베이스 정보

- **데이터베이스명**: IMEAN
- **호스트**: localhost
- **포트**: 3306 (기본 MySQL 포트)
- **사용자**: root
- **비밀번호**: 직접 입력 필요

## 🔧 환경변수 설정

### 1. 환경변수 파일 생성

```bash
cd I-mean-ai-chat-newdev
cp env.sample .env.dev
```

### 2. .env.dev 파일 편집

```env
# Database Configuration
DB_URL=mysql+pymysql://root:YOUR_ACTUAL_PASSWORD@localhost:3306/IMEAN

# JWT Configuration
JWT_SECRET_KEY=your_jwt_secret_key_here_make_it_long_and_random

# OpenAI Configuration (선택사항)
OPENAI_API_KEY=your_openai_api_key_here

# Application Configuration
SESSION_DURATION_MINUTES=1

# Logging Configuration
LOG_LEVEL=INFO
LOG_DIR=logs

# Environment
ENV=dev
```

### 3. 비밀번호 입력 방법

`DB_URL`에서 `YOUR_ACTUAL_PASSWORD` 부분을 실제 MySQL root 비밀번호로 변경:

```env
# 예시
DB_URL=mysql+pymysql://root:mypassword123@localhost:3306/IMEAN
```

## 🗄️ MySQL 데이터베이스 확인

### 1. MySQL 접속
```bash
mysql -u root -p
# 비밀번호 입력
```

### 2. 데이터베이스 확인
```sql
SHOW DATABASES;
```

### 3. IMEAN 데이터베이스 선택
```sql
USE IMEAN;
```

### 4. 테이블 확인
```sql
SHOW TABLES;
```

## 🚀 서버 실행

### 1. 환경변수 확인
```bash
# .env.dev 파일이 있는지 확인
ls -la .env.dev
```

### 2. 서버 실행
```bash
python start_server.py
```

### 3. 연결 테스트
- http://localhost:8000 접속
- http://localhost:8000/docs (Swagger 문서)

## 🔍 문제 해결

### 1. 데이터베이스 연결 오류
```bash
# MySQL 서비스 상태 확인
brew services list | grep mysql

# MySQL 서비스 시작
brew services start mysql

# 또는
sudo systemctl start mysql
```

### 2. 권한 오류
```sql
-- MySQL에서 권한 확인
SELECT User, Host FROM mysql.user WHERE User = 'root';

-- 필요시 권한 부여
GRANT ALL PRIVILEGES ON IMEAN.* TO 'root'@'localhost';
FLUSH PRIVILEGES;
```

### 3. 데이터베이스 존재하지 않음
```sql
-- IMEAN 데이터베이스 생성
CREATE DATABASE IMEAN CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

### 4. 포트 충돌
```bash
# 3306 포트 사용 중인 프로세스 확인
lsof -i :3306

# MySQL 프로세스 확인
ps aux | grep mysql
```

## 📊 데이터베이스 스키마

### 필수 테이블
- `member` - 회원 정보
- `couples` - 커플 정보
- `rooms` - 채팅방 정보
- `sessions` - 채팅 세션
- `messages` - 메시지
- `logs` - 채팅 로그

### 테이블 생성 (자동)
서버 실행 시 필요한 테이블이 자동으로 생성됩니다.

## 🔐 보안 고려사항

1. **비밀번호 보안**
   - 강력한 비밀번호 사용
   - .env.dev 파일을 Git에 커밋하지 않음
   - 프로덕션에서는 환경변수 사용

2. **데이터베이스 보안**
   - root 계정 대신 전용 사용자 생성 권장
   - 필요한 권한만 부여
   - 방화벽 설정

## 📝 체크리스트

- [ ] MySQL 설치 및 실행
- [ ] IMEAN 데이터베이스 생성
- [ ] .env.dev 파일 생성
- [ ] 비밀번호 설정
- [ ] 서버 실행 테스트
- [ ] API 연결 확인

---

**데이터베이스 설정이 완료되면 백엔드 서버가 정상적으로 실행됩니다! 🎉** 