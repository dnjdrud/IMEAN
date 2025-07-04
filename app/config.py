from dotenv import load_dotenv
import os
from pydantic_settings import BaseSettings
from fastapi import WebSocket
import asyncio
from app.utils.logger import get_logger
from typing import Optional

logger = get_logger("config")

# 환경별 .env 파일 로드
def load_environment_config():
    """환경에 따른 설정 파일 로드"""
    env = os.getenv("ENV", "dev")
    env_file = f".env.{env}"
    
    if os.path.exists(env_file):
        load_dotenv(dotenv_path=env_file)
        logger.info(f"Loaded environment config from {env_file}")
    else:
        load_dotenv()  # 기본 .env 파일 로드
        logger.info("Loaded default environment config")

load_environment_config()

class Settings(BaseSettings):
    # 환경 설정
    ENV: str = "dev"
    DEBUG: bool = True
    
    # 데이터베이스 설정
    DATABASE_URL: str = "postgresql+asyncpg://postgres:password@localhost:5432/imean_chat"
    
    # Redis 설정 (선택적)
    REDIS_URL: Optional[str] = None
    REDIS_ENABLED: bool = False

    # JWT 설정
    SECRET_KEY: str = "your-secret-key-here"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    
    # 서버 설정
    HOST: str = "0.0.0.0"
    PORT: int = 8000
    
    # 이메일 설정
    SMTP_SERVER: str = "smtp.gmail.com"
    SMTP_PORT: int = 587
    SMTP_USERNAME: str = ""
    SMTP_PASSWORD: str = ""
    
    # OpenAI 설정
    OPENAI_API_KEY: str = ""
    OPENAI_MODEL: str = "gpt-3.5-turbo"
    OPENAI_MAX_TOKENS: int = 1000
    OPENAI_TEMPERATURE: float = 0.7

    # 세션 설정
    SESSION_DURATION_MINUTES: int = 30

    # 로깅 설정
    LOG_LEVEL: str = "INFO"
    LOG_FILE: str = "logs/app.log"
    
    # CORS 설정
    ALLOWED_ORIGINS: list = [
        "http://localhost:3000",
        "http://localhost:8080",
        "http://127.0.0.1:3000",
        "http://127.0.0.1:8080",
    ]
    
    # 프로덕션 환경에서는 구체적인 origin만 허용
    if ENV == "prod":
        ALLOWED_ORIGINS = [
            "https://your-production-domain.com",
            "https://www.your-production-domain.com"
        ]

    # 파일 업로드 설정
    MAX_FILE_SIZE: int = 10 * 1024 * 1024  # 10MB
    ALLOWED_FILE_TYPES: list = ["image/jpeg", "image/png", "image/gif"]
    
    # 보안 설정
    PASSWORD_MIN_LENGTH: int = 8
    PASSWORD_REQUIRE_UPPERCASE: bool = True
    PASSWORD_REQUIRE_LOWERCASE: bool = True
    PASSWORD_REQUIRE_DIGITS: bool = True
    PASSWORD_REQUIRE_SPECIAL_CHARS: bool = True
    
    # 이메일 인증 설정
    EMAIL_VERIFICATION_ENABLED: bool = True
    EMAIL_VERIFICATION_EXPIRE_HOURS: int = 24
    
    # 채팅 설정
    MAX_MESSAGE_LENGTH: int = 1000
    MESSAGE_RATE_LIMIT: int = 10  # 초당 최대 메시지 수
    
    # 감정 분석 설정
    EMOTION_ANALYSIS_ENABLED: bool = True
    MEDIATION_ENABLED: bool = True
    
    # WebSocket 설정
    WEBSOCKET_PING_INTERVAL: int = 10
    WEBSOCKET_PING_TIMEOUT: int = 5
    
    # 데이터베이스 연결 풀 설정
    DB_POOL_SIZE: int = 20
    DB_MAX_OVERFLOW: int = 30
    DB_POOL_TIMEOUT: int = 30
    DB_POOL_RECYCLE: int = 3600
    
    # 캐시 설정
    CACHE_TTL: int = 300  # 5분
    
    # 모니터링 설정
    ENABLE_METRICS: bool = False
    METRICS_PORT: int = 9090
    
    # 개발 환경 설정
    ENVIRONMENT: str = "development"
    
    # 백업 설정
    BACKUP_ENABLED: bool = False
    BACKUP_INTERVAL_HOURS: int = 24
    BACKUP_RETENTION_DAYS: int = 7
    
    # 알림 설정
    NOTIFICATION_ENABLED: bool = True
    PUSH_NOTIFICATION_ENABLED: bool = False
    
    # API 버전
    API_VERSION: str = "v1"
    
    # 헬스체크 설정
    HEALTH_CHECK_ENABLED: bool = True
    HEALTH_CHECK_INTERVAL: int = 30
    
    # 성능 설정
    ENABLE_COMPRESSION: bool = True
    ENABLE_CACHING: bool = True
    CACHE_MAX_SIZE: int = 1000
    
    # 에러 처리 설정
    SHOW_DETAILED_ERRORS: bool = False
    LOG_ERRORS_TO_FILE: bool = True
    
    # 세션 관리 설정
    SESSION_CLEANUP_INTERVAL: int = 3600  # 1시간
    MAX_INACTIVE_SESSION_HOURS: int = 24
    
    # 파일 저장 설정
    UPLOAD_DIR: str = "uploads"
    MAX_UPLOAD_FILES: int = 10
    
    # 보안 헤더 설정
    ENABLE_SECURITY_HEADERS: bool = True
    CORS_ALLOW_CREDENTIALS: bool = True
    
    # 로깅 포맷 설정
    LOG_FORMAT: str = "%(asctime)s - %(name)s - %(levelname)s - %(message)s"
    LOG_DATE_FORMAT: str = "%Y-%m-%d %H:%M:%S"
    
    # 데이터베이스 마이그레이션 설정
    AUTO_MIGRATE: bool = False
    MIGRATION_DIR: str = "migrations"
    
    # 테스트 설정
    TESTING: bool = False
    TEST_DATABASE_URL: Optional[str] = None
    
    # 프로덕션 설정
    PRODUCTION: bool = False
    SSL_ENABLED: bool = False
    SSL_CERT_FILE: Optional[str] = None
    SSL_KEY_FILE: Optional[str] = None

    class Config:
        env_file = ".env"
        case_sensitive = True
        extra = "ignore"  # 추가 환경 변수 무시

settings = Settings()

# 설정 검증 및 로깅
def validate_settings():
    """설정값 검증"""
    logger.info("Validating application settings...")
    
    # 필수 설정 검증
    if not settings.DATABASE_URL:
        logger.error("DATABASE_URL is not set")
        raise ValueError("DATABASE_URL is required")
    
    if not settings.SECRET_KEY:
        logger.error("SECRET_KEY is not set")
        raise ValueError("SECRET_KEY is required")
    
    # 보안 검증
    if settings.ENV == "prod":
        if len(settings.SECRET_KEY) < 32:
            logger.error("SECRET_KEY must be at least 32 characters long in production")
            raise ValueError("SECRET_KEY too short for production")
        
        if settings.DEBUG:
            logger.warning("DEBUG mode is enabled in production environment")
    
    if not settings.OPENAI_API_KEY:
        logger.warning("OPENAI_API_KEY is not set - AI features will be disabled")
    else:
        logger.info("OpenAI API key is configured")
    
    logger.info(f"Environment: {settings.ENV}")
    logger.info(f"Debug mode: {settings.DEBUG}")
    logger.info(f"Database URL: {settings.DATABASE_URL[:20]}...")  # 보안상 일부만 로깅
    logger.info(f"Session duration: {settings.SESSION_DURATION_MINUTES} minutes")
    logger.info(f"Allowed origins: {settings.ALLOWED_ORIGINS}")
    logger.info("Settings validation completed")

# 설정 검증 실행
try:
    validate_settings()
except Exception as e:
    logger.error(f"Settings validation failed: {e}")
    raise

logger.info(f'Database URL configured: {settings.DATABASE_URL[:20]}...')