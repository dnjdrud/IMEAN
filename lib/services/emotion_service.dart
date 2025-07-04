import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/server_config.dart';

class EmotionService {
  static final EmotionService _instance = EmotionService._internal();
  factory EmotionService() => _instance;
  EmotionService._internal();

  // 감정 키워드 (백엔드와 동일)
  static const Map<String, List<String>> emotionKeywords = {
    '기쁨': ['기쁘다', '행복하다', '즐겁다', '신나다', '좋다', '만족하다', '감사하다', '설레다'],
    '슬픔': ['슬프다', '우울하다', '속상하다', '눈물', '허전하다', '외롭다', '쓸쓸하다'],
    '분노': ['화나다', '짜증나다', '열받다', '빡치다', '답답하다', '스트레스', '짜증'],
    '불안': ['걱정되다', '불안하다', '긴장되다', '떨리다', '무서웠다', '겁나다', '조마조마하다'],
    '놀람': ['놀랐다', '깜짝', '어이없다', '헐', '대박', '와', '진짜?'],
    '혐오': ['싫다', '역겨워', '징그럽다', '불쾌하다', '혐오스럽다'],
    '기대': ['기대하다', '설레다', '두근거리다', '떨리다', '궁금하다'],
    '실망': ['실망하다', '허탈하다', '허무하다', '아쉽다', '아깝다'],
    '감동': ['감동적이다', '뭉클하다', '따뜻하다', '마음이', '눈물'],
    '사랑': ['사랑하다', '좋아하다', '그립다', '보고싶다', '아끼다'],
  };

  // 부정적 표현 (백엔드와 동일)
  static const List<String> badWords = [
    '바보', '멍청이', '똥', '개', '씨발', '병신', '미친', '미쳤다', '죽어', '꺼져',
    '싫어', '짜증', '답답해', '빡쳐', '열받아', '화나', '짜증나', '스트레스',
    '싫다', '역겨워', '징그럽다', '불쾌하다', '혐오스럽다', '미워', '싫어',
    '바보같이', '멍청하게', '똥같이', '개같이', '병신같이', '미친듯이',
  ];

  // 감정 키워드 감지
  static String? detectEmotionKeyword(String text) {
    final lowerText = text.toLowerCase();
    
    for (final entry in emotionKeywords.entries) {
      final emotion = entry.key;
      final keywords = entry.value;
      
      for (final keyword in keywords) {
        if (lowerText.contains(keyword.toLowerCase())) {
          return emotion;
        }
      }
    }
    
    return null;
  }

  // 부정적 표현 감지
  static String? detectBadWord(String text) {
    final lowerText = text.toLowerCase();
    
    for (final badWord in badWords) {
      if (lowerText.contains(badWord.toLowerCase())) {
        return badWord;
      }
    }
    
    return null;
  }

  // 감정 분석 결과 생성
  static Map<String, dynamic> analyzeEmotion(String text) {
    final emotionKeyword = detectEmotionKeyword(text);
    final badWord = detectBadWord(text);
    
    return {
      'text': text,
      'emotion': emotionKeyword,
      'badWord': badWord,
      'hasEmotion': emotionKeyword != null,
      'hasBadWord': badWord != null,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  // 백엔드 감정 분석 API 호출
  static Future<Map<String, dynamic>> analyzeEmotionWithBackend({
    required String text,
    required int roomId,
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ServerConfig.baseUrl}/emotion/analyze'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'message': text,
          'room_id': roomId,
          'user_id': '1', // 실제로는 사용자 ID를 전달해야 함
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        // 백엔드 API가 실패하면 로컬 분석 사용
        return analyzeEmotion(text);
      }
    } catch (e) {
      // 네트워크 오류 시 로컬 분석 사용
      return analyzeEmotion(text);
    }
  }

  // 최근 감정 로그 조회
  static Future<List<String>> getRecentEmotions({
    required int roomId,
    required String token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('${ServerConfig.baseUrl}/emotion/emotions/$roomId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data.map((item) => jsonEncode(item)));
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  // 감정 통계 생성
  static Map<String, int> generateEmotionStats(List<String> emotionLogs) {
    final stats = <String, int>{};
    
    for (final log in emotionLogs) {
      try {
        final data = jsonDecode(log);
        final emotion = data['emotion'] as String?;
        
        if (emotion != null) {
          stats[emotion] = (stats[emotion] ?? 0) + 1;
        }
      } catch (e) {
        // JSON 파싱 실패 시 무시
      }
    }
    
    return stats;
  }

  // 감정 분석 리포트 생성
  static Map<String, dynamic> generateEmotionReport({
    required List<String> emotionLogs,
    required int totalMessages,
    required Duration sessionDuration,
  }) {
    final emotionStats = generateEmotionStats(emotionLogs);
    final badWordCount = emotionLogs.where((log) {
      try {
        final data = jsonDecode(log);
        return data['hasBadWord'] == true;
      } catch (e) {
        return false;
      }
    }).length;

    // 주요 감정 찾기
    String? primaryEmotion;
    int maxCount = 0;
    
    for (final entry in emotionStats.entries) {
      if (entry.value > maxCount) {
        maxCount = entry.value;
        primaryEmotion = entry.key;
      }
    }

    // 감정 강도 계산
    final emotionIntensity = emotionLogs.length / totalMessages;
    
    // 개선 제안 생성
    final recommendations = <String>[];
    
    if (badWordCount > 0) {
      recommendations.add('부정적 표현 사용을 줄이고 상대방을 배려하는 마음으로 대화해보세요.');
    }
    
    if (emotionIntensity < 0.1) {
      recommendations.add('감정을 더 구체적으로 표현하여 상대방의 이해를 돕는 것이 좋습니다.');
    }
    
    if (primaryEmotion == '분노' || primaryEmotion == '불안') {
      recommendations.add('차분한 마음으로 대화를 이어가시는 것을 권장합니다.');
    }
    
    if (recommendations.isEmpty) {
      recommendations.add('전반적으로 건설적인 대화를 나누고 있습니다. 계속해서 서로를 이해하려는 마음을 유지하세요.');
    }

    return {
      'sessionDuration': sessionDuration.inMinutes,
      'totalMessages': totalMessages,
      'emotionLogs': emotionLogs.length,
      'emotionStats': emotionStats,
      'badWordCount': badWordCount,
      'primaryEmotion': primaryEmotion,
      'emotionIntensity': emotionIntensity,
      'recommendations': recommendations,
      'generatedAt': DateTime.now().toIso8601String(),
    };
  }

  // 감정 키워드 목록 반환
  static Map<String, List<String>> getEmotionKeywords() {
    return emotionKeywords;
  }

  // 부정적 표현 목록 반환
  static List<String> getBadWords() {
    return badWords;
  }

  // 감정 점수 계산 (0-100)
  static int calculateEmotionScore(List<String> emotionLogs) {
    if (emotionLogs.isEmpty) return 50; // 중립
    
    int positiveCount = 0;
    int negativeCount = 0;
    
    final positiveEmotions = ['기쁨', '감동', '사랑', '기대'];
    final negativeEmotions = ['슬픔', '분노', '불안', '실망', '혐오'];
    
    for (final log in emotionLogs) {
      try {
        final data = jsonDecode(log);
        final emotion = data['emotion'] as String?;
        
        if (emotion != null) {
          if (positiveEmotions.contains(emotion)) {
            positiveCount++;
          } else if (negativeEmotions.contains(emotion)) {
            negativeCount++;
          }
        }
      } catch (e) {
        // JSON 파싱 실패 시 무시
      }
    }
    
    final total = positiveCount + negativeCount;
    if (total == 0) return 50;
    
    return ((positiveCount / total) * 100).round();
  }
} 