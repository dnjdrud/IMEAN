from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from pydantic import BaseModel
from datetime import datetime

from ..database import get_db
from ..models.models import Room

router = APIRouter()

class CreateRoomRequest(BaseModel):
    room_name: str
    couple_id: int
    user_id: int

    class Config:
        json_schema_extra = {
            "example": {
                "room_name": "테스트 채팅방",
                "couple_id": 1,
                "user_id": 123
            }
        }

class RoomResponse(BaseModel):
    room_id: int
    room_name: str
    couple_id: int
    created_at: datetime
    is_active: bool

    class Config:
        from_attributes = True

@router.post("/", response_model=RoomResponse)
async def create_room(
    request: CreateRoomRequest,
    db: AsyncSession = Depends(get_db)
):
    """채팅방 생성"""
    try:
        # 기존 활성 방 확인
        result = await db.execute(
            select(Room).filter(
                Room.couple_id == request.couple_id,
                Room.is_active == True
            )
        )
        existing_room = result.scalars().first()
        
        if existing_room:
            raise HTTPException(status_code=400, detail="이미 활성화된 채팅방이 있습니다.")
        
        # 새 방 생성
        new_room = Room(
            room_name=request.room_name,
            couple_id=request.couple_id,
            created_by=request.user_id,
            is_active=True
        )
        
        db.add(new_room)
        await db.commit()
        await db.refresh(new_room)
        
        return RoomResponse.from_orm(new_room)
        
    except HTTPException:
        raise
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"채팅방 생성 중 오류가 발생했습니다: {str(e)}")

@router.get("/{room_id}", response_model=RoomResponse)
async def get_room(
    room_id: int,
    db: AsyncSession = Depends(get_db)
):
    """채팅방 정보 조회"""
    try:
        result = await db.execute(
            select(Room).filter(Room.room_id == room_id)
        )
        room = result.scalars().first()
        
        if not room:
            raise HTTPException(status_code=404, detail="채팅방을 찾을 수 없습니다.")
        
        return RoomResponse.from_orm(room)
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"채팅방 조회 중 오류가 발생했습니다: {str(e)}")

@router.get("/couple/{couple_id}", response_model=list[RoomResponse])
async def get_rooms_by_couple(
    couple_id: int,
    db: AsyncSession = Depends(get_db)
):
    """커플의 채팅방 목록 조회"""
    try:
        result = await db.execute(
            select(Room).filter(Room.couple_id == couple_id)
        )
        rooms = result.scalars().all()
        
        return [RoomResponse.from_orm(room) for room in rooms]
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"채팅방 목록 조회 중 오류가 발생했습니다: {str(e)}")

@router.put("/{room_id}/deactivate")
async def deactivate_room(
    room_id: int,
    db: AsyncSession = Depends(get_db)
):
    """채팅방 비활성화"""
    try:
        result = await db.execute(
            select(Room).filter(Room.room_id == room_id)
        )
        room = result.scalars().first()
        
        if not room:
            raise HTTPException(status_code=404, detail="채팅방을 찾을 수 없습니다.")
        
        room.is_active = False
        await db.commit()
        
        return {"success": True, "message": "채팅방이 비활성화되었습니다."}
        
    except HTTPException:
        raise
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"채팅방 비활성화 중 오류가 발생했습니다: {str(e)}")

@router.delete("/{room_id}")
async def delete_room(
    room_id: int,
    db: AsyncSession = Depends(get_db)
):
    """채팅방 삭제"""
    try:
        result = await db.execute(
            select(Room).filter(Room.room_id == room_id)
        )
        room = result.scalars().first()
        
        if not room:
            raise HTTPException(status_code=404, detail="채팅방을 찾을 수 없습니다.")
        
        await db.delete(room)
        await db.commit()
        
        return {"success": True, "message": "채팅방이 삭제되었습니다."}
        
    except HTTPException:
        raise
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"채팅방 삭제 중 오류가 발생했습니다: {str(e)}") 