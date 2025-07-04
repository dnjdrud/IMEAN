import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';

class DatabaseService {
  static Database? _database;
  static const String _databaseName = 'imean_chat.db';
  static const int _databaseVersion = 1;

  // 테이블 이름들
  static const String tableMessages = 'messages';
  static const String tableRooms = 'rooms';
  static const String tableSessions = 'sessions';
  static const String tableSyncQueue = 'sync_queue';

  // 싱글톤 패턴
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 메시지 테이블
    await db.execute('''
      CREATE TABLE $tableMessages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        message_id TEXT UNIQUE,
        room_id INTEGER NOT NULL,
        session_id INTEGER,
        user_id TEXT NOT NULL,
        content TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        role TEXT NOT NULL,
        is_ai BOOLEAN DEFAULT 0,
        is_mediation BOOLEAN DEFAULT 0,
        emotion_analysis TEXT,
        sync_status TEXT DEFAULT 'synced',
        created_at TEXT NOT NULL
      )
    ''');

    // 방 테이블
    await db.execute('''
      CREATE TABLE $tableRooms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        room_id INTEGER UNIQUE NOT NULL,
        room_name TEXT NOT NULL,
        couple_id INTEGER,
        is_active BOOLEAN DEFAULT 1,
        last_activity TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 세션 테이블
    await db.execute('''
      CREATE TABLE $tableSessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER UNIQUE NOT NULL,
        room_id INTEGER NOT NULL,
        user_a_id INTEGER NOT NULL,
        user_b_id INTEGER NOT NULL,
        topic TEXT,
        status TEXT DEFAULT 'active',
        start_time TEXT NOT NULL,
        end_time TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 동기화 큐 테이블
    await db.execute('''
      CREATE TABLE $tableSyncQueue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        action TEXT NOT NULL,
        table_name TEXT NOT NULL,
        record_id TEXT NOT NULL,
        data TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 데이터베이스 업그레이드 로직
    if (oldVersion < 2) {
      // 향후 업그레이드 시 사용
    }
  }

  // 메시지 관련 메서드들
  Future<int> insertMessage(ChatMessage message) async {
    final db = await database;
    
    final data = {
      'message_id': message.messageId,
      'room_id': message.roomId,
      'session_id': message.sessionId,
      'user_id': message.userId,
      'content': message.content,
      'timestamp': message.timestamp.toIso8601String(),
      'role': message.role,
      'is_ai': message.isAI ? 1 : 0,
      'is_mediation': message.isMediation ? 1 : 0,
      'emotion_analysis': message.emotionAnalysis != null 
          ? jsonEncode(message.emotionAnalysis) 
          : null,
      'sync_status': message.syncStatus,
      'created_at': DateTime.now().toIso8601String(),
    };

    return await db.insert(tableMessages, data);
  }

  Future<List<ChatMessage>> getMessagesForRoom(int roomId, {int? limit}) async {
    final db = await database;
    
    final query = '''
      SELECT * FROM $tableMessages 
      WHERE room_id = ? 
      ORDER BY timestamp ASC
      ${limit != null ? 'LIMIT $limit' : ''}
    ''';
    
    final List<Map<String, dynamic>> maps = await db.rawQuery(query, [roomId]);
    
    return List.generate(maps.length, (i) {
      return ChatMessage.fromMap(maps[i]);
    });
  }

  Future<void> updateMessageSyncStatus(String messageId, String status) async {
    final db = await database;
    
    await db.update(
      tableMessages,
      {'sync_status': status},
      where: 'message_id = ?',
      whereArgs: [messageId],
    );
  }

  // 방 관련 메서드들
  Future<int> insertRoom(ChatRoom room) async {
    final db = await database;
    
    final data = {
      'room_id': room.roomId,
      'room_name': room.roomName,
      'couple_id': room.coupleId,
      'is_active': room.isActive ? 1 : 0,
      'last_activity': room.lastActivity?.toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    };

    return await db.insert(tableRooms, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<ChatRoom>> getAllRooms() async {
    final db = await database;
    
    final List<Map<String, dynamic>> maps = await db.query(
      tableRooms,
      where: 'is_active = 1',
      orderBy: 'last_activity DESC',
    );
    
    return List.generate(maps.length, (i) {
      return ChatRoom.fromMap(maps[i]);
    });
  }

  Future<void> updateRoomLastActivity(int roomId) async {
    final db = await database;
    
    await db.update(
      tableRooms,
      {'last_activity': DateTime.now().toIso8601String()},
      where: 'room_id = ?',
      whereArgs: [roomId],
    );
  }

  // 세션 관련 메서드들
  Future<int> insertSession(ChatSession session) async {
    final db = await database;
    
    final data = {
      'session_id': session.sessionId,
      'room_id': session.roomId,
      'user_a_id': session.userAId,
      'user_b_id': session.userBId,
      'topic': session.topic,
      'status': session.status,
      'start_time': session.startTime.toIso8601String(),
      'end_time': session.endTime?.toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    };

    return await db.insert(tableSessions, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<ChatSession?> getCurrentSession(int roomId) async {
    final db = await database;
    
    final List<Map<String, dynamic>> maps = await db.query(
      tableSessions,
      where: 'room_id = ? AND status = ?',
      whereArgs: [roomId, 'active'],
      orderBy: 'start_time DESC',
      limit: 1,
    );
    
    if (maps.isNotEmpty) {
      return ChatSession.fromMap(maps.first);
    }
    return null;
  }

  Future<List<ChatSession>> getAllSessionsForRoom(int roomId) async {
    final db = await database;
    
    final List<Map<String, dynamic>> maps = await db.query(
      tableSessions,
      where: 'room_id = ?',
      whereArgs: [roomId],
      orderBy: 'start_time DESC',
    );
    
    return List.generate(maps.length, (i) {
      return ChatSession.fromMap(maps[i]);
    });
  }

  Future<void> updateSessionStatus(int sessionId, String status) async {
    final db = await database;
    
    await db.update(
      tableSessions,
      {
        'status': status,
        if (status == 'ended') 'end_time': DateTime.now().toIso8601String(),
      },
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }

  // 동기화 큐 관련 메서드들
  Future<int> addToSyncQueue(String action, String tableName, String recordId, Map<String, dynamic> data) async {
    final db = await database;
    
    final syncData = {
      'action': action,
      'table_name': tableName,
      'record_id': recordId,
      'data': jsonEncode(data),
      'created_at': DateTime.now().toIso8601String(),
    };

    return await db.insert(tableSyncQueue, syncData);
  }

  Future<List<SyncQueueItem>> getSyncQueue() async {
    final db = await database;
    
    final List<Map<String, dynamic>> maps = await db.query(
      tableSyncQueue,
      orderBy: 'created_at ASC',
    );
    
    return List.generate(maps.length, (i) {
      return SyncQueueItem.fromMap(maps[i]);
    });
  }

  Future<void> removeFromSyncQueue(int id) async {
    final db = await database;
    
    await db.delete(
      tableSyncQueue,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 동기화 메서드
  Future<void> syncWithServer(String token) async {
    final syncQueue = await getSyncQueue();
    
    for (final item in syncQueue) {
      try {
        // 서버에 동기화 요청
        final success = await _syncItemToServer(item, token);
        
        if (success) {
          await removeFromSyncQueue(item.id);
        }
      } catch (e) {
        print('동기화 실패: $e');
        // 실패한 항목은 나중에 다시 시도
      }
    }
  }

  Future<bool> _syncItemToServer(SyncQueueItem item, String token) async {
    // 실제 서버 동기화 로직 구현
    // 여기서는 간단히 성공으로 처리
    await Future.delayed(Duration(milliseconds: 100));
    return true;
  }

  // 데이터베이스 정리
  Future<void> clearOldData() async {
    final db = await database;
    
    // 30일 이전 데이터 삭제
    final thirtyDaysAgo = DateTime.now().subtract(Duration(days: 30));
    
    await db.delete(
      tableMessages,
      where: 'created_at < ?',
      whereArgs: [thirtyDaysAgo.toIso8601String()],
    );
    
    await db.delete(
      tableSyncQueue,
      where: 'created_at < ?',
      whereArgs: [thirtyDaysAgo.toIso8601String()],
    );
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}

// 데이터 모델들
class ChatMessage {
  final String? messageId;
  final int roomId;
  final int? sessionId;
  final String userId;
  final String content;
  final DateTime timestamp;
  final String role;
  final bool isAI;
  final bool isMediation;
  final Map<String, dynamic>? emotionAnalysis;
  final String syncStatus;

  ChatMessage({
    this.messageId,
    required this.roomId,
    this.sessionId,
    required this.userId,
    required this.content,
    required this.timestamp,
    required this.role,
    this.isAI = false,
    this.isMediation = false,
    this.emotionAnalysis,
    this.syncStatus = 'synced',
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      messageId: map['message_id'],
      roomId: map['room_id'],
      sessionId: map['session_id'],
      userId: map['user_id'],
      content: map['content'],
      timestamp: DateTime.parse(map['timestamp']),
      role: map['role'],
      isAI: map['is_ai'] == 1,
      isMediation: map['is_mediation'] == 1,
      emotionAnalysis: map['emotion_analysis'] != null 
          ? jsonDecode(map['emotion_analysis']) 
          : null,
      syncStatus: map['sync_status'] ?? 'synced',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'message_id': messageId,
      'room_id': roomId,
      'session_id': sessionId,
      'user_id': userId,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
      'role': role,
      'is_ai': isAI ? 1 : 0,
      'is_mediation': isMediation ? 1 : 0,
      'emotion_analysis': emotionAnalysis != null 
          ? jsonEncode(emotionAnalysis) 
          : null,
      'sync_status': syncStatus,
    };
  }
}

class ChatRoom {
  final int roomId;
  final String roomName;
  final int? coupleId;
  final bool isActive;
  final DateTime? lastActivity;

  ChatRoom({
    required this.roomId,
    required this.roomName,
    this.coupleId,
    this.isActive = true,
    this.lastActivity,
  });

  factory ChatRoom.fromMap(Map<String, dynamic> map) {
    return ChatRoom(
      roomId: map['room_id'],
      roomName: map['room_name'],
      coupleId: map['couple_id'],
      isActive: map['is_active'] == 1,
      lastActivity: map['last_activity'] != null 
          ? DateTime.parse(map['last_activity']) 
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'room_id': roomId,
      'room_name': roomName,
      'couple_id': coupleId,
      'is_active': isActive ? 1 : 0,
      'last_activity': lastActivity?.toIso8601String(),
    };
  }
}

class ChatSession {
  final int sessionId;
  final int roomId;
  final int userAId;
  final int userBId;
  final String? topic;
  final String status;
  final DateTime startTime;
  final DateTime? endTime;

  ChatSession({
    required this.sessionId,
    required this.roomId,
    required this.userAId,
    required this.userBId,
    this.topic,
    this.status = 'active',
    required this.startTime,
    this.endTime,
  });

  factory ChatSession.fromMap(Map<String, dynamic> map) {
    return ChatSession(
      sessionId: map['session_id'],
      roomId: map['room_id'],
      userAId: map['user_a_id'],
      userBId: map['user_b_id'],
      topic: map['topic'],
      status: map['status'],
      startTime: DateTime.parse(map['start_time']),
      endTime: map['end_time'] != null 
          ? DateTime.parse(map['end_time']) 
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'session_id': sessionId,
      'room_id': roomId,
      'user_a_id': userAId,
      'user_b_id': userBId,
      'topic': topic,
      'status': status,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
    };
  }
}

class SyncQueueItem {
  final int id;
  final String action;
  final String tableName;
  final String recordId;
  final Map<String, dynamic> data;
  final DateTime createdAt;

  SyncQueueItem({
    required this.id,
    required this.action,
    required this.tableName,
    required this.recordId,
    required this.data,
    required this.createdAt,
  });

  factory SyncQueueItem.fromMap(Map<String, dynamic> map) {
    return SyncQueueItem(
      id: map['id'],
      action: map['action'],
      tableName: map['table_name'],
      recordId: map['record_id'],
      data: jsonDecode(map['data']),
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'action': action,
      'table_name': tableName,
      'record_id': recordId,
      'data': jsonEncode(data),
      'created_at': createdAt.toIso8601String(),
    };
  }
} 