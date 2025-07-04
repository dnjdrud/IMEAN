from fastapi import APIRouter, WebSocket, WebSocketDisconnect, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Optional, Dict, Any
import json
import asyncio
from datetime import datetime
import traceback
import logging
from websockets.exceptions import ConnectionClosedError, ConnectionClosedOK

from ..database import get_db
from ..models.models import Room, Session, ChatLog, SpeakerType, RoleType, Message
from ..security import verify_token
from app.services.emotion_service import EmotionService
from app.utils.logger import get_logger
from app.utils.exceptions import AuthenticationError, NotFoundError, WebSocketError, DatabaseError
# from openai import AsyncOpenAI # EmotionService가 직접 AsyncOpenAI를 임포트하므로 여기서 필요X

logger = get_logger("websocket_router")
router = APIRouter()

@router.websocket("/api/sessions/ws/{room_id}")
async def websocket_endpoint(
    websocket: WebSocket, 
    room_id: int, 
    token: str = Query(...),
    db: AsyncSession = Depends(get_db),
):
    current_connection_manager = websocket.app.state.connection_manager
    current_session_manager = websocket.app.state.session_manager

    # GPTService에서 OpenAI 클라이언트 가져오기
    gpt_service = websocket.app.state.gpt_service
    openai_client = gpt_service.client if gpt_service else None

    # EmotionService 초기화 시 OpenAI 클라이언트 주입
    emotion_service = EmotionService(openai_client=openai_client)

    try:
        logger.info(f"WebSocket connection attempt for room {room_id}")
        
        # 토큰 검증
        try:
            payload = await verify_token(token)
            user_id = str(payload.get("memberId"))
            if not user_id:
                logger.warning("Invalid token: missing memberId")
                await websocket.close(code=1008)
                return
        except Exception as e:
            logger.error(f"Token verification failed: {e}")
            await websocket.close(code=1008)
            return

        # WebSocket 연결
        await current_connection_manager.connect(websocket, room_id, user_id)
        logger.info(f"User {user_id} connected to room {room_id}")
        
        # 방 존재 확인
        room = await db.get(Room, room_id)
        if not room:
            logger.warning(f"Room {room_id} not found")
            await websocket.send_json({"type": "error", "content": "Room not found"})
            await current_connection_manager.disconnect(room_id, user_id)
            return

        # 연결 성공 메시지 전송
        await websocket.send_json({
            "type": "connection_established",
            "room_id": room_id,
            "user_id": user_id,
            "timestamp": datetime.utcnow().isoformat()
        })

        # 세션 히스토리 로드
        try:
            sessions_in_room_stmt = select(Session).where(Session.room_id == room_id)
            sessions_result = await db.execute(sessions_in_room_stmt)
            sessions_in_room_list = sessions_result.scalars().all()

            history_messages = []
            if sessions_in_room_list:
                session_id_to_user_map = {
                    s.session_id: {"user_a_id": str(s.user_a_id), "user_b_id": str(s.user_b_id)}
                    for s in sessions_in_room_list
                }
                all_session_ids_in_room = [s.session_id for s in sessions_in_room_list]

                chat_logs_stmt = (
                    select(ChatLog)
                    .where(ChatLog.session_id.in_(all_session_ids_in_room))
                    .order_by(ChatLog.timestamp.asc())
                )
                logs_result = await db.execute(chat_logs_stmt)
                previous_logs = logs_result.scalars().all()

                for log_entry in previous_logs:
                    message = {
                        "type": "message", 
                        "content": log_entry.content,
                        "timestamp": log_entry.timestamp.isoformat(),
                        "session_id": log_entry.session_id,
                        "role": log_entry.role.value,
                    }
                    session_users = session_id_to_user_map.get(log_entry.session_id)
                    if log_entry.role == RoleType.USER and session_users:
                        message["user_id"] = session_users["user_a_id"] if log_entry.speaker == SpeakerType.A else session_users["user_b_id"]
                    elif log_entry.role == RoleType.ASSISTANT:
                        message["user_id"] = "AI"
                    else:
                        message["user_id"] = str(log_entry.speaker.value) if log_entry.speaker else log_entry.role.value

                    history_messages.append(message)

            if history_messages:
                await websocket.send_json({"type": "chat_history", "messages": history_messages})
                logger.info(f"Sent {len(history_messages)} history messages to user {user_id}")
        except Exception as e:
            logger.error(f"Failed to load chat history: {e}", exc_info=True)

        # 세션 시작 확인
        active_connections = current_connection_manager.get_active_connections_for_room(room_id)
        if len(active_connections) == 2:
            current_active_session = await current_session_manager.get_current_session(room_id)
            if not current_active_session:
                users = list(active_connections.keys())
                try:
                    session = await current_session_manager.start_new_initial_session(
                        room_id, int(users[0]), int(users[1]), db
                    )
                    current_active_session = session
                    logger.info(f"Started new session {session.session_id} for room {room_id}")
                except Exception as e:
                    logger.error(f"Failed to start new session: {e}", exc_info=True)

        # 메시지 처리 루프
        while True:
            try:
                data = await websocket.receive_json()
                msg_type = data.get("type")

                logger.debug(f"Received message type '{msg_type}' from user {user_id} in room {room_id}")

                if msg_type == "ping":
                    await websocket.send_json({"type": "pong"})
                    continue

                if msg_type == "typing":
                    await current_connection_manager.broadcast_to_room(room_id, {
                        "type": "typing",
                        "user_id": user_id,
                        "is_typing": data.get("is_typing", True)
                    })
                    continue

                current_active_session = await current_session_manager.get_current_session(room_id)

                if msg_type == "response" and current_active_session:
                    is_yes = (data.get("content") == "네")
                    await current_session_manager.add_session_response(room_id, user_id, is_yes, db)
                    logger.info(f"User {user_id} responded with: {is_yes}")
                    continue

                if msg_type == "message" and current_active_session:
                    await handle_chat_message(
                        websocket, room_id, user_id, data, 
                        db, current_connection_manager, emotion_service
                    )

            except WebSocketDisconnect:
                logger.info(f"WebSocket disconnected for user {user_id} in room {room_id}")
                break
            except Exception as e:
                logger.error(f"Error processing message: {e}", exc_info=True)
                try:
                    await websocket.send_json({"type": "error", "content": "Message processing failed"})
                except:
                    logger.error("Failed to send error message to client")
                    break
    except Exception as e:
        logger.error(f"WebSocket connection error: {e}", exc_info=True)
    finally:
        # 연결 정리
        try:
            await current_connection_manager.disconnect(room_id, user_id)
            logger.info(f"User {user_id} disconnected from room {room_id}")
        except Exception as e:
            logger.error(f"Error during disconnect: {e}", exc_info=True)

async def handle_chat_message(
    websocket: WebSocket,
    room_id: int,
    user_id: str,
    message_data: Dict[str, Any],
    db: AsyncSession,
    connection_manager,
    emotion_service: EmotionService
):
    """채팅 메시지 처리"""
    try:
        content = message_data.get("content", "")
        if not content.strip():
            return

        # 메시지 저장
        message = Message(
            room_id=room_id,
            user_id=user_id,
            content=content,
            timestamp=datetime.utcnow()
        )
        
        db.add(message)
        await db.commit()
        await db.refresh(message)

        # 감정 분석
        emotion = emotion_service.detect_emotion_keyword(content)
        bad_word = emotion_service.detect_bad_words(content)
        
        # 중재 메시지 생성 (감정 대화 세션에서만)
        mediation_message = None
        if bad_word:
            # 현재 세션 토픽 확인
            result = await db.execute(
                select(Session).filter(
                    Session.room_id == room_id,
                    Session.is_active == True
                )
            )
            current_session = result.scalars().first()
            
            if current_session and current_session.topic == "topic_2_emotion":
                mediation_message = emotion_service.generate_mediation_message()

        # 메시지 브로드캐스트
        broadcast_message = {
            "type": "message",
            "user_id": user_id,
            "content": content,
            "timestamp": message.timestamp.isoformat(),
            "emotion": emotion,
            "bad_word": bad_word
        }
        
        await connection_manager.broadcast_to_room(room_id, broadcast_message)

        # 중재 메시지가 있으면 전송
        if mediation_message:
            mediation_broadcast = {
                "type": "mediation",
                "content": mediation_message,
                "timestamp": datetime.utcnow().isoformat()
            }
            await connection_manager.broadcast_to_room(room_id, mediation_broadcast)
            
        logger.info(f"Message processed - Room: {room_id}, User: {user_id}, Emotion: {emotion}")
        
    except Exception as e:
        logger.error(f"Error handling chat message: {e}")
        await db.rollback()
