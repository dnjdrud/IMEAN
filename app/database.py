from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import QueuePool
from .config import settings
from .models.base import Base
from sqlalchemy import text
import logging

# 로거 설정
logger = logging.getLogger(__name__)

# 데이터베이스 엔진 최적화 설정
engine = create_async_engine(
    settings.DATABASE_URL,
    echo=False,  # 프로덕션에서는 False로 설정
    future=True,
    pool_pre_ping=True,
    pool_recycle=3600,  # 1시간마다 연결 재생성
    pool_size=20,  # 연결 풀 크기
    max_overflow=30,  # 최대 오버플로우 연결 수
    pool_timeout=30,  # 연결 대기 시간
    poolclass=QueuePool,  # 큐 기반 연결 풀
    # 쿼리 최적화 설정
    isolation_level="READ_COMMITTED",  # 격리 수준
    # 연결 타임아웃 설정
    connect_args={
        "connect_timeout": 10,
        "read_timeout": 30,
        "write_timeout": 30,
    }
)

# 세션 팩토리 최적화
AsyncSessionLocal = sessionmaker(
    engine,
    class_=AsyncSession,
    expire_on_commit=False,  # 커밋 후 객체 만료 방지
    autocommit=False,
    autoflush=False,
)

async def get_db():
    """데이터베이스 세션 의존성"""
    async with AsyncSessionLocal() as session:
        try:
            yield session
            await session.commit()
        except Exception as e:
            logger.error(f"Database session error: {e}")
            await session.rollback()
            raise
        finally:
            await session.close()

# ✅ 컬럼 존재 여부 확인 함수
async def column_exists(conn, table_name: str, column_name: str) -> bool:
    """테이블에 특정 컬럼이 존재하는지 확인"""
    try:
        # 현재 데이터베이스명을 동적으로 가져오기
        db_result = await conn.execute(text("SELECT DATABASE()"))
        current_db = db_result.scalar_one()
        
        result = await conn.execute(text("""
            SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
            WHERE TABLE_SCHEMA = :schema_name
              AND TABLE_NAME = :table_name
              AND COLUMN_NAME = :column_name
        """), {"schema_name": current_db, "table_name": table_name, "column_name": column_name})
        return result.scalar_one() > 0
    except Exception as e:
        logger.error(f"Error checking column existence: {e}")
        return False

# ✅ 데이터베이스 초기화 함수
async def init_db():
    """데이터베이스 초기화 및 스키마 업데이트"""
    try:
        async with engine.begin() as conn:
            # 테이블 생성
            await conn.run_sync(Base.metadata.create_all)
            logger.info("Database tables created successfully")

            # rooms 테이블 컬럼들 추가
            if not await column_exists(conn, "rooms", "is_active"):
                await conn.execute(text("""
                    ALTER TABLE rooms ADD COLUMN is_active BOOLEAN DEFAULT TRUE
                """))
                logger.info("Added is_active column to rooms table")

            if not await column_exists(conn, "rooms", "created_at"):
                await conn.execute(text("""
                    ALTER TABLE rooms ADD COLUMN created_at DATETIME DEFAULT CURRENT_TIMESTAMP
                """))
                logger.info("Added created_at column to rooms table")

            if not await column_exists(conn, "rooms", "updated_at"):
                await conn.execute(text("""
                    ALTER TABLE rooms ADD COLUMN updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
                """))
                logger.info("Added updated_at column to rooms table")

            # sessions 테이블 컬럼 추가
            if not await column_exists(conn, "sessions", "extension_used"):
                await conn.execute(text("""
                    ALTER TABLE sessions ADD COLUMN extension_used BOOLEAN DEFAULT FALSE
                """))
                logger.info("Added extension_used column to sessions table")

            # members 테이블 컬럼 추가
            if not await column_exists(conn, "members", "is_email_verified"):
                await conn.execute(text("""
                    ALTER TABLE members ADD COLUMN is_email_verified BOOLEAN DEFAULT FALSE
                """))
                logger.info("Added is_email_verified column to members table")

            if not await column_exists(conn, "members", "email_verification_token"):
                await conn.execute(text("""
                    ALTER TABLE members ADD COLUMN email_verification_token VARCHAR(255)
                """))
                logger.info("Added email_verification_token column to members table")

            if not await column_exists(conn, "members", "email_verified_at"):
                await conn.execute(text("""
                    ALTER TABLE members ADD COLUMN email_verified_at DATETIME
                """))
                logger.info("Added email_verified_at column to members table")

            # 인덱스 추가 (성능 최적화)
            await _create_indexes(conn)
            
        logger.info("Database initialization completed successfully")
    except Exception as e:
        logger.error(f"Database initialization failed: {e}")
        raise

async def _create_indexes(conn):
    """성능 최적화를 위한 인덱스 생성"""
    try:
        # rooms 테이블 인덱스
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_rooms_couple_id ON rooms(couple_id)
        """))
        
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_rooms_is_active ON rooms(is_active)
        """))
        
        # sessions 테이블 인덱스
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_sessions_room_id ON sessions(room_id)
        """))
        
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_sessions_status ON sessions(is_active)
        """))
        
        # chat_logs 테이블 인덱스
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_chat_logs_session_id ON chat_logs(session_id)
        """))
        
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_chat_logs_timestamp ON chat_logs(timestamp)
        """))
        
        # members 테이블 인덱스
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_members_email ON members(member_email)
        """))
        
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_members_code ON members(member_code)
        """))
        
        # couples 테이블 인덱스
        await conn.execute(text("""
            CREATE INDEX IF NOT EXISTS idx_couples_code ON couples(couple_code)
        """))
        
        logger.info("Database indexes created successfully")
    except Exception as e:
        logger.warning(f"Failed to create some indexes: {e}")

async def check_db_connection():
    """데이터베이스 연결 상태 확인"""
    try:
        async with engine.begin() as conn:
            result = await conn.execute(text("SELECT 1"))
            result.scalar_one()
        return True
    except Exception as e:
        logger.error(f"Database connection check failed: {e}")
        return False

async def get_db_stats():
    """데이터베이스 통계 정보 반환"""
    try:
        async with engine.begin() as conn:
            # 연결 풀 상태
            pool_stats = {
                "pool_size": engine.pool.size(),
                "checked_in": engine.pool.checkedin(),
                "checked_out": engine.pool.checkedout(),
                "overflow": engine.pool.overflow(),
            }
            
            # 테이블별 레코드 수
            tables = ["rooms", "sessions", "chat_logs", "members", "couples"]
            table_stats = {}
            
            for table in tables:
                try:
                    result = await conn.execute(text(f"SELECT COUNT(*) FROM {table}"))
                    count = result.scalar_one()
                    table_stats[table] = count
                except Exception as e:
                    logger.warning(f"Failed to get count for table {table}: {e}")
                    table_stats[table] = 0
            
            return {
                "pool_stats": pool_stats,
                "table_stats": table_stats,
                "status": "healthy"
            }
    except Exception as e:
        logger.error(f"Failed to get database stats: {e}")
        return {"status": "error", "message": str(e)}
