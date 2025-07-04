#!/usr/bin/env python3
"""
IMEAN AI Chat 서버 시작 스크립트 (비밀번호 포함)
"""

import os
import sys
import uvicorn
from pathlib import Path
import subprocess
import time

# 프로젝트 루트를 Python 경로에 추가
project_root = Path(__file__).parent
sys.path.insert(0, str(project_root))

def setup_environment():
    """환경변수 설정 (비밀번호 포함)"""
    print("🔧 환경변수 설정 중...")
    
    # 데이터베이스 설정 (비밀번호 직접 포함)
    os.environ['DB_URL'] = 'mysql+pymysql://root:1q2w3e4r@localhost:3306/IMEAN'
    
    # 기타 환경변수 설정
    os.environ['REDIS_URL'] = 'redis://localhost:6379'
    os.environ['JWT_SECRET_KEY'] = 'imean_jwt_secret_key_2024_development_environment'
    os.environ['OPENAI_API_KEY'] = ''
    os.environ['SESSION_DURATION_MINUTES'] = '1'
    os.environ['LOG_LEVEL'] = 'INFO'
    os.environ['LOG_DIR'] = 'logs'
    os.environ['ENV'] = 'dev'
    
    print("✅ 환경변수 설정 완료")

def check_dependencies():
    """필요한 패키지 설치 확인"""
    print("📦 의존성 패키지 확인 중...")
    
    required_packages = [
        ('fastapi', 'fastapi'),
        ('uvicorn', 'uvicorn'),
        ('sqlalchemy', 'sqlalchemy'),
        ('pymysql', 'pymysql'),
        ('python-multipart', 'multipart'),
        ('python-jose', 'jose'),
        ('passlib', 'passlib'),
        ('websockets', 'websockets')
    ]
    
    missing_packages = []
    
    for package_name, import_name in required_packages:
        try:
            __import__(import_name)
        except ImportError:
            missing_packages.append(package_name)
    
    if missing_packages:
        print(f"❌ 다음 패키지가 설치되지 않았습니다: {', '.join(missing_packages)}")
        print("다음 명령어로 설치하세요:")
        print(f"pip install {' '.join(missing_packages)}")
        return False
    
    print("✅ 모든 의존성 패키지가 설치되어 있습니다")
    return True

def check_mysql_service():
    """MySQL 서비스 상태 확인"""
    print("🗄️  MySQL 서비스 상태 확인 중...")
    
    try:
        result = subprocess.run(['brew', 'services', 'list'], 
                              capture_output=True, text=True)
        
        if 'mysql' in result.stdout:
            if 'started' in result.stdout:
                print("✅ MySQL 서비스가 실행 중입니다")
                return True
            else:
                print("⚠️  MySQL 서비스가 중지되어 있습니다")
                print("   다음 명령으로 MySQL을 시작하세요:")
                print("   brew services start mysql")
                return False
        else:
            print("⚠️  MySQL이 설치되어 있지 않습니다")
            print("   다음 명령으로 MySQL을 설치하세요:")
            print("   brew install mysql")
            return False
            
    except Exception as e:
        print(f"⚠️  MySQL 서비스 확인 중 오류: {e}")
        return False

def test_database_connection():
    """데이터베이스 연결 테스트"""
    print("🔍 데이터베이스 연결 테스트 중...")
    
    try:
        import pymysql
        
        # 데이터베이스 연결 테스트
        connection = pymysql.connect(
            host='localhost',
            port=3306,
            user='root',
            password='1q2w3e4r',  # 실제 비밀번호로 변경하세요
            database='IMEAN',
            charset='utf8mb4'
        )
        
        connection.close()
        print("✅ 데이터베이스 연결 성공")
        return True
        
    except Exception as e:
        print(f"❌ 데이터베이스 연결 실패: {e}")
        print("   다음을 확인해주세요:")
        print("   1. MySQL 서비스가 실행 중인지 확인")
        print("   2. IMEAN 데이터베이스가 존재하는지 확인")
        print("   3. 비밀번호가 올바른지 확인")
        return False

def create_logs_directory():
    """로그 디렉토리 생성"""
    logs_dir = project_root / 'logs'
    logs_dir.mkdir(exist_ok=True)
    print("✅ 로그 디렉토리 확인")

def start_server():
    """서버 시작"""
    print("🚀 IMEAN AI Chat 서버 시작 중...")
    print("=" * 50)
    
    # 환경변수 설정
    setup_environment()
    
    # 의존성 확인
    if not check_dependencies():
        return
    
    # MySQL 서비스 확인
    if not check_mysql_service():
        return
    
    # 데이터베이스 연결 테스트
    if not test_database_connection():
        return
    
    # 로그 디렉토리 생성
    create_logs_directory()
    
    print("\n🎉 모든 준비가 완료되었습니다!")
    print("서버를 시작합니다...")
    print("=" * 50)
    
    # 서버 시작
    try:
        uvicorn.run(
            "app.main:app",
            host="0.0.0.0",
            port=8000,
            reload=True,
            log_level="info"
        )
    except KeyboardInterrupt:
        print("\n👋 서버가 종료되었습니다")
    except Exception as e:
        print(f"\n❌ 서버 시작 중 오류가 발생했습니다: {e}")

def main():
    """메인 함수"""
    print("🗄️  IMEAN AI Chat 서버")
    print("=" * 50)
    
    start_server()

if __name__ == "__main__":
    main() 