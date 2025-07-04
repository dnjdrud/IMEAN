from app.utils.filters import EMOTION_KEYWORDS, BAD_WORDS, MEDIATION_MESSAGES, detect_emotion_keyword, detect_bad_word
from typing import Optional, List, Tuple
import random
from openai import AsyncOpenAI
from app.utils.logger import get_logger
from app.utils.exceptions import OpenAIServiceError, ValidationError

logger = get_logger("emotion_service")

# TODO: 실제 형태소 분석기로 교체 필요 (KoNLPy, Mecab 등)
def tokenize_with_pos(message: str) -> List[Tuple[str, str]]:
    """
    형태소 분석 및 품사 태깅 (임시 구현)
    
    현재는 단순 공백 기준 토큰화를 사용합니다.
    실제 서비스에서는 KoNLPy, Mecab 등의 형태소 분석기를 사용해야 합니다.
    
    Args:
        message: 분석할 메시지
        
    Returns:
        List[Tuple[str, str]]: (토큰, 품사) 튜플 리스트
    """
    logger.debug(f"Tokenizing message: '{message}'")
    
    # 간단히 공백으로 분리하고, 모든 단어에 'NOUN' 품사를 임시로 부여
    # TODO: 실제 형태소 분석기로 교체
    tokens = [(word, "NOUN") for word in message.split()]
    logger.debug(f"Tokenization result: {tokens}")
    return tokens

class EmotionService:
    def __init__(self, openai_client: Optional[AsyncOpenAI] = None):
        self.openai_client = openai_client
        logger.info("EmotionService initialized")
        if not openai_client:
            logger.warning("OpenAI client not provided to EmotionService")

    def detect_emotion_keyword(self, message: str) -> Optional[str]:
        """형태소 분석 + 감정 키워드 매칭"""
        if not message or not isinstance(message, str):
            logger.warning("Invalid message provided for emotion detection")
            return None
            
        logger.debug(f"Detecting emotion keywords in message: '{message[:50]}...'")
        
        # filters.py의 함수 사용
        return detect_emotion_keyword(message)

    def detect_bad_words(self, message: str) -> Optional[str]:
        """비속어/비난 단어 감지"""
        if not message or not isinstance(message, str):
            logger.warning("Invalid message provided for bad word detection")
            return None
            
        logger.debug(f"Detecting bad words in message: '{message[:50]}...'")
        
        # filters.py의 함수 사용
        return detect_bad_word(message)

    def generate_mediation_message(self) -> str:
        """중재 메시지 생성"""
        return random.choice(MEDIATION_MESSAGES)

    async def analyze_emotion_with_gpt(self, message: str) -> Optional[str]:
        """GPT를 사용한 감정 분석 (고급 분석)"""
        if not self.openai_client:
            logger.warning("OpenAI client not available for GPT analysis")
            return None
            
        try:
            prompt = f"""
            다음 메시지의 감정을 분석해주세요. 
            감정: 기쁨, 슬픔, 분노, 불안, 놀람, 혐오, 기대, 실망, 감동, 사랑 중에서 선택하세요.
            
            메시지: {message}
            
            감정만 답변해주세요.
            """
            
            response = await self.openai_client.chat.completions.create(
                model="gpt-3.5-turbo",
                messages=[{"role": "user", "content": prompt}],
                max_tokens=10,
                temperature=0.1
            )
            
            emotion = response.choices[0].message.content.strip()
            logger.info(f"GPT 감정 분석 결과: {emotion}")
            return emotion
            
        except Exception as e:
            logger.error(f"GPT 감정 분석 중 오류: {e}")
            return None

    async def handle_mediation_message(
        self,
        room_id: int,
        user_id: str,
        message: str,
        session_topic: Optional[str] = None
    ) -> Optional[str]:
        """
        비속어/비난 단어가 감지되고 세션 토픽이 'topic_2_emotion'일 때만 중재 메시지 생성
        Returns: 중재 메시지 문자열 (조건 미충족 또는 감지 안되면 None)
        """
        logger.debug(f"Handling mediation message - Room: {room_id}, User: {user_id}, Topic: {session_topic}")
        
        if session_topic != "topic_2_emotion":
            logger.debug(f"중재 메시지 스킵: 현재 세션 토픽({session_topic})이 'topic_2_emotion'이 아님")
            return None

        detected_bad_word = self.detect_bad_words(message)
        if not detected_bad_word:
            logger.debug("비속어/비난 단어가 감지되지 않아 중재 메시지를 스킵합니다")
            return None

        try:
            mediation_message = self.generate_mediation_message()
            logger.info(f"중재 메시지 생성 완료 (토픽: {session_topic}): '{mediation_message[:50]}...'")
            return mediation_message
        except Exception as e:
            logger.error(f"중재 메시지 처리 중 오류 발생: {e}", exc_info=True)
            return None
