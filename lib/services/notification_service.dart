import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    // 권한 요청
    await _requestPermissions();

    // Android 설정
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    // iOS 설정
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _isInitialized = true;
    print('알림 서비스 초기화 완료');
  }

  Future<void> _requestPermissions() async {
    final status = await Permission.notification.request();
    if (status.isDenied) {
      print('알림 권한이 거부되었습니다.');
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    // 알림 탭 처리
    print('알림 탭됨: ${response.payload}');
    // 여기서 특정 화면으로 네비게이션 처리 가능
  }

  // 새 메시지 알림
  Future<void> showNewMessageNotification({
    required String title,
    required String body,
    required int roomId,
    String? payload,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'chat_messages',
      '채팅 메시지',
      channelDescription: '새로운 채팅 메시지 알림',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      roomId, // 고유 ID로 roomId 사용
      title,
      body,
      details,
      payload: payload,
    );
  }

  // AI 응답 알림
  Future<void> showAIResponseNotification({
    required String body,
    required int roomId,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'ai_responses',
      'AI 응답',
      channelDescription: 'AI 상담사의 응답 알림',
      importance: Importance.normal,
      priority: Priority.normal,
      showWhen: true,
      enableVibration: false,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      roomId + 1000, // AI 응답용 고유 ID
      'AI 상담사',
      body,
      details,
    );
  }

  // 중재 메시지 알림
  Future<void> showMediationNotification({
    required String body,
    required int roomId,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'mediation_messages',
      '중재 메시지',
      channelDescription: '중재 메시지 알림',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
      color: Color(0xFFFF6B35), // 주황색
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      roomId + 2000, // 중재 메시지용 고유 ID
      '중재 메시지',
      body,
      details,
    );
  }

  // 세션 시작 알림
  Future<void> showSessionStartNotification({
    required int roomId,
    required String topic,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'session_start',
      '세션 시작',
      channelDescription: '상담 세션 시작 알림',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
      color: Color(0xFF4CAF50), // 초록색
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      roomId + 3000, // 세션 시작용 고유 ID
      '상담 세션 시작',
      '새로운 상담 세션이 시작되었습니다.\n주제: $topic',
      details,
    );
  }

  // 커플 연결 알림
  Future<void> showCoupleConnectedNotification({
    required String partnerName,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'couple_connected',
      '커플 연결',
      channelDescription: '커플 연결 완료 알림',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
      color: Color(0xFFE91E63), // 분홍색
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      9999, // 커플 연결용 고유 ID
      '커플 연결 완료',
      '$partnerName님과 연결되었습니다!',
      details,
    );
  }

  // 예약된 알림 (세션 리마인더 등)
  Future<void> scheduleSessionReminder({
    required int id,
    required DateTime scheduledDate,
    required String title,
    required String body,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'session_reminder',
      '세션 리마인더',
      channelDescription: '상담 세션 리마인더',
      importance: Importance.normal,
      priority: Priority.normal,
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      details,
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // 특정 알림 취소
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  // 모든 알림 취소
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  // 특정 채널의 모든 알림 취소
  Future<void> cancelChannelNotifications(String channelId) async {
    await _notifications.cancelAll();
  }

  // 알림 권한 상태 확인
  Future<bool> hasNotificationPermission() async {
    final status = await Permission.notification.status;
    return status.isGranted;
  }

  // 알림 설정으로 이동
  Future<void> openNotificationSettings() async {
    await openAppSettings();
  }

  void dispose() {
    // 리소스 정리
  }
}

// 알림 타입 열거형
enum NotificationType {
  newMessage,
  aiResponse,
  mediation,
  sessionStart,
  coupleConnected,
  sessionReminder,
}

// 알림 데이터 모델
class NotificationData {
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic>? payload;
  final DateTime? scheduledDate;

  NotificationData({
    required this.type,
    required this.title,
    required this.body,
    this.payload,
    this.scheduledDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type.toString(),
      'title': title,
      'body': body,
      'payload': payload,
      'scheduledDate': scheduledDate?.toIso8601String(),
    };
  }

  factory NotificationData.fromMap(Map<String, dynamic> map) {
    return NotificationData(
      type: NotificationType.values.firstWhere(
        (e) => e.toString() == map['type'],
      ),
      title: map['title'],
      body: map['body'],
      payload: map['payload'],
      scheduledDate: map['scheduledDate'] != null 
          ? DateTime.parse(map['scheduledDate']) 
          : null,
    );
  }
} 