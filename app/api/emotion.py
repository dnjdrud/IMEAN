from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Optional, List
from pydantic import BaseModel
from datetime import datetime
import json

from ..database import get_db
from app.models.models import Message
from ..utils.filters import EMOTION_KEYWORDS, BAD_WORDS, detect_emotion_keyword, detect_bad_word
from ..utils.logger import get_logger

router = APIRouter()
logger = get_logger("emotion_api")

class EmotionAnalysisRequest(BaseModel):
    message: str
    room_id: int
    user_id: str

class EmotionAnalysisResponse(BaseModel):
    emotion: Optional[str]
    bad_words: List[str]
    needs_mediation: bool

@router.post("/analyze", response_model=EmotionAnalysisResponse)
async def analyze_emotion(
    request: EmotionAnalysisRequest,
    db: AsyncSession = Depends(get_db)
):
    """메시지의 감정과 부정적 표현을 분석"""
    try:
        # 감정 키워드 감지
        emotion = detect_emotion_keyword(request.message)
        
        # 부정적 표현 감지
        bad_words = []
        for bad_word in BAD_WORDS:
            if bad_word.lower() in request.message.lower():
                bad_words.append(bad_word)
        
        # 중재 필요 여부 판단
        needs_mediation = len(bad_words) > 0
        
        # 분석 결과를 데이터베이스에 저장 (선택사항)
        analysis_message = Message(
            room_id=request.room_id,
            sender_id=int(request.user_id),  # user_id를 int로 변환
            session_id=1,  # 임시 session_id, 실제로는 적절한 session_id를 사용해야 함
            content=request.message,
            timestamp=datetime.utcnow(),
            emotion_analysis=emotion,
            bad_words=json.dumps(bad_words) if bad_words else None
        )
        db.add(analysis_message)
        await db.commit()
        
        return EmotionAnalysisResponse(
            emotion=emotion,
            bad_words=bad_words,
            needs_mediation=needs_mediation
        )
        
    except Exception as e:
        logger.error(f"감정 분석 중 오류 발생: {e}")
        await db.rollback()
        raise HTTPException(status_code=500, detail="감정 분석 중 오류가 발생했습니다.")

@router.get("/keywords")
async def get_emotion_keywords():
    """감정 키워드 목록 반환"""
    return {"emotion_keywords": EMOTION_KEYWORDS}

@router.get("/bad-words")
async def get_bad_words():
    """부정적 표현 목록 반환"""
    return {"bad_words": BAD_WORDS}

@router.get("/emotions/{room_id}")
async def get_recent_emotions(
    room_id: int,
    db: AsyncSession = Depends(get_db)
) -> List[dict]:
    """최근 감정 메시지 로그를 데이터베이스에서 조회"""
    try:
        result = await db.execute(
            select(Message).filter(
                Message.room_id == room_id,
                Message.emotion_analysis.isnot(None)
            ).order_by(Message.timestamp.desc()).limit(50)
        )
        messages = result.scalars().all()
        
        return [
            {
                "message_id": msg.message_id,
                "content": msg.content,
                "emotion": msg.emotion_analysis,
                "bad_words": json.loads(msg.bad_words) if msg.bad_words else [],
                "timestamp": msg.timestamp.isoformat()
            }
            for msg in messages
        ]
    except Exception as e:
        logger.error(f"감정 로그 조회 중 오류 발생: {e}")
        raise HTTPException(status_code=500, detail="감정 로그 조회 중 오류가 발생했습니다.")

@router.get("/stats/{room_id}")
async def get_emotion_stats(
    room_id: int,
    db: AsyncSession = Depends(get_db)
) -> dict:
    """감정 통계 생성"""
    try:
        result = await db.execute(
            select(Message).filter(
                Message.room_id == room_id,
                Message.emotion_analysis.isnot(None)
            )
        )
        messages = result.scalars().all()
        
        emotion_stats = {}
        bad_word_count = 0
        
        for message in messages:
            if message.emotion_analysis:
                emotion_stats[message.emotion_analysis] = emotion_stats.get(message.emotion_analysis, 0) + 1
            
            if message.bad_words:
                bad_word_count += 1
        
        return {
            "room_id": room_id,
            "emotion_stats": emotion_stats,
            "bad_word_count": bad_word_count,
            "total_analyzed_messages": len(messages),
        }
        
    except Exception as e:
        logger.error(f"감정 통계 생성 중 오류 발생: {e}")
        raise HTTPException(status_code=500, detail="감정 통계 생성 중 오류가 발생했습니다.")