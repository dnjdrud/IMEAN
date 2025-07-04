from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import List, Optional
from pydantic import BaseModel
from datetime import datetime

from ..database import get_db
from ..models.models import Session as DBSession, Room, User, Message, Couple
from .auth import get_current_member
from ..utils.logger import get_logger

router = APIRouter()
logger = get_logger("sessions_router")

class SessionCreate(BaseModel):
    room_id: int
    topic: str

class SessionResponse(BaseModel):
    session_id: int
    room_id: int
    user_a_id: int
    user_b_id: int
    topic: str
    start_time: datetime
    end_time: Optional[datetime]
    is_active: bool
    extension_used: bool

    class Config:
        from_attributes = True

class MessageResponse(BaseModel):
    message_id: int
    session_id: int
    room_id: int
    sender_id: Optional[int]
    is_ai_message: bool
    content: str
    timestamp: datetime

    class Config:
        from_attributes = True

@router.post("/", response_model=SessionResponse)
async def create_session(
    session: SessionCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_member)
):
    """새로운 대화 세션 생성"""
    try:
        # 채팅방 존재 및 권한 확인
        room_result = await db.execute(
            select(Room).filter(Room.room_id == session.room_id)
        )
        room = room_result.scalar_one_or_none()
        
        if not room:
            raise HTTPException(status_code=404, detail="채팅방을 찾을 수 없습니다")
        
        # 커플 관계 확인
        couple_result = await db.execute(
            select(Couple).filter(
                Couple.couple_id == room.couple_id,
                (Couple.member_a_id == current_user.member_id) | (Couple.member_b_id == current_user.member_id),
                Couple.is_active == True
            )
        )
        couple = couple_result.scalar_one_or_none()
        
        if not couple:
            raise HTTPException(status_code=403, detail="채팅방에 접근할 권한이 없습니다")
        
        # 기존 활성 세션 확인
        existing_session_result = await db.execute(
            select(DBSession).filter(
                DBSession.room_id == session.room_id,
                DBSession.is_active == True
            )
        )
        existing_session = existing_session_result.scalar_one_or_none()
        
        if existing_session:
            raise HTTPException(status_code=400, detail="이미 진행 중인 세션이 있습니다")
        
        # 새 세션 생성
        new_session = DBSession(
            room_id=session.room_id,
            user_a_id=couple.member_a_id,
            user_b_id=couple.member_b_id,
            topic=session.topic,
            start_time=datetime.utcnow(),
            is_active=True,
            extension_used=False
        )
        
        db.add(new_session)
        await db.commit()
        await db.refresh(new_session)
        
        logger.info(f"새 세션 생성: session_id={new_session.session_id}, room_id={session.room_id}")
        
        return SessionResponse.from_orm(new_session)
        
    except HTTPException:
        raise
    except Exception as e:
        await db.rollback()
        logger.error(f"세션 생성 중 오류: {e}")
        raise HTTPException(status_code=500, detail=f"세션 생성 중 오류가 발생했습니다: {str(e)}")

@router.get("/", response_model=List[SessionResponse])
async def get_sessions(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_member)
):
    """사용자의 세션 목록 조회"""
    try:
        # 사용자가 속한 커플의 세션들 조회
        sessions_result = await db.execute(
            select(DBSession)
            .join(Room, DBSession.room_id == Room.room_id)
            .join(Couple, Room.couple_id == Couple.couple_id)
            .filter(
                (Couple.member_a_id == current_user.member_id) | (Couple.member_b_id == current_user.member_id),
                Couple.is_active == True
            )
            .order_by(DBSession.start_time.desc())
        )
        sessions = sessions_result.scalars().all()
        
        return [SessionResponse.from_orm(session) for session in sessions]
        
    except Exception as e:
        logger.error(f"세션 목록 조회 중 오류: {e}")
        raise HTTPException(status_code=500, detail=f"세션 목록 조회 중 오류가 발생했습니다: {str(e)}")

@router.get("/{session_id}", response_model=SessionResponse)
async def get_session(
    session_id: int,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_member)
):
    """특정 세션 정보 조회"""
    try:
        session_result = await db.execute(
            select(DBSession)
            .join(Room, DBSession.room_id == Room.room_id)
            .join(Couple, Room.couple_id == Couple.couple_id)
            .filter(
                DBSession.session_id == session_id,
                (Couple.member_a_id == current_user.member_id) | (Couple.member_b_id == current_user.member_id),
                Couple.is_active == True
            )
        )
        session = session_result.scalar_one_or_none()
        
        if not session:
            raise HTTPException(status_code=404, detail="세션을 찾을 수 없습니다")
        
        return SessionResponse.from_orm(session)
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"세션 조회 중 오류: {e}")
        raise HTTPException(status_code=500, detail=f"세션 조회 중 오류가 발생했습니다: {str(e)}")

@router.get("/{session_id}/messages", response_model=List[MessageResponse])
async def get_session_messages(
    session_id: int,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_member)
):
    """세션의 메시지 목록 조회"""
    try:
        # 세션 권한 확인
        session_result = await db.execute(
            select(DBSession)
            .join(Room, DBSession.room_id == Room.room_id)
            .join(Couple, Room.couple_id == Couple.couple_id)
            .filter(
                DBSession.session_id == session_id,
                (Couple.member_a_id == current_user.member_id) | (Couple.member_b_id == current_user.member_id),
                Couple.is_active == True
            )
        )
        session = session_result.scalar_one_or_none()
        
        if not session:
            raise HTTPException(status_code=404, detail="세션을 찾을 수 없습니다")
        
        # 메시지 조회
        messages_result = await db.execute(
            select(Message)
            .filter(Message.session_id == session_id)
            .order_by(Message.timestamp)
        )
        messages = messages_result.scalars().all()
        
        return [MessageResponse.from_orm(message) for message in messages]
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"세션 메시지 조회 중 오류: {e}")
        raise HTTPException(status_code=500, detail=f"세션 메시지 조회 중 오류가 발생했습니다: {str(e)}")

@router.put("/{session_id}/end", response_model=SessionResponse)
async def end_session(
    session_id: int,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_member)
):
    """세션 종료"""
    try:
        # 세션 권한 확인
        session_result = await db.execute(
            select(DBSession)
            .join(Room, DBSession.room_id == Room.room_id)
            .join(Couple, Room.couple_id == Couple.couple_id)
            .filter(
                DBSession.session_id == session_id,
                (Couple.member_a_id == current_user.member_id) | (Couple.member_b_id == current_user.member_id),
                Couple.is_active == True
            )
        )
        session = session_result.scalar_one_or_none()
        
        if not session:
            raise HTTPException(status_code=404, detail="세션을 찾을 수 없습니다")
        
        if not session.is_active:
            raise HTTPException(status_code=400, detail="이미 종료된 세션입니다")
        
        # 세션 종료
        session.is_active = False
        session.end_time = datetime.utcnow()
        
        await db.commit()
        await db.refresh(session)
        
        logger.info(f"세션 종료: session_id={session_id}")
        
        return SessionResponse.from_orm(session)
        
    except HTTPException:
        raise
    except Exception as e:
        await db.rollback()
        logger.error(f"세션 종료 중 오류: {e}")
        raise HTTPException(status_code=500, detail=f"세션 종료 중 오류가 발생했습니다: {str(e)}")

@router.put("/{session_id}/extend", response_model=SessionResponse)
async def extend_session(
    session_id: int,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_member)
):
    """세션 연장"""
    try:
        # 세션 권한 확인
        session_result = await db.execute(
            select(DBSession)
            .join(Room, DBSession.room_id == Room.room_id)
            .join(Couple, Room.couple_id == Couple.couple_id)
            .filter(
                DBSession.session_id == session_id,
                (Couple.member_a_id == current_user.member_id) | (Couple.member_b_id == current_user.member_id),
                Couple.is_active == True
            )
        )
        session = session_result.scalar_one_or_none()
        
        if not session:
            raise HTTPException(status_code=404, detail="세션을 찾을 수 없습니다")
        
        if not session.is_active:
            raise HTTPException(status_code=400, detail="종료된 세션은 연장할 수 없습니다")
        
        # 세션 연장
        session.extension_used = True
        
        await db.commit()
        await db.refresh(session)
        
        logger.info(f"세션 연장: session_id={session_id}")
        
        return SessionResponse.from_orm(session)
        
    except HTTPException:
        raise
    except Exception as e:
        await db.rollback()
        logger.error(f"세션 연장 중 오류: {e}")
        raise HTTPException(status_code=500, detail=f"세션 연장 중 오류가 발생했습니다: {str(e)}")

@router.post("/{session_id}/respond")
async def respond_to_session_question(
    session_id: int,
    response_data: dict,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_member)
):
    """세션 질문에 대한 응답"""
    try:
        response_value = response_data.get("response_value")
        if not response_value:
            raise HTTPException(status_code=400, detail="응답 값이 필요합니다")
        
        # 세션 권한 확인
        session_result = await db.execute(
            select(DBSession)
            .join(Room, DBSession.room_id == Room.room_id)
            .join(Couple, Room.couple_id == Couple.couple_id)
            .filter(
                DBSession.session_id == session_id,
                (Couple.member_a_id == current_user.member_id) | (Couple.member_b_id == current_user.member_id),
                Couple.is_active == True
            )
        )
        session = session_result.scalar_one_or_none()
        
        if not session:
            raise HTTPException(status_code=404, detail="세션을 찾을 수 없습니다")
        
        if not session.is_active:
            raise HTTPException(status_code=400, detail="종료된 세션에는 응답할 수 없습니다")
        
        # 응답 처리 로직 (실제로는 WebSocket을 통해 처리됨)
        logger.info(f"세션 응답: session_id={session_id}, user_id={current_user.member_id}, response={response_value}")
        
        return {
            "success": True,
            "message": "응답이 기록되었습니다",
            "data": {
                "session_id": session_id,
                "user_id": current_user.member_id,
                "response": response_value
            }
        }
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"세션 응답 처리 중 오류: {e}")
        raise HTTPException(status_code=500, detail=f"세션 응답 처리 중 오류가 발생했습니다: {str(e)}") 