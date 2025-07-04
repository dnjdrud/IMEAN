import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../services/emotion_service.dart';
import '../app/theme.dart';
import 'package:fl_chart/fl_chart.dart';

class SessionAnalyticsScreen extends StatefulWidget {
  final int roomId;
  final String token;

  const SessionAnalyticsScreen({
    Key? key,
    required this.roomId,
    required this.token,
  }) : super(key: key);

  @override
  State<SessionAnalyticsScreen> createState() => _SessionAnalyticsScreenState();
}

class _SessionAnalyticsScreenState extends State<SessionAnalyticsScreen> {
  final DatabaseService _databaseService = DatabaseService();
  
  List<ChatSession> _sessions = [];
  List<ChatMessage> _messages = [];
  SessionAnalytics? _analytics;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSessionData();
  }

  Future<void> _loadSessionData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 세션 데이터 로드
      final sessions = await _databaseService.getAllSessionsForRoom(widget.roomId);
      final messages = await _databaseService.getMessagesForRoom(widget.roomId);
      
      setState(() {
        _sessions = sessions;
        _messages = messages;
        _analytics = _calculateAnalytics(sessions, messages);
      });
    } catch (e) {
      print('세션 데이터 로드 실패: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  SessionAnalytics _calculateAnalytics(List<ChatSession> sessions, List<ChatMessage> messages) {
    if (sessions.isEmpty || messages.isEmpty) {
      return SessionAnalytics.empty();
    }

    // 기본 통계
    final totalSessions = sessions.length;
    final totalMessages = messages.length;
    final totalDuration = sessions.fold<Duration>(
      Duration.zero,
      (total, session) => total + (session.endTime?.difference(session.startTime) ?? Duration.zero),
    );

    // 감정 분석
    final emotionStats = <String, int>{};
    final badWordStats = <String, int>{};
    
    for (final message in messages) {
      if (!message.isAI) {
        final emotionKeyword = EmotionService.detectEmotionKeyword(message.content);
        if (emotionKeyword != null) {
          emotionStats[emotionKeyword] = (emotionStats[emotionKeyword] ?? 0) + 1;
        }
        
        final badWord = EmotionService.detectBadWord(message.content);
        if (badWord != null) {
          badWordStats[badWord] = (badWordStats[badWord] ?? 0) + 1;
        }
      }
    }

    // AI 응답 통계
    final aiResponses = messages.where((msg) => msg.isAI).length;
    final mediationMessages = messages.where((msg) => msg.isMediation).length;

    // 세션별 통계
    final sessionStats = sessions.map((session) {
      final sessionMessages = messages.where((msg) => msg.sessionId == session.sessionId).toList();
      return SessionStat(
        sessionId: session.sessionId,
        topic: session.topic ?? 'Unknown',
        messageCount: sessionMessages.length,
        duration: session.endTime?.difference(session.startTime) ?? Duration.zero,
        emotionCount: sessionMessages.where((msg) => 
          EmotionService.detectEmotionKeyword(msg.content) != null
        ).length,
        badWordCount: sessionMessages.where((msg) => 
          EmotionService.detectBadWord(msg.content) != null
        ).length,
      );
    }).toList();

    return SessionAnalytics(
      totalSessions: totalSessions,
      totalMessages: totalMessages,
      totalDuration: totalDuration,
      averageSessionDuration: Duration(
        milliseconds: totalDuration.inMilliseconds ~/ totalSessions,
      ),
      averageMessagesPerSession: totalMessages / totalSessions,
      emotionStats: emotionStats,
      badWordStats: badWordStats,
      aiResponseCount: aiResponses,
      mediationCount: mediationMessages,
      sessionStats: sessionStats,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FFF8),
      appBar: AppBar(
        title: const Text('세션 분석', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF6CB48C),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSessionData,
            tooltip: '새로고침',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6CB48C)),
              ),
            )
          : _analytics == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.analytics_outlined,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '분석 데이터가 없습니다.',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 헤더
                      _buildHeader(),
                      const SizedBox(height: 24),
                      
                      // 전체 통계 카드
                      _buildOverallStatsCard(),
                      const SizedBox(height: 20),
                      
                      // 감정 분석 차트
                      _buildEmotionChart(),
                      const SizedBox(height: 20),
                      
                      // 세션별 통계
                      _buildSessionStatsCard(),
                      const SizedBox(height: 20),
                      
                      // AI 응답 분석
                      _buildAIResponseCard(),
                      const SizedBox(height: 20),
                      
                      // 개선 제안
                      _buildRecommendationsCard(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6CB48C), Color(0xFF4CAF50)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.timeline,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '세션 분석 리포트',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '총 ${_analytics?.totalSessions ?? 0}개 세션의 종합 분석 결과입니다',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverallStatsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.analytics, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '전체 통계',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  '총 세션',
                  '${_analytics?.totalSessions ?? 0}',
                  Icons.schedule,
                  const Color(0xFF2196F3),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  '총 메시지',
                  '${_analytics?.totalMessages ?? 0}',
                  Icons.message,
                  const Color(0xFF4CAF50),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  '총 시간',
                  _formatDuration(_analytics?.totalDuration ?? Duration.zero),
                  Icons.access_time,
                  const Color(0xFFFF9800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  '평균 세션',
                  _formatDuration(_analytics?.averageSessionDuration ?? Duration.zero),
                  Icons.timer,
                  const Color(0xFF9C27B0),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  '평균 메시지',
                  '${(_analytics?.averageMessagesPerSession ?? 0).toStringAsFixed(1)}',
                  Icons.chat_bubble,
                  const Color(0xFF607D8B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmotionChart() {
    if (_analytics?.emotionStats.isEmpty ?? true) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6CB48C).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.emoji_emotions, color: Color(0xFF6CB48C)),
                ),
                const SizedBox(width: 12),
                const Text(
                  '감정 분석',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              height: 100,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  '감지된 감정 키워드가 없습니다.',
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final sortedEmotions = _analytics!.emotionStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topEmotions = sortedEmotions.take(5).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.emoji_emotions, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '감정 분석',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: topEmotions.first.value.toDouble() * 1.2,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() < topEmotions.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              topEmotions[value.toInt()].key,
                              style: const TextStyle(fontSize: 12),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(fontSize: 12),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: topEmotions.asMap().entries.map((entry) {
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: entry.value.value.toDouble(),
                        color: const Color(0xFF6CB48C),
                        width: 20,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionStatsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.list, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '세션별 통계',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...(_analytics?.sessionStats ?? []).map((session) => 
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF6CB48C).withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF6CB48C).withOpacity(0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          session.topic,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6CB48C),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '세션 ${session.sessionId}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSessionStatItem(
                          '메시지',
                          '${session.messageCount}',
                          Icons.message,
                        ),
                      ),
                      Expanded(
                        child: _buildSessionStatItem(
                          '시간',
                          _formatDuration(session.duration),
                          Icons.timer,
                        ),
                      ),
                      Expanded(
                        child: _buildSessionStatItem(
                          '감정',
                          '${session.emotionCount}',
                          Icons.emoji_emotions,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIResponseCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.psychology, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                'AI 응답 분석',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'AI 응답',
                  '${_analytics?.aiResponseCount ?? 0}',
                  Icons.psychology,
                  const Color(0xFF2196F3),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  '중재 메시지',
                  '${_analytics?.mediationCount ?? 0}',
                  Icons.mediation,
                  const Color(0xFFFF9800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6CB48C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.lightbulb, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '개선 제안',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ..._generateRecommendations().map((recommendation) =>
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF6CB48C).withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF6CB48C).withOpacity(0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6CB48C),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      recommendation,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _generateRecommendations() {
    final recommendations = <String>[];
    
    if (_analytics?.badWordStats.isNotEmpty ?? false) {
      recommendations.add('부정적 표현 사용을 줄이고 상대방을 배려하는 마음으로 대화해보세요.');
    }
    
    if (_analytics?.emotionStats.isNotEmpty ?? false) {
      recommendations.add('감정을 더 구체적으로 표현하여 상대방의 이해를 돕는 것이 좋습니다.');
    }
    
    if ((_analytics?.mediationCount ?? 0) > 0) {
      recommendations.add('중재가 필요한 상황이 있었습니다. 차분한 마음으로 대화를 이어가세요.');
    }
    
    if ((_analytics?.averageSessionDuration.inMinutes ?? 0) < 10) {
      recommendations.add('세션 시간이 짧습니다. 더 깊이 있는 대화를 위해 시간을 충분히 가져보세요.');
    }
    
    if (recommendations.isEmpty) {
      recommendations.add('전반적으로 건설적인 대화를 나누고 있습니다. 계속해서 서로를 이해하려는 마음을 유지하세요.');
    }
    
    return recommendations;
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildSessionStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF6CB48C), size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF6CB48C),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.grey,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    if (hours > 0) {
      return '${hours}시간 ${minutes}분';
    } else {
      return '${minutes}분';
    }
  }
}

class SessionAnalytics {
  final int totalSessions;
  final int totalMessages;
  final Duration totalDuration;
  final Duration averageSessionDuration;
  final double averageMessagesPerSession;
  final Map<String, int> emotionStats;
  final Map<String, int> badWordStats;
  final int aiResponseCount;
  final int mediationCount;
  final List<SessionStat> sessionStats;

  SessionAnalytics({
    required this.totalSessions,
    required this.totalMessages,
    required this.totalDuration,
    required this.averageSessionDuration,
    required this.averageMessagesPerSession,
    required this.emotionStats,
    required this.badWordStats,
    required this.aiResponseCount,
    required this.mediationCount,
    required this.sessionStats,
  });

  factory SessionAnalytics.empty() {
    return SessionAnalytics(
      totalSessions: 0,
      totalMessages: 0,
      totalDuration: Duration.zero,
      averageSessionDuration: Duration.zero,
      averageMessagesPerSession: 0,
      emotionStats: {},
      badWordStats: {},
      aiResponseCount: 0,
      mediationCount: 0,
      sessionStats: [],
    );
  }
}

class SessionStat {
  final int sessionId;
  final String topic;
  final int messageCount;
  final Duration duration;
  final int emotionCount;
  final int badWordCount;

  SessionStat({
    required this.sessionId,
    required this.topic,
    required this.messageCount,
    required this.duration,
    required this.emotionCount,
    required this.badWordCount,
  });
}

class ChatSession {
  final int sessionId;
  final DateTime startTime;
  final DateTime? endTime;
  final String? topic;

  ChatSession({
    required this.sessionId,
    required this.startTime,
    this.endTime,
    this.topic,
  });
}

class ChatMessage {
  final int sessionId;
  final String content;
  final bool isAI;
  final bool isMediation;

  ChatMessage({
    required this.sessionId,
    required this.content,
    this.isAI = false,
    this.isMediation = false,
  });
} 