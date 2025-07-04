#!/usr/bin/env python3
"""
IMEAN 데이터베이스 연결 테스트 스크립트 (비밀번호 포함)
"""

import sys
import os
from pathlib import Path

# 프로젝트 루트를 Python 경로에 추가
project_root = Path(__file__).parent
sys.path.insert(0, str(project_root))

try:
    import pymysql
    from sqlalchemy import create_engine, text
    from sqlalchemy.exc import SQLAlchemyError
except ImportError as e:
    print(f"❌ 필요한 패키지가 설치되지 않았습니다: {e}")
    print("다음 명령어로 설치하세요:")
    print("pip install pymysql sqlalchemy")
    sys.exit(1)

def test_mysql_connection():
    """MySQL 직접 연결 테스트"""
    print("🔍 MySQL 직접 연결 테스트")
    print("=" * 40)
    
    # 데이터베이스 설정 (비밀번호 직접 포함)
    host = "localhost"
    port = 3306
    user = "root"
    password = "1q2w3e4r"  # 실제 비밀번호로 변경하세요
    database = "IMEAN"
    
    try:
        # MySQL 직접 연결
        connection = pymysql.connect(
            host=host,
            port=port,
            user=user,
            password=password,
            database=database,
            charset='utf8mb4'
        )
        
        print(f"✅ MySQL 연결 성공!")
        print(f"   - 호스트: {host}:{port}")
        print(f"   - 데이터베이스: {database}")
        print(f"   - 사용자: {user}")
        
        # 데이터베이스 정보 확인
        with connection.cursor() as cursor:
            cursor.execute("SELECT VERSION()")
            version = cursor.fetchone()
            print(f"   - MySQL 버전: {version[0]}")
            
            # 테이블 목록 확인
            cursor.execute("SHOW TABLES")
            tables = cursor.fetchall()
            if tables:
                print(f"   - 테이블 개수: {len(tables)}")
                print("   - 테이블 목록:")
                for table in tables:
                    print(f"     • {table[0]}")
            else:
                print("   - 테이블이 없습니다.")
        
        connection.close()
        return True
        
    except pymysql.Error as e:
        print(f"❌ MySQL 연결 실패: {e}")
        return False

def test_sqlalchemy_connection():
    """SQLAlchemy 연결 테스트"""
    print("\n🔍 SQLAlchemy 연결 테스트")
    print("=" * 40)
    
    # 데이터베이스 URL (비밀번호 직접 포함)
    db_url = "mysql+pymysql://root:1q2w3e4r@localhost:3306/IMEAN"
    
    try:
        # SQLAlchemy 엔진 생성
        engine = create_engine(db_url, echo=False)
        
        # 연결 테스트
        with engine.connect() as connection:
            result = connection.execute(text("SELECT 1"))
            print("✅ SQLAlchemy 연결 성공!")
            
            # 데이터베이스 정보 확인
            result = connection.execute(text("SELECT DATABASE()"))
            current_db = result.fetchone()[0]
            print(f"   - 현재 데이터베이스: {current_db}")
            
            # 테이블 목록 확인
            result = connection.execute(text("SHOW TABLES"))
            tables = result.fetchall()
            if tables:
                print(f"   - 테이블 개수: {len(tables)}")
                print("   - 테이블 목록:")
                for table in tables:
                    print(f"     • {table[0]}")
            else:
                print("   - 테이블이 없습니다.")
        
        return True
        
    except SQLAlchemyError as e:
        print(f"❌ SQLAlchemy 연결 실패: {e}")
        return False

def test_app_config():
    """앱 설정 테스트"""
    print("\n🔍 앱 설정 테스트")
    print("=" * 40)
    
    try:
        from app.config import settings
        
        print("✅ 앱 설정 로드 성공!")
        print(f"   - 데이터베이스 URL: {settings.db_url}")
        print(f"   - JWT 시크릿 키: {settings.jwt_secret_key[:10]}...")
        print(f"   - 세션 지속시간: {settings.session_duration_minutes}분")
        print(f"   - 환경: {settings.env}")
        
        return True
        
    except Exception as e:
        print(f"❌ 앱 설정 로드 실패: {e}")
        return False

def main():
    """메인 함수"""
    print("🗄️  IMEAN 데이터베이스 연결 테스트")
    print("=" * 50)
    
    # MySQL 직접 연결 테스트
    mysql_success = test_mysql_connection()
    
    # SQLAlchemy 연결 테스트
    sqlalchemy_success = test_sqlalchemy_connection()
    
    # 앱 설정 테스트
    app_config_success = test_app_config()
    
    # 결과 요약
    print("\n📊 테스트 결과 요약")
    print("=" * 40)
    print(f"MySQL 직접 연결: {'✅ 성공' if mysql_success else '❌ 실패'}")
    print(f"SQLAlchemy 연결: {'✅ 성공' if sqlalchemy_success else '❌ 실패'}")
    print(f"앱 설정 로드: {'✅ 성공' if app_config_success else '❌ 실패'}")
    
    if all([mysql_success, sqlalchemy_success, app_config_success]):
        print("\n🎉 모든 테스트가 성공했습니다!")
        print("서버를 실행할 준비가 되었습니다:")
        print("python start_server.py")
    else:
        print("\n⚠️  일부 테스트가 실패했습니다.")
        print("다음을 확인해주세요:")
        print("1. MySQL 서비스가 실행 중인지 확인")
        print("2. IMEAN 데이터베이스가 존재하는지 확인")
        print("3. 비밀번호가 올바른지 확인")
        print("4. 환경변수 파일이 생성되었는지 확인")

if __name__ == "__main__":
    main() 