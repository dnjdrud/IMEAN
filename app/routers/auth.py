from fastapi import APIRouter, Depends, HTTPException, status, Request
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from sqlalchemy.orm import Session
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from datetime import datetime, timedelta
from typing import Optional
from jose import JWTError, jwt
from passlib.context import CryptContext
from pydantic import BaseModel, EmailStr
import uuid

from ..database import get_db
from ..models.models import Member, Couple
from ..security import verify_token
from ..config import settings
from ..services.email_service import EmailService

router = APIRouter()

# 보안 설정
SECRET_KEY = settings.SECRET_KEY
ALGORITHM = settings.ALGORITHM
ACCESS_TOKEN_EXPIRE_MINUTES = settings.ACCESS_TOKEN_EXPIRE_MINUTES

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="token")

class Token(BaseModel):
    access_token: str
    token_type: str

class TokenData(BaseModel):
    memberId: Optional[str] = None

class MemberCreate(BaseModel):
    memberEmail: EmailStr
    memberPass: str
    memberNickName: str
    memberPhone: Optional[str] = None

class MemberResponse(BaseModel):
    memberId: int
    memberCode: str
    memberEmail: str
    memberNickName: str
    memberPhone: Optional[str] = None
    coupleStatus: str
    coupleId: Optional[int] = None
    memberRole: str
    isEmailVerified: bool

    class Config:
        from_attributes = True

class AuthResponse(BaseModel):
    success: bool
    message: str
    data: dict

class EmailVerificationRequest(BaseModel):
    email: EmailStr

class EmailVerificationResponse(BaseModel):
    success: bool
    message: str

class CoupleRegisterRequest(BaseModel):
    memberId: int
    coupleCode: str

def verify_password(plain_password, hashed_password):
    return pwd_context.verify(plain_password, hashed_password)

def get_password_hash(password):
    return pwd_context.hash(password)

def create_access_token(data: dict, expires_delta: Optional[timedelta] = None):
    to_encode = data.copy()
    if expires_delta:
        expire = datetime.utcnow() + expires_delta
    else:
        expire = datetime.utcnow() + timedelta(minutes=15)
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt

async def get_current_member(token: str = Depends(oauth2_scheme), db: AsyncSession = Depends(get_db)):
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="인증 정보가 유효하지 않습니다",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        member_id: str = payload.get("memberId")
        if member_id is None:
            raise credentials_exception
        token_data = TokenData(memberId=member_id)
    except JWTError:
        raise credentials_exception
    
    stmt = select(Member).where(Member.member_id == int(member_id))
    result = await db.execute(stmt)
    member = result.scalar_one_or_none()
    if member is None:
        raise credentials_exception
    return member

@router.post("/member/register", response_model=AuthResponse)
async def register_member(member: MemberCreate, request: Request, db: AsyncSession = Depends(get_db)):
    try:
        # 이메일 중복 확인
        stmt = select(Member).where(Member.member_email == member.memberEmail)
        result = await db.execute(stmt)
        existing_member = result.scalar_one_or_none()
        if existing_member:
            raise HTTPException(status_code=400, detail="이미 등록된 이메일입니다")
        
        # 회원 코드 생성
        member_code = str(uuid.uuid4()).replace("-", "")[:12]
        
        # 비밀번호 해시화
        hashed_password = get_password_hash(member.memberPass)
        
        # 이메일 인증 토큰 생성
        email_service = EmailService()
        verification_token = email_service.generate_verification_token()
        
        # 회원 정보 저장 (이메일 미인증 상태)
        new_member = Member(
            member_code=member_code,
            member_email=member.memberEmail,
            member_pass=hashed_password,
            member_nick_name=member.memberNickName,
            member_phone=member.memberPhone,
            couple_status="SINGLE",
            member_role="USER",
            is_email_verified=False,
            email_verification_token=verification_token
        )
        db.add(new_member)
        await db.commit()
        await db.refresh(new_member)
        
        # 이메일 인증 메일 발송
        base_url = str(request.base_url).rstrip('/')
        email_sent = await email_service.send_verification_email(
            member.memberEmail, 
            member.memberNickName, 
            verification_token, 
            base_url
        )
        
        if not email_sent:
            # 이메일 발송 실패 시 회원 정보 삭제
            await db.delete(new_member)
            await db.commit()
            raise HTTPException(status_code=500, detail="이메일 발송에 실패했습니다. 다시 시도해주세요.")
        
        return AuthResponse(
            success=True,
            message="회원가입이 완료되었습니다. 이메일을 확인하여 인증을 완료해주세요.",
            data={
                "memberId": new_member.member_id,
                "memberEmail": new_member.member_email,
                "memberNickName": new_member.member_nick_name,
                "isEmailVerified": False
            }
        )
    except HTTPException as he:
        raise he
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"회원가입 중 오류가 발생했습니다: {str(e)}")

@router.post("/member/login", response_model=AuthResponse)
async def login_member(login_data: dict, db: AsyncSession = Depends(get_db)):
    try:
        member_email = login_data.get("memberEmail")
        member_pass = login_data.get("memberPass")
        
        if not member_email or not member_pass:
            raise HTTPException(status_code=400, detail="이메일과 비밀번호를 입력해주세요")
        
        # 회원 정보 조회
        stmt = select(Member).where(Member.member_email == member_email)
        result = await db.execute(stmt)
        member = result.scalar_one_or_none()
        
        if not member:
            raise HTTPException(status_code=401, detail="이메일 또는 비밀번호가 올바르지 않습니다")
        
        # 비밀번호 검증
        if not verify_password(member_pass, member.member_pass):
            raise HTTPException(status_code=401, detail="이메일 또는 비밀번호가 올바르지 않습니다")
        
        # 이메일 인증 확인
        if not member.is_email_verified:
            raise HTTPException(status_code=403, detail="이메일 인증이 완료되지 않았습니다. 이메일을 확인하여 인증을 완료해주세요.")
        
        # JWT 토큰 생성
        access_token_expires = timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
        access_token = create_access_token(
            data={"memberId": str(member.member_id)}, expires_delta=access_token_expires
        )
        
        return AuthResponse(
            success=True,
            message="로그인이 완료되었습니다.",
            data={
                "access_token": access_token,
                "token_type": "bearer",
                "memberId": member.member_id,
                "memberEmail": member.member_email,
                "memberNickName": member.member_nick_name,
                "coupleStatus": member.couple_status,
                "coupleId": member.couple_id,
                "memberRole": member.member_role,
                "isEmailVerified": member.is_email_verified
            }
        )
    except HTTPException as he:
        raise he
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"로그인 중 오류가 발생했습니다: {str(e)}")

@router.post("/auth/logout", response_model=AuthResponse)
async def logout_member(db: AsyncSession = Depends(get_db)):
    # 실제로는 토큰을 블랙리스트에 추가하는 로직이 필요하지만,
    # 간단히 성공 응답만 반환
    return AuthResponse(
        success=True,
        message="로그아웃이 완료되었습니다.",
        data={}
    )

@router.get("/member/me", response_model=AuthResponse)
async def get_current_member_info(
    current_member: Member = Depends(get_current_member),
    db: AsyncSession = Depends(get_db)
):
    try:
        return AuthResponse(
            success=True,
            message="회원 정보 조회가 완료되었습니다.",
            data={
                "memberId": current_member.member_id,
                "memberEmail": current_member.member_email,
                "memberNickName": current_member.member_nick_name,
                "memberPhone": current_member.member_phone,
                "coupleStatus": current_member.couple_status,
                "coupleId": current_member.couple_id,
                "memberRole": current_member.member_role,
                "isEmailVerified": current_member.is_email_verified
            }
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"회원 정보 조회 중 오류가 발생했습니다: {str(e)}")

@router.post("/couple/register", response_model=AuthResponse)
async def register_couple(couple_data: CoupleRegisterRequest, db: AsyncSession = Depends(get_db)):
    try:
        # 회원 존재 확인
        stmt = select(Member).where(Member.member_id == couple_data.memberId)
        result = await db.execute(stmt)
        member = result.scalar_one_or_none()
        
        if not member:
            raise HTTPException(status_code=404, detail="회원을 찾을 수 없습니다")
        
        # 이미 커플 상태인지 확인
        if member.couple_status == "COUPLED":
            raise HTTPException(status_code=400, detail="이미 커플로 등록된 회원입니다")
        
        # 커플 코드로 기존 커플 찾기
        stmt = select(Couple).where(Couple.couple_code == couple_data.coupleCode)
        result = await db.execute(stmt)
        existing_couple = result.scalar_one_or_none()
        
        if not existing_couple:
            raise HTTPException(status_code=404, detail="유효하지 않은 커플 코드입니다")
        
        # 커플에 회원 추가
        if existing_couple.member_a_id is None:
            existing_couple.member_a_id = couple_data.memberId
        elif existing_couple.member_b_id is None:
            existing_couple.member_b_id = couple_data.memberId
        else:
            raise HTTPException(status_code=400, detail="이미 완성된 커플입니다")
        
        # 회원 상태 업데이트
        member.couple_status = "COUPLED"
        member.couple_id = existing_couple.couple_id
        
        await db.commit()
        await db.refresh(member)
        await db.refresh(existing_couple)
        
        return AuthResponse(
            success=True,
            message="커플 등록이 완료되었습니다.",
            data={
                "coupleId": existing_couple.couple_id,
                "coupleCode": existing_couple.couple_code,
                "memberId": member.member_id,
                "coupleStatus": member.couple_status
            }
        )
    except HTTPException as he:
        raise he
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"커플 등록 중 오류가 발생했습니다: {str(e)}")

@router.get("/auth/verify-email")
async def verify_email(token: str, db: AsyncSession = Depends(get_db)):
    try:
        # 토큰으로 회원 찾기
        stmt = select(Member).where(Member.email_verification_token == token)
        result = await db.execute(stmt)
        member = result.scalar_one_or_none()
        
        if not member:
            raise HTTPException(status_code=400, detail="유효하지 않은 인증 토큰입니다")
        
        if member.is_email_verified:
            raise HTTPException(status_code=400, detail="이미 인증이 완료된 이메일입니다")
        
        # 이메일 인증 완료
        member.is_email_verified = True
        member.email_verified_at = datetime.utcnow()
        member.email_verification_token = None
        
        await db.commit()
        await db.refresh(member)
        
        return {
            "success": True,
            "message": "이메일 인증이 완료되었습니다.",
            "data": {
                "memberId": member.member_id,
                "memberEmail": member.member_email,
                "isEmailVerified": True
            }
        }
    except HTTPException as he:
        raise he
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"이메일 인증 중 오류가 발생했습니다: {str(e)}")

@router.post("/auth/resend-verification", response_model=EmailVerificationResponse)
async def resend_verification_email(request: EmailVerificationRequest, req: Request, db: AsyncSession = Depends(get_db)):
    try:
        # 회원 찾기
        stmt = select(Member).where(Member.member_email == request.email)
        result = await db.execute(stmt)
        member = result.scalar_one_or_none()
        
        if not member:
            raise HTTPException(status_code=404, detail="등록되지 않은 이메일입니다")
        
        if member.is_email_verified:
            raise HTTPException(status_code=400, detail="이미 인증이 완료된 이메일입니다")
        
        # 새로운 인증 토큰 생성
        email_service = EmailService()
        new_verification_token = email_service.generate_verification_token()
        
        member.email_verification_token = new_verification_token
        await db.commit()
        await db.refresh(member)
        
        # 이메일 재발송
        base_url = str(req.base_url).rstrip('/')
        email_sent = await email_service.send_verification_email(
            member.member_email,
            member.member_nick_name,
            new_verification_token,
            base_url
        )
        
        if not email_sent:
            raise HTTPException(status_code=500, detail="이메일 발송에 실패했습니다. 다시 시도해주세요.")
        
        return EmailVerificationResponse(
            success=True,
            message="인증 이메일이 재발송되었습니다."
        )
    except HTTPException as he:
        raise he
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"이메일 재발송 중 오류가 발생했습니다: {str(e)}")

@router.get("/auth/check-verification/{email}")
async def check_email_verification(email: str, db: AsyncSession = Depends(get_db)):
    try:
        stmt = select(Member).where(Member.member_email == email)
        result = await db.execute(stmt)
        member = result.scalar_one_or_none()
        
        if not member:
            raise HTTPException(status_code=404, detail="등록되지 않은 이메일입니다")
        
        return {
            "success": True,
            "data": {
                "isEmailVerified": member.is_email_verified,
                "memberId": member.member_id,
                "memberEmail": member.member_email
            }
        }
    except HTTPException as he:
        raise he
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"이메일 인증 상태 확인 중 오류가 발생했습니다: {str(e)}")

@router.post("/member/send-verification-code", response_model=AuthResponse)
async def send_verification_code(request: EmailVerificationRequest, req: Request, db: AsyncSession = Depends(get_db)):
    """이메일 인증코드 발송"""
    try:
        # 회원 찾기
        stmt = select(Member).where(Member.member_email == request.email)
        result = await db.execute(stmt)
        member = result.scalar_one_or_none()
        
        if not member:
            raise HTTPException(status_code=404, detail="등록되지 않은 이메일입니다")
        
        if member.is_email_verified:
            raise HTTPException(status_code=400, detail="이미 인증이 완료된 이메일입니다")
        
        # 새로운 인증 토큰 생성
        email_service = EmailService()
        new_verification_token = email_service.generate_verification_token()
        
        member.email_verification_token = new_verification_token
        await db.commit()
        await db.refresh(member)
        
        # 이메일 발송
        base_url = str(req.base_url).rstrip('/')
        email_sent = await email_service.send_verification_email(
            member.member_email,
            member.member_nick_name,
            new_verification_token,
            base_url
        )
        
        if not email_sent:
            raise HTTPException(status_code=500, detail="이메일 발송에 실패했습니다. 다시 시도해주세요.")
        
        return AuthResponse(
            success=True,
            message="인증 코드가 발송되었습니다.",
            data={
                "memberEmail": member.member_email,
                "isEmailVerified": False
            }
        )
    except HTTPException as he:
        raise he
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"인증 코드 발송 중 오류가 발생했습니다: {str(e)}")

@router.post("/member/verify-code", response_model=AuthResponse)
async def verify_email_code(request: dict, db: AsyncSession = Depends(get_db)):
    """이메일 인증코드 확인"""
    try:
        email = request.get("memberEmail")
        code = request.get("code")
        
        if not email or not code:
            raise HTTPException(status_code=400, detail="이메일과 인증 코드를 입력해주세요")
        
        # 회원 찾기
        stmt = select(Member).where(Member.member_email == email)
        result = await db.execute(stmt)
        member = result.scalar_one_or_none()
        
        if not member:
            raise HTTPException(status_code=404, detail="등록되지 않은 이메일입니다")
        
        if member.is_email_verified:
            raise HTTPException(status_code=400, detail="이미 인증이 완료된 이메일입니다")
        
        # 토큰 확인
        if member.email_verification_token != code:
            raise HTTPException(status_code=400, detail="잘못된 인증 코드입니다")
        
        # 이메일 인증 완료
        member.is_email_verified = True
        member.email_verified_at = datetime.utcnow()
        member.email_verification_token = None
        
        await db.commit()
        await db.refresh(member)
        
        return AuthResponse(
            success=True,
            message="이메일 인증이 완료되었습니다.",
            data={
                "memberId": member.member_id,
                "memberEmail": member.member_email,
                "isEmailVerified": True
            }
        )
    except HTTPException as he:
        raise he
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"이메일 인증 중 오류가 발생했습니다: {str(e)}")

@router.post("/couple/breakup", response_model=AuthResponse)
async def breakup_couple(
    current_member: Member = Depends(get_current_member),
    db: AsyncSession = Depends(get_db)
):
    """커플 해제"""
    try:
        if current_member.couple_status != "COUPLED":
            raise HTTPException(status_code=400, detail="커플 상태가 아닙니다")
        
        # 커플 정보 조회
        stmt = select(Couple).where(Couple.couple_id == current_member.couple_id)
        result = await db.execute(stmt)
        couple = result.scalar_one_or_none()
        
        if not couple:
            raise HTTPException(status_code=404, detail="커플 정보를 찾을 수 없습니다")
        
        # 상대방 회원 찾기
        other_member_id = couple.member_a_id if couple.member_a_id != current_member.member_id else couple.member_b_id
        stmt = select(Member).where(Member.member_id == other_member_id)
        result = await db.execute(stmt)
        other_member = result.scalar_one_or_none()
        
        # 현재 회원 상태 변경
        current_member.couple_status = "SINGLE"
        current_member.couple_id = None
        
        # 상대방 회원 상태 변경
        if other_member:
            other_member.couple_status = "SINGLE"
            other_member.couple_id = None
        
        # 커플 정보 삭제
        await db.delete(couple)
        
        await db.commit()
        await db.refresh(current_member)
        if other_member:
            await db.refresh(other_member)
        
        return AuthResponse(
            success=True,
            message="커플 관계가 해제되었습니다.",
            data={
                "memberId": current_member.member_id,
                "coupleStatus": "SINGLE",
                "coupleId": None
            }
        )
    except HTTPException as he:
        raise he
    except Exception as e:
        await db.rollback()
        raise HTTPException(status_code=500, detail=f"커플 해제 중 오류가 발생했습니다: {str(e)}")

@router.get("/health")
async def health_check():
    """서버 헬스체크"""
    return {
        "status": "healthy",
        "timestamp": datetime.utcnow().isoformat(),
        "version": "1.0.0"
    }

@router.get("/")
async def server_info():
    """서버 정보 조회"""
    return {
        "name": "I-Mean AI Chat API",
        "version": "1.0.0",
        "status": "running",
        "timestamp": datetime.utcnow().isoformat()
    } 