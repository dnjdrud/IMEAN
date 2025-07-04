import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/emotion_service.dart';
import '../app/theme.dart';

class EmotionReportScreen extends StatefulWidget {
  final int roomId;
  final String token;
  final List<ChatMessage> messages;

  const EmotionReportScreen({
    Key? key,
    required this.roomId,
    required this.token,
    required this.messages,
  }) : super(key: key);

  @override
  State<EmotionReportScreen> createState() => _EmotionReportScreenState();
}

class _EmotionReportScreenState extends State<EmotionReportScreen> {
  late EmotionAnalysisSummary _summary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _analyzeMessages();
  }

  void _analyzeMessages() {
    setState(() {
      _isLoading = true;
    });

    // 분석 작업을 비동기로 처리
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _summary = _generateEmotionSummary();
        _isLoading = false;
      });
    });
  }

  EmotionAnalysisSummary _generateEmotionSummary() {
    final userMessages = widget.messages
        .where((msg) => msg.userId != 'AI' && msg.userId != 'AI_Mediation')
        .toList();
    
    final aiResponses = widget.messages
        .where((msg) => msg.userId == 'AI')
        .toList();
    
    final mediationMessages = widget.messages
        .where((msg) => msg.userId == 'AI_Mediation')
        .toList();

    // 감정 키워드 통계
    final emotionKeywords = <String, int>{};
    final badWords = <String, int>{};
    
    for (final message in userMessages) {
      final emotionKeyword = EmotionService.detectEmotionKeyword(message.content);
      if (emotionKeyword != null) {
        emotionKeywords[emotionKeyword] = (emotionKeywords[emotionKeyword] ?? 0) + 1;
      }
      
      final badWord = EmotionService.detectBadWord(message.content);
      if (badWord != null) {
        badWords[badWord] = (badWords[badWord] ?? 0) + 1;
      }
    }

    return EmotionAnalysisSummary(
      totalMessages: userMessages.length,
      aiResponses: aiResponses.length,
      mediationMessages: mediationMessages.length,
      emotionKeywords: emotionKeywords,
      badWords: badWords,
      topEmotions: _getTopEmotions(emotionKeywords),
      sessionDuration: _calculateSessionDuration(),
      averageResponseTime: _calculateAverageResponseTime(),
    );
  }

  List<EmotionStat> _getTopEmotions(Map<String, int> emotionKeywords) {
    final sorted = emotionKeywords.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sorted.take(5).map((entry) => 
      EmotionStat(emotion: entry.key, count: entry.value)
    ).toList();
  }

  Duration _calculateSessionDuration() {
    if (widget.messages.isEmpty) return Duration.zero;
    
    final firstMessage = widget.messages.first;
    final lastMessage = widget.messages.last;
    
    return lastMessage.timestamp.difference(firstMessage.timestamp);
  }

  double _calculateAverageResponseTime() {
    final aiMessages = widget.messages
        .where((msg) => msg.userId == 'AI' || msg.userId == 'AI_Mediation')
        .toList();
    
    if (aiMessages.isEmpty) return 0.0;
    
    double totalTime = 0.0;
    int responseCount = 0;
    
    for (int i = 0; i < widget.messages.length - 1; i++) {
      final currentMsg = widget.messages[i];
      final nextMsg = widget.messages[i + 1];
      
      if (currentMsg.userId != 'AI' && currentMsg.userId != 'AI_Mediation' &&
          (nextMsg.userId == 'AI' || nextMsg.userId == 'AI_Mediation')) {
        final responseTime = nextMsg.timestamp.difference(currentMsg.timestamp);
        totalTime += responseTime.inSeconds;
        responseCount++;
      }
    }
    
    return responseCount > 0 ? totalTime / responseCount : 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FFF8),
      appBar: AppBar(
        title: const Text('감정 분석 리포트', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF6CB48C),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareReport,
            tooltip: '리포트 공유',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6CB48C)),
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
                  
                  // 요약 카드
                  _buildSummaryCard(),
                  const SizedBox(height: 20),
                  
                  // 감정 키워드 차트
                  _buildEmotionChartCard(),
                  const SizedBox(height: 20),
                  
                  // AI 응답 분석
                  _buildAIResponseCard(),
                  const SizedBox(height: 20),
                  
                  // 세션 통계
                  _buildSessionStatsCard(),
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
                  Icons.analytics,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '감정 분석 리포트',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '대화 중 감정 상태를 분석한 결과입니다',
                      style: TextStyle(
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

  Widget _buildSummaryCard() {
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
                child: const Icon(Icons.summarize, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '세션 요약',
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
                  '총 메시지',
                  '${_summary.totalMessages}',
                  Icons.message,
                  const Color(0xFF2196F3),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  'AI 응답',
                  '${_summary.aiResponses}',
                  Icons.psychology,
                  const Color(0xFF4CAF50),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  '중재',
                  '${_summary.mediationMessages}',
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

  Widget _buildEmotionChartCard() {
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
          
          if (_summary.topEmotions.isNotEmpty) ...[
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: _summary.topEmotions.first.count.toDouble() * 1.2,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() < _summary.topEmotions.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                _summary.topEmotions[value.toInt()].emotion,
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
                  barGroups: _summary.topEmotions.asMap().entries.map((entry) {
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value.count.toDouble(),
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
          ] else ...[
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
          
          if (_summary.badWords.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning, color: Colors.red.shade700, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        '감지된 부정적 표현',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: _summary.badWords.entries.map((entry) =>
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Text(
                          '${entry.key} (${entry.value})',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ).toList(),
                  ),
                ],
              ),
            ),
          ],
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
                  '평균 응답 시간',
                  '${_summary.averageResponseTime.toStringAsFixed(1)}초',
                  Icons.timer,
                  const Color(0xFF9C27B0),
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  '감정 응답',
                  '${_summary.aiResponses}',
                  Icons.emoji_emotions,
                  const Color(0xFF2196F3),
                ),
              ),
            ],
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
                child: const Icon(Icons.timeline, color: Color(0xFF6CB48C)),
              ),
              const SizedBox(width: 12),
              const Text(
                '세션 통계',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildStatItem(
            '세션 시간',
            _formatDuration(_summary.sessionDuration),
            Icons.access_time,
            const Color(0xFF3F51B5),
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
    
    if (_summary.badWords.isNotEmpty) {
      recommendations.add('부정적 표현 사용을 줄이고 상대방을 배려하는 마음으로 대화해보세요.');
    }
    
    if (_summary.topEmotions.isNotEmpty) {
      recommendations.add('감정을 더 구체적으로 표현하여 상대방의 이해를 돕는 것이 좋습니다.');
    }
    
    if (_summary.mediationMessages > 0) {
      recommendations.add('중재가 필요한 상황이 있었습니다. 차분한 마음으로 대화를 이어가세요.');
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

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    if (hours > 0) {
      return '${hours}시간 ${minutes}분';
    } else {
      return '${minutes}분';
    }
  }

  void _shareReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('리포트 공유 기능은 추후 구현 예정입니다.'),
        backgroundColor: const Color(0xFF6CB48C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

class EmotionAnalysisSummary {
  final int totalMessages;
  final int aiResponses;
  final int mediationMessages;
  final Map<String, int> emotionKeywords;
  final Map<String, int> badWords;
  final List<EmotionStat> topEmotions;
  final Duration sessionDuration;
  final double averageResponseTime;

  EmotionAnalysisSummary({
    required this.totalMessages,
    required this.aiResponses,
    required this.mediationMessages,
    required this.emotionKeywords,
    required this.badWords,
    required this.topEmotions,
    required this.sessionDuration,
    required this.averageResponseTime,
  });
}

class EmotionStat {
  final String emotion;
  final int count;

  EmotionStat({
    required this.emotion,
    required this.count,
  });
}

class ChatMessage {
  final String userId;
  final String content;
  final DateTime timestamp;
  final String role;
  final Map<String, dynamic>? emotionAnalysis;
  final bool isAI;
  final bool isMediation;

  ChatMessage({
    required this.userId,
    required this.content,
    required this.timestamp,
    required this.role,
    this.emotionAnalysis,
    this.isAI = false,
    this.isMediation = false,
  });
} 