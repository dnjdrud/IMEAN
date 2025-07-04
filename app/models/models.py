from sqlalchemy import Column, Integer, String, DateTime, ForeignKey, Text, Boolean, Enum
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from datetime import datetime
import enum
from .base import Base

class SpeakerType(enum.Enum):
    A = "A"
    B = "B"
    AI = "AI"
    UNKNOWN = "UNKNOWN"

class RoleType(enum.Enum):
    USER = "user"
    ASSISTANT = "assistant"
    SYSTEM = "system"

class Member(Base):
    __tablename__ = "members"
    
    member_id = Column(Integer, primary_key=True, autoincrement=True)
    member_code = Column(String(50), unique=True, nullable=False, index=True)
    member_email = Column(String(100), unique=True, nullable=False, index=True)
    member_pass = Column(String(255), nullable=False)
    member_nick_name = Column(String(50), nullable=False)
    member_phone = Column(String(20), nullable=True)
    couple_status = Column(String(20), default="SINGLE")  # SINGLE, COUPLED
    couple_id = Column(Integer, ForeignKey("couples.couple_id"), nullable=True)
    member_role = Column(String(20), default="USER")  # USER, ADMIN, SUPER_ADMIN
    is_email_verified = Column(Boolean, default=False)
    email_verification_token = Column(String(255), nullable=True)
    email_verified_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())

    # Relationships
    couple = relationship("Couple", back_populates="members")

class Couple(Base):
    __tablename__ = "couples"
    
    couple_id = Column(Integer, primary_key=True, autoincrement=True)
    couple_code = Column(String(50), unique=True, nullable=False, index=True)
    member_a_id = Column(Integer, ForeignKey("members.member_id"), nullable=False)
    member_b_id = Column(Integer, ForeignKey("members.member_id"), nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())
    is_active = Column(Boolean, default=True)

    # Relationships
    members = relationship("Member", back_populates="couple")
    rooms = relationship("Room", back_populates="couple")

class Room(Base):
    __tablename__ = "rooms"
    
    room_id = Column(Integer, primary_key=True, autoincrement=True, index=True)
    room_name = Column(String(100), nullable=False)
    couple_id = Column(Integer, ForeignKey("couples.couple_id"), nullable=False)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())
    
    # Relationships
    couple = relationship("Couple", back_populates="rooms")
    sessions = relationship("Session", back_populates="room")
    chat_logs = relationship("ChatLog", back_populates="room")

class Session(Base):
    __tablename__ = "sessions"
    
    session_id = Column(Integer, primary_key=True, autoincrement=True)
    room_id = Column(Integer, ForeignKey("rooms.room_id"), nullable=False)
    member_a_id = Column(Integer, ForeignKey("members.member_id"), nullable=False)
    member_b_id = Column(Integer, ForeignKey("members.member_id"), nullable=False)
    topic = Column(String(50), nullable=False)  # topic_1_situation, topic_2_emotion
    start_time = Column(DateTime(timezone=True), nullable=False, server_default=func.now())
    end_time = Column(DateTime(timezone=True), nullable=True)
    is_active = Column(Boolean, default=True)
    extension_used = Column(Boolean, default=False)
    
    # Relationships
    room = relationship("Room", back_populates="sessions")
    chat_logs = relationship("ChatLog", back_populates="session")

class ChatLog(Base):
    __tablename__ = "chat_logs"
    
    log_id = Column(Integer, primary_key=True, autoincrement=True)
    room_id = Column(Integer, ForeignKey("rooms.room_id"), nullable=False)
    session_id = Column(Integer, ForeignKey("sessions.session_id"), nullable=True)
    role = Column(Enum(RoleType), nullable=False)
    speaker = Column(Enum(SpeakerType), nullable=False)
    content = Column(Text, nullable=False)
    timestamp = Column(DateTime(timezone=True), nullable=False, server_default=func.now())
    emotion_flagged = Column(Boolean, default=False)
    detected_emotions = Column(Text, nullable=True)
    
    # Relationships
    room = relationship("Room", back_populates="chat_logs")
    session = relationship("Session", back_populates="chat_logs")

class User(Base):
    __tablename__ = "users"
    
    user_id = Column(Integer, primary_key=True, autoincrement=True)
    username = Column(String(50), unique=True, nullable=False)
    email = Column(String(100), unique=True, nullable=False)
    hashed_password = Column(String(100), nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

class Message(Base):
    __tablename__ = "messages"
    
    message_id = Column(Integer, primary_key=True, autoincrement=True)
    session_id = Column(Integer, ForeignKey("sessions.session_id"), nullable=False)
    room_id = Column(Integer, ForeignKey("rooms.room_id"), nullable=False)
    sender_id = Column(Integer, ForeignKey("users.user_id"), nullable=False)
    is_ai_message = Column(Boolean, default=False)
    content = Column(Text, nullable=False)
    timestamp = Column(DateTime(timezone=True), server_default=func.now())
    emotion_analysis = Column(String(50), nullable=True)  # 감정 분석 결과
    bad_words = Column(Text, nullable=True)  # 부정적 표현 (JSON 형태로 저장)
    
    session = relationship("Session", back_populates="messages")
    room = relationship("Room", back_populates="messages")

class Log(Base):
    __tablename__ = "logs"

    log_id = Column(Integer, primary_key=True, autoincrement=True)
    session_id = Column(Integer, ForeignKey("sessions.session_id"), nullable=False)
    room_id = Column(Integer, ForeignKey("rooms.room_id"), nullable=False)
    role = Column(String(20), nullable=False)  # "user", "assistant", "system"
    speaker = Column(String(10), nullable=True)  # "A", "B", "AI", system 메시지의 경우 NULL일 수 있음
    content = Column(Text, nullable=False)
    timestamp = Column(DateTime(timezone=True), server_default=func.now())
    emotion_flagged = Column(Boolean, default=False)
    detected_emotions = Column(Text, nullable=True) # 예: '["분노", "서운함"]' JSON 문자열 형태로 저장

    session = relationship("Session", back_populates="logs")
    room = relationship("Room", back_populates="logs") 