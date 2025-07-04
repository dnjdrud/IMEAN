# app/services/report_formatter.py

from typing import List, Dict, Any, Optional
from datetime import datetime, timedelta
import json
from openai import AsyncOpenAI
from app.utils.logger import get_logger

logger = get_logger("report_formatter")

class ReportFormatter:
    def __init__(self, openai_client: Optional[AsyncOpenAI] = None):
        self.openai_client = openai_client
        logger.info("ReportFormatter initialized")

    def format_emotion_report(self, messages: List[Dict[str, Any]]) -> Dict[str, Any]:
        """감정 분석 리포트 포맷팅"""
        try:
            if not messages:
                return {"error": "메시지가 없습니다."}

            # 감정 통계 계산
            emotion_stats = self._calculate_emotion_stats(messages)
            
            # 시간대별 감정 변화
            time_series = self._analyze_emotion_timeline(messages)
            
            # 주요 감정 키워드
            keywords = self._extract_emotion_keywords(messages)
            
            # 대화 패턴 분석
            patterns = self._analyze_conversation_patterns(messages)
            
            report = {
                "summary": {
                    "total_messages": len(messages),
                    "analysis_period": self._get_analysis_period(messages),
                    "dominant_emotion": self._get_dominant_emotion(emotion_stats)
                },
                "emotion_statistics": emotion_stats,
                "time_series_analysis": time_series,
                "key_emotion_keywords": keywords,
                "conversation_patterns": patterns,
                "recommendations": self._generate_recommendations(emotion_stats, patterns),
                "generated_at": datetime.utcnow().isoformat()
            }
            
            logger.info("Emotion report formatted successfully")
            return report
            
        except Exception as e:
            logger.error(f"Error formatting emotion report: {e}")
            return {"error": f"리포트 포맷팅 중 오류가 발생했습니다: {str(e)}"}

    def _calculate_emotion_stats(self, messages: List[Dict[str, Any]]) -> Dict[str, Any]:
        """감정 통계 계산"""
        emotion_counts = {}
        total_messages = len(messages)
        
        for message in messages:
            emotion = message.get('emotion')
            if emotion:
                emotion_counts[emotion] = emotion_counts.get(emotion, 0) + 1
        
        # 백분율 계산
        emotion_percentages = {}
        for emotion, count in emotion_counts.items():
            emotion_percentages[emotion] = round((count / total_messages) * 100, 2)
        
        return {
            "counts": emotion_counts,
            "percentages": emotion_percentages,
            "total_analyzed": total_messages
        }

    def _analyze_emotion_timeline(self, messages: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
        """시간대별 감정 변화 분석"""
        timeline = []
        
        for message in messages:
            if message.get('emotion') and message.get('timestamp'):
                try:
                    timestamp = datetime.fromisoformat(message['timestamp'].replace('Z', '+00:00'))
                    timeline.append({
                        "timestamp": timestamp.isoformat(),
                        "emotion": message['emotion'],
                        "content_preview": message.get('content', '')[:50]
                    })
                except Exception as e:
                    logger.warning(f"Invalid timestamp format: {message.get('timestamp')}")
                    continue
        
        return timeline

    def _extract_emotion_keywords(self, messages: List[Dict[str, Any]]) -> List[str]:
        """주요 감정 키워드 추출"""
        keywords = []
        
        for message in messages:
            emotion = message.get('emotion')
            if emotion and emotion not in keywords:
                keywords.append(emotion)
        
        return keywords[:10]  # 상위 10개만 반환

    def _analyze_conversation_patterns(self, messages: List[Dict[str, Any]]) -> Dict[str, Any]:
        """대화 패턴 분석"""
        patterns = {
            "message_frequency": self._calculate_message_frequency(messages),
            "emotion_transitions": self._analyze_emotion_transitions(messages),
            "response_times": self._calculate_average_response_times(messages)
        }
        
        return patterns

    def _calculate_message_frequency(self, messages: List[Dict[str, Any]]) -> Dict[str, Any]:
        """메시지 빈도 분석"""
        if not messages:
            return {"average_per_hour": 0, "peak_hours": []}
        
        # 시간대별 메시지 수 계산
        hourly_counts = {}
        for message in messages:
            if message.get('timestamp'):
                try:
                    timestamp = datetime.fromisoformat(message['timestamp'].replace('Z', '+00:00'))
                    hour = timestamp.hour
                    hourly_counts[hour] = hourly_counts.get(hour, 0) + 1
                except:
                    continue
        
        # 평균 시간당 메시지 수
        total_hours = max(hourly_counts.keys()) - min(hourly_counts.keys()) + 1 if hourly_counts else 1
        average_per_hour = len(messages) / total_hours
        
        # 피크 시간대 (가장 많은 메시지가 오간 시간)
        peak_hours = sorted(hourly_counts.items(), key=lambda x: x[1], reverse=True)[:3]
        
        return {
            "average_per_hour": round(average_per_hour, 2),
            "peak_hours": [{"hour": hour, "count": count} for hour, count in peak_hours]
        }

    def _analyze_emotion_transitions(self, messages: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
        """감정 전환 분석"""
        transitions = []
        
        for i in range(1, len(messages)):
            prev_emotion = messages[i-1].get('emotion')
            curr_emotion = messages[i].get('emotion')
            
            if prev_emotion and curr_emotion and prev_emotion != curr_emotion:
                transitions.append({
                    "from_emotion": prev_emotion,
                    "to_emotion": curr_emotion,
                    "timestamp": messages[i].get('timestamp')
                })
        
        return transitions

    def _calculate_average_response_times(self, messages: List[Dict[str, Any]]) -> float:
        """평균 응답 시간 계산"""
        response_times = []
        
        for i in range(1, len(messages)):
            try:
                prev_time = datetime.fromisoformat(messages[i-1]['timestamp'].replace('Z', '+00:00'))
                curr_time = datetime.fromisoformat(messages[i]['timestamp'].replace('Z', '+00:00'))
                
                time_diff = (curr_time - prev_time).total_seconds()
                if time_diff < 3600:  # 1시간 이내 응답만 계산
                    response_times.append(time_diff)
            except:
                continue
        
        return round(sum(response_times) / len(response_times), 2) if response_times else 0

    def _get_analysis_period(self, messages: List[Dict[str, Any]]) -> Dict[str, str]:
        """분석 기간 계산"""
        if not messages:
            return {"start": "", "end": "", "duration": ""}
        
        timestamps = []
        for message in messages:
            if message.get('timestamp'):
                try:
                    timestamp = datetime.fromisoformat(message['timestamp'].replace('Z', '+00:00'))
                    timestamps.append(timestamp)
                except:
                    continue
        
        if timestamps:
            start_time = min(timestamps)
            end_time = max(timestamps)
            duration = end_time - start_time
            
            return {
                "start": start_time.isoformat(),
                "end": end_time.isoformat(),
                "duration": str(duration)
            }
        
        return {"start": "", "end": "", "duration": ""}

    def _get_dominant_emotion(self, emotion_stats: Dict[str, Any]) -> str:
        """지배적인 감정 찾기"""
        percentages = emotion_stats.get('percentages', {})
        if percentages:
            return max(percentages.items(), key=lambda x: x[1])[0]
        return "분석 불가"

    def _generate_recommendations(self, emotion_stats: Dict[str, Any], patterns: Dict[str, Any]) -> List[str]:
        """추천사항 생성"""
        recommendations = []
        
        # 감정 기반 추천
        percentages = emotion_stats.get('percentages', {})
        if percentages.get('분노', 0) > 30:
            recommendations.append("분노 감정이 높습니다. 차분한 대화를 위한 시간을 가져보세요.")
        
        if percentages.get('불안', 0) > 25:
            recommendations.append("불안 감정이 감지됩니다. 서로를 안심시키는 대화를 나누어보세요.")
        
        if percentages.get('슬픔', 0) > 20:
            recommendations.append("슬픔이 느껴집니다. 위로와 공감의 마음으로 대화해보세요.")
        
        # 패턴 기반 추천
        message_freq = patterns.get('message_frequency', {})
        if message_freq.get('average_per_hour', 0) > 50:
            recommendations.append("대화가 매우 활발합니다. 깊이 있는 대화를 위해 천천히 나누어보세요.")
        
        if len(recommendations) == 0:
            recommendations.append("전반적으로 건강한 대화 패턴을 보이고 있습니다.")
        
        return recommendations

    async def generate_ai_insights(self, report_data: Dict[str, Any]) -> str:
        """AI를 사용한 인사이트 생성"""
        if not self.openai_client:
            return "AI 분석을 사용할 수 없습니다."
        
        try:
            prompt = f"""
            다음 감정 분석 리포트를 바탕으로 커플에게 도움이 되는 인사이트를 제공해주세요:
            
            {json.dumps(report_data, ensure_ascii=False, indent=2)}
            
            다음 형식으로 답변해주세요:
            1. 전반적인 대화 패턴 분석
            2. 주요 감정 변화와 그 의미
            3. 관계 개선을 위한 구체적인 제안사항
            4. 다음 대화에서 시도해볼 수 있는 방법들
            """
            
            response = await self.openai_client.chat.completions.create(
                model="gpt-3.5-turbo",
                messages=[{"role": "user", "content": prompt}],
                max_tokens=500,
                temperature=0.7
            )
            
            insights = response.choices[0].message.content
            logger.info("AI insights generated successfully")
            return insights
            
        except Exception as e:
            logger.error(f"Error generating AI insights: {e}")
            return "AI 인사이트 생성 중 오류가 발생했습니다."

    async def _summarize_chat_logs_with_gpt(self, chat_logs: List[Dict], session_topic_display: str) -> str:
        if not self.openai_client:
            return "대화 내용을 요약하기 위한 AI 모델이 준비되지 않았습니다. 관리자에게 문의하세요."

        # GPT에 전달할 대화 내용 형식화 (간단하게)
        conversation_text = ""
        for log in chat_logs:
            speaker = "AI" if log.get("role") == "AI" else f"사용자 {log.get('user_id', '알 수 없음')}"
            conversation_text += f"{speaker}: {log['content']}\n"
        
        if not conversation_text.strip():
            return "요약할 대화 내용이 없습니다."

        prompt = f"""
        다음은 '{session_topic_display}' 주제로 진행된 커플 상담 대화 내용입니다.
        이 대화의 핵심 내용을 간결하게 요약해주세요.
        사용자들이 어떤 이야기를 나누었고, 어떤 감정을 표현했는지, 그리고 대화의 전반적인 흐름이 어떠했는지 중심으로 요약합니다.
        AI 상담사에 대한 내용은 언급하지 않습니다.
        사용자의 이름은 언급하지 않고 한명, 다른 한 명으로 표현해주세요.
        분량은 2-3문장으로 작성해주세요.

        <대화 내용>
        {conversation_text}
        </대화 내용>

        요약:
        """
        
        try:
            response = await self.openai_client.chat.completions.create(
                model="gpt-3.5-turbo", # 또는 "gpt-4" 등 사용 가능한 모델
                messages=[{"role": "user", "content": prompt}],
                max_tokens=200, # 요약 길이에 맞게 조절
                temperature=0.5, # 요약의 창의성 조절
            )
            summary = response.choices[0].message.content.strip()
            return summary if summary else "대화 내용 요약에 실패했습니다."
        except Exception as e:
            print(f"[ReportFormatter_ERROR] GPT 요약 생성 중 오류 발생: {e}")
            return "GPT 모델 호출 중 오류가 발생하여 대화 내용을 요약할 수 없습니다."

    async def generate_report(self, chat_logs: List[Dict]) -> str:
        """
        채팅 로그를 기반으로 GPT 요약을 포함한 리포트 메시지를 생성합니다.
        
        Args:
            chat_logs (List[Dict]): {"user_id": str, "content": str, "timestamp": str, "role": str, "session_id": int, "topic": str}
        
        Returns:
            str: 포맷된 리포트 메시지 (요약 위주)
        """
        report_lines = []
        report_lines.append("📄 <AI 커플상담사 세션 리포트>")
        
        if not chat_logs:
            report_lines.append("해당 세션의 대화 기록이 없어 리포트를 생성할 수 없습니다.")
            return " ".join(report_lines)

        # 모든 로그가 동일한 세션 ID와 토픽을 가진다고 가정 (세션별 리포트이므로)
        # 실제로는 _send_session_report에서 특정 세션의 로그만 필터링해서 chat_logs로 전달됨
        session_id_for_report = chat_logs[0].get("session_id", "알 수 없는")
        session_topic_for_report = chat_logs[0].get("topic", "")
        
        topic_name_display = "상황" if "situation" in session_topic_for_report else "감정"
        if not session_topic_for_report: # 혹시 topic 정보가 없을 경우
            topic_name_display = "현재"

        # GPT를 사용한 요약 생성
        summary = await self._summarize_chat_logs_with_gpt(chat_logs, topic_name_display)
        report_lines.append(f"💡 {topic_name_display} 대화 요약:\n{summary}")

        return "\n".join(report_lines)