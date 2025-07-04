# 🚀 IMEAN 프로젝트 빠른 시작 가이드 (비밀번호 포함)

## 📋 개요
이 가이드는 IMEAN AI Chat 프로젝트를 비밀번호를 코드에 직접 포함하여 빠르게 실행하는 방법을 설명합니다.

## ⚠️ 보안 주의사항
- 이 방법은 **개발 환경**에서만 사용하세요
- 프로덕션 환경에서는 환경변수나 보안 관리 시스템을 사용하세요
- 코드에 비밀번호를 직접 포함하는 것은 보안상 권장하지 않습니다

## 🔧 사전 준비

### 1. MySQL 설치 (macOS)
```bash
# Homebrew로 MySQL 설치
brew install mysql

# MySQL 서비스 시작
brew services start mysql
```

### 2. Python 패키지 설치
```bash
# 필요한 패키지 설치
pip install fastapi uvicorn sqlalchemy pymysql python-multipart python-jose[cryptography] passlib[bcrypt] websockets
```

## 🚀 자동 실행 방법

### 방법 1: 완전 자동 실행 (권장)
```bash
# 모든 설정을 자동으로 완료하고 서버 시작
python run_complete.py
```

이 스크립트는 다음 작업을 자동으로 수행합니다:
1. ✅ 환경변수 파일 생성 (비밀번호 포함)
2. ✅ MySQL 서비스 확인 및 시작
3. ✅ IMEAN 데이터베이스 생성
4. ✅ 데이터베이스 연결 테스트
5. ✅ 필요한 패키지 설치
6. ✅ 서버 시작

### 방법 2: 단계별 실행
```bash
# 1단계: 환경변수 파일 생성
python setup_with_password.py

# 2단계: 데이터베이스 연결 테스트
python test_db_connection.py

# 3단계: 서버 시작
python start_server.py
```

## 🔧 비밀번호 변경 방법

현재 설정된 비밀번호는 `1q2w3e4r`입니다. 다른 비밀번호를 사용하려면 다음 파일들을 수정하세요:

### 1. run_complete.py
```python
# 47번째 줄 근처
db_password = "1q2w3e4r"  # 실제 비밀번호로 변경하세요
```

### 2. test_db_connection.py
```python
# 35번째 줄 근처
password = "1q2w3e4r"  # 실제 비밀번호로 변경하세요
```

### 3. start_server.py
```python
# 25번째 줄 근처
os.environ['DB_URL'] = 'mysql+pymysql://root:1q2w3e4r@localhost:3306/IMEAN'
```

## 📱 서버 접속

서버가 성공적으로 시작되면 다음 주소로 접속할 수 있습니다:

- **서버 주소**: http://localhost:8000
- **API 문서**: http://localhost:8000/docs
- **대화형 API 문서**: http://localhost:8000/redoc

## 🗄️ 데이터베이스 정보

- **데이터베이스명**: IMEAN
- **호스트**: localhost:3306
- **사용자**: root
- **비밀번호**: 1q2w3e4r (기본값)

## 🔍 문제 해결

### MySQL 연결 실패
```bash
# MySQL 서비스 상태 확인
brew services list | grep mysql

# MySQL 서비스 시작
brew services start mysql

# MySQL 접속 테스트
mysql -u root -p
```

### 패키지 설치 실패
```bash
# pip 업그레이드
pip install --upgrade pip

# 개별 패키지 설치
pip install fastapi
pip install uvicorn
pip install sqlalchemy
pip install pymysql
```

### 포트 충돌
```bash
# 8000번 포트 사용 중인 프로세스 확인
lsof -i :8000

# 프로세스 종료
kill -9 [PID]
```

## 📁 프로젝트 구조

```
I-mean-ai-chat-newdev/
├── app/                    # FastAPI 애플리케이션
├── api/                    # API 라우터
├── models/                 # 데이터베이스 모델
├── services/               # 비즈니스 로직
├── utils/                  # 유틸리티 함수
├── run_complete.py         # 완전 자동 실행 스크립트
├── setup_with_password.py  # 환경변수 설정 스크립트
├── test_db_connection.py   # 데이터베이스 연결 테스트
├── start_server.py         # 서버 시작 스크립트
└── .env.dev               # 환경변수 파일 (자동 생성)
```

## 🎯 다음 단계

1. **프론트엔드 연결**: Next.js 또는 Flutter 앱과 연결
2. **API 테스트**: http://localhost:8000/docs에서 API 테스트
3. **데이터베이스 확인**: MySQL에서 테이블 생성 확인
4. **로그 확인**: logs/ 디렉토리에서 로그 파일 확인

## 📞 지원

문제가 발생하면 다음을 확인하세요:
1. MySQL 서비스가 실행 중인지 확인
2. 비밀번호가 올바른지 확인
3. 필요한 패키지가 모두 설치되었는지 확인
4. 포트 8000이 사용 가능한지 확인 