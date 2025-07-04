from fastapi_mail import FastMail, MessageSchema, ConnectionConfig
from pydantic import EmailStr
from typing import Optional
import uuid
from datetime import datetime, timedelta
from app.config import settings
from app.utils.logger import get_logger

logger = get_logger("email_service")

class EmailService:
    def __init__(self):
        self.conf = ConnectionConfig(
            MAIL_USERNAME=settings.MAIL_USERNAME,
            MAIL_PASSWORD=settings.MAIL_PASSWORD,
            MAIL_FROM=settings.MAIL_FROM,
            MAIL_PORT=settings.MAIL_PORT,
            MAIL_SERVER=settings.MAIL_SERVER,
            MAIL_TLS=settings.MAIL_TLS,
            MAIL_SSL=settings.MAIL_SSL,
            USE_CREDENTIALS=True,
            VALIDATE_CERTS=True
        )
        self.fastmail = FastMail(self.conf)
    
    def generate_verification_token(self) -> str:
        """이메일 인증 토큰 생성"""
        return str(uuid.uuid4())
    
    def create_verification_email_html(self, verification_url: str, nickname: str) -> str:
        """이메일 인증 HTML 템플릿 생성"""
        return f"""
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>I-Mean 이메일 인증</title>
            <style>
                body {{
                    font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
                    line-height: 1.6;
                    color: #333;
                    max-width: 600px;
                    margin: 0 auto;
                    padding: 20px;
                    background-color: #f4f4f4;
                }}
                .container {{
                    background-color: white;
                    padding: 30px;
                    border-radius: 10px;
                    box-shadow: 0 0 10px rgba(0,0,0,0.1);
                }}
                .header {{
                    text-align: center;
                    margin-bottom: 30px;
                }}
                .logo {{
                    font-size: 24px;
                    font-weight: bold;
                    color: #4a90e2;
                    margin-bottom: 10px;
                }}
                .content {{
                    margin-bottom: 30px;
                }}
                .button {{
                    display: inline-block;
                    background-color: #4a90e2;
                    color: white;
                    padding: 12px 30px;
                    text-decoration: none;
                    border-radius: 5px;
                    font-weight: bold;
                    margin: 20px 0;
                }}
                .button:hover {{
                    background-color: #357abd;
                }}
                .footer {{
                    text-align: center;
                    margin-top: 30px;
                    padding-top: 20px;
                    border-top: 1px solid #eee;
                    color: #666;
                    font-size: 14px;
                }}
                .warning {{
                    background-color: #fff3cd;
                    border: 1px solid #ffeaa7;
                    color: #856404;
                    padding: 10px;
                    border-radius: 5px;
                    margin: 20px 0;
                }}
            </style>
        </head>
        <body>
            <div class="container">
                <div class="header">
                    <div class="logo">I-Mean</div>
                    <h2>이메일 인증</h2>
                </div>
                
                <div class="content">
                    <p>안녕하세요, <strong>{nickname}</strong>님!</p>
                    <p>I-Mean 서비스 가입을 위한 이메일 인증을 완료해주세요.</p>
                    
                    <div style="text-align: center;">
                        <a href="{verification_url}" class="button">이메일 인증하기</a>
                    </div>
                    
                    <div class="warning">
                        <strong>주의사항:</strong><br>
                        • 이 링크는 24시간 후에 만료됩니다.<br>
                        • 본인이 요청하지 않은 경우 이 이메일을 무시하세요.
                    </div>
                    
                    <p>버튼이 작동하지 않는 경우, 아래 링크를 브라우저에 복사하여 붙여넣기 해주세요:</p>
                    <p style="word-break: break-all; color: #4a90e2;">{verification_url}</p>
                </div>
                
                <div class="footer">
                    <p>이 이메일은 I-Mean 서비스 가입 과정에서 발송되었습니다.</p>
                    <p>© 2024 I-Mean. All rights reserved.</p>
                </div>
            </div>
        </body>
        </html>
        """
    
    async def send_verification_email(self, email: str, nickname: str, verification_token: str, base_url: str = "http://localhost:8000") -> bool:
        """이메일 인증 메일 발송"""
        try:
            verification_url = f"{base_url}/auth/verify-email?token={verification_token}"
            
            message = MessageSchema(
                subject="[I-Mean] 이메일 인증을 완료해주세요",
                recipients=[email],
                body=self.create_verification_email_html(verification_url, nickname),
                subtype="html"
            )
            
            await self.fastmail.send_message(message)
            logger.info(f"Verification email sent to {email}")
            return True
            
        except Exception as e:
            logger.error(f"Failed to send verification email to {email}: {e}")
            return False
    
    async def send_welcome_email(self, email: str, nickname: str) -> bool:
        """환영 이메일 발송"""
        try:
            welcome_html = f"""
            <!DOCTYPE html>
            <html>
            <head>
                <meta charset="UTF-8">
                <title>I-Mean 가입 완료</title>
                <style>
                    body {{
                        font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
                        line-height: 1.6;
                        color: #333;
                        max-width: 600px;
                        margin: 0 auto;
                        padding: 20px;
                        background-color: #f4f4f4;
                    }}
                    .container {{
                        background-color: white;
                        padding: 30px;
                        border-radius: 10px;
                        box-shadow: 0 0 10px rgba(0,0,0,0.1);
                    }}
                    .header {{
                        text-align: center;
                        margin-bottom: 30px;
                    }}
                    .logo {{
                        font-size: 24px;
                        font-weight: bold;
                        color: #4a90e2;
                    }}
                </style>
            </head>
            <body>
                <div class="container">
                    <div class="header">
                        <div class="logo">I-Mean</div>
                        <h2>가입 완료!</h2>
                    </div>
                    
                    <p>안녕하세요, <strong>{nickname}</strong>님!</p>
                    <p>I-Mean 서비스 가입이 완료되었습니다. 🎉</p>
                    <p>이제 I-Mean의 모든 기능을 이용하실 수 있습니다.</p>
                    
                    <div style="text-align: center; margin: 30px 0;">
                        <a href="http://localhost:3000" style="background-color: #4a90e2; color: white; padding: 12px 30px; text-decoration: none; border-radius: 5px; font-weight: bold;">서비스 이용하기</a>
                    </div>
                    
                    <p>감사합니다!</p>
                    <p>- I-Mean 팀</p>
                </div>
            </body>
            </html>
            """
            
            message = MessageSchema(
                subject="[I-Mean] 가입이 완료되었습니다!",
                recipients=[email],
                body=welcome_html,
                subtype="html"
            )
            
            await self.fastmail.send_message(message)
            logger.info(f"Welcome email sent to {email}")
            return True
            
        except Exception as e:
            logger.error(f"Failed to send welcome email to {email}: {e}")
            return False 