from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from contextlib import asynccontextmanager
from .routers import websocket as websocket_router
from .routers import auth as auth_router
from .routers import rooms as rooms_router
from .api import sessions as sessions_api
from .api import emotion as emotion_api
from .api import chat as chat_api
from openai import AsyncOpenAI
from .services.gpt_service import GPTService
from typing import Optional
from .connection_manager import ConnectionManager
from .session import SessionManager
from .database import engine, Base
from .config import settings
from .utils.logger import get_logger

logger = get_logger("main")

@asynccontextmanager
async def lifespan(app: FastAPI):
    # 시작 시 실행
    logger.info("Starting I-Mean AI Chat application...")
    
    # 데이터베이스 테이블 생성
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    
    # 서비스 초기화
    app.state.gpt_service = GPTService()
    app.state.connection_manager = ConnectionManager()
    app.state.session_manager = SessionManager()
    
    logger.info("Application startup completed")
    
    yield
    
    # 종료 시 실행
    logger.info("Shutting down I-Mean AI Chat application...")
    
    # 연결 정리
    if hasattr(app.state, 'connection_manager'):
        app.state.connection_manager.disconnect_all()
    
    logger.info("Application shutdown completed")

app = FastAPI(
    title="I-Mean AI Chat API",
    description="AI-powered couple counseling chat application",
    version="1.0.0",
    lifespan=lifespan
)

# CORS 설정
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 라우터 등록 - API 명세에 맞게 수정
app.include_router(auth_router.router, tags=["Authentication"])
app.include_router(rooms_router.router, prefix="/rooms", tags=["Rooms"])
app.include_router(sessions_api.router, prefix="/sessions", tags=["Sessions"])
app.include_router(emotion_api.router, prefix="/emotion", tags=["Emotion"])
app.include_router(chat_api.router, prefix="/chat", tags=["Chat"])
app.include_router(websocket_router.router, tags=["WebSocket"])

# 정적 파일 서빙
app.mount("/static", StaticFiles(directory="static"), name="static")

@app.get("/")
async def root():
    return {"message": "I-Mean AI Chat API is running"}

@app.get("/health")
async def health_check():
    return {"status": "healthy", "timestamp": "2024-01-01T00:00:00Z"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(
        "main:app",
        host=settings.HOST,
        port=settings.PORT,
        reload=settings.DEBUG
    )