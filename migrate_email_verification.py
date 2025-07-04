#!/usr/bin/env python3
"""
이메일 인증 기능을 위한 데이터베이스 마이그레이션 스크립트
"""

import asyncio
import sys
import os
from sqlalchemy import text
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker

# 프로젝트 루트 디렉토리를 Python 경로에 추가
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from app.config import settings
from app.utils.logger import get_logger

logger = get_logger("migration")

async def migrate_email_verification():
    """이메일 인증 필드를 member 테이블에 추가"""
    
    # 데이터베이스 연결
    engine = create_async_engine(settings.DATABASE_URL)
    async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    
    try:
        async with async_session() as session:
            logger.info("이메일 인증 마이그레이션을 시작합니다...")
            
            # member 테이블에 이메일 인증 필드 추가
            migration_queries = [
                # is_email_verified 필드 추가
                """
                ALTER TABLE member 
                ADD COLUMN is_email_verified BOOLEAN DEFAULT FALSE
                """,
                
                # email_verification_token 필드 추가
                """
                ALTER TABLE member 
                ADD COLUMN email_verification_token VARCHAR(255) NULL
                """,
                
                # email_verified_at 필드 추가
                """
                ALTER TABLE member 
                ADD COLUMN email_verified_at DATETIME NULL
                """
            ]
            
            for i, query in enumerate(migration_queries, 1):
                try:
                    logger.info(f"마이그레이션 {i}/3 실행 중...")
                    await session.execute(text(query))
                    await session.commit()
                    logger.info(f"마이그레이션 {i}/3 완료")
                except Exception as e:
                    # 이미 필드가 존재하는 경우 무시
                    if "Duplicate column name" in str(e) or "already exists" in str(e).lower():
                        logger.warning(f"마이그레이션 {i}/3 스킵 (필드가 이미 존재함): {e}")
                        continue
                    else:
                        logger.error(f"마이그레이션 {i}/3 실패: {e}")
                        raise
            
            # 기존 회원들의 이메일 인증 상태 확인
            result = await session.execute(text("SELECT COUNT(*) as count FROM member"))
            total_members = result.scalar()
            
            logger.info(f"마이그레이션 완료! 총 {total_members}명의 회원이 있습니다.")
            
    except Exception as e:
        logger.error(f"마이그레이션 중 오류 발생: {e}")
        raise
    finally:
        await engine.dispose()

async def rollback_email_verification():
    """이메일 인증 필드 롤백 (필요시)"""
    
    engine = create_async_engine(settings.DATABASE_URL)
    async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    
    try:
        async with async_session() as session:
            logger.info("이메일 인증 마이그레이션 롤백을 시작합니다...")
            
            rollback_queries = [
                "ALTER TABLE member DROP COLUMN IF EXISTS email_verified_at",
                "ALTER TABLE member DROP COLUMN IF EXISTS email_verification_token", 
                "ALTER TABLE member DROP COLUMN IF EXISTS is_email_verified"
            ]
            
            for i, query in enumerate(rollback_queries, 1):
                try:
                    logger.info(f"롤백 {i}/3 실행 중...")
                    await session.execute(text(query))
                    await session.commit()
                    logger.info(f"롤백 {i}/3 완료")
                except Exception as e:
                    logger.warning(f"롤백 {i}/3 스킵: {e}")
                    continue
            
            logger.info("롤백 완료!")
            
    except Exception as e:
        logger.error(f"롤백 중 오류 발생: {e}")
        raise
    finally:
        await engine.dispose()

if __name__ == "__main__":
    import argparse
    
    parser = argparse.ArgumentParser(description="이메일 인증 마이그레이션")
    parser.add_argument("--rollback", action="store_true", help="마이그레이션 롤백")
    
    args = parser.parse_args()
    
    if args.rollback:
        print("⚠️  롤백을 실행합니다. 이 작업은 되돌릴 수 없습니다!")
        confirm = input("정말로 롤백하시겠습니까? (yes/no): ")
        if confirm.lower() == "yes":
            asyncio.run(rollback_email_verification())
        else:
            print("롤백이 취소되었습니다.")
    else:
        print("🚀 이메일 인증 마이그레이션을 시작합니다...")
        asyncio.run(migrate_email_verification())
        print("✅ 마이그레이션이 완료되었습니다!") 