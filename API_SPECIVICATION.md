# I-Mean AI Chat API 명세서

## 목차
1. [인증 API](#인증-api)
2. [채팅방 API](#채팅방-api)
3. [세션 API](#세션-api)
4. [감정분석 API](#감정분석-api)
5. [채팅 API](#채팅-api)
6. [WebSocket API](#websocket-api)

---

## 인증 API

### 1. POST `/auth/member/register`
- **설명:** 회원가입
- **Request Body:**
  ```json
  {
    "memberEmail": "user@example.com",
    "memberPass": "password123",
    "memberNickName": "사용자명",
    "memberPhone": "010-1234-5678"
  }
  ```
- **Response (200):**
  ```json
  {
    "success": true,
    "message": "회원가입이 완료되었습니다. 이메일을 확인하여 인증을 완료해주세요.",
    "data": {
      "memberId": 1,
      "memberEmail": "user@example.com",
      "memberNickName": "사용자명",
      "isEmailVerified": false
    }
  }
  ```
- **에러:**
  - 400: 이미 등록된 이메일
  - 500: 이메일 발송 실패 또는 서버 오류

### 2. POST `/auth/member/login`
- **설명:** 로그인
- **Request Body:**
  ```json
  {
    "memberEmail": "user@example.com",
    "memberPass": "password123"
  }
  ```
- **Response (200):**
  ```json
  {
    "success": true,
    "message": "로그인 성공",
    "data": {
      "access_token": "eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9...",
      "token_type": "bearer",
      "member": {
        "memberId": 1,
        "memberCode": "abc123def456",
        "memberEmail": "user@example.com",
        "memberNickName": "사용자명",
        "memberPhone": "010-1234-5678",
        "coupleStatus": "SINGLE",
        "coupleId": null,
        "memberRole": "USER",
        "isEmailVerified": true
      }
    }
  }
  ```
- **에러:**
  - 400: 이메일 또는 비밀번호 누락
  - 401: 잘못된 이메일 또는 비밀번호
  - 403: 이메일 미인증

### 3. POST `/auth/logout`
- **설명:** 로그아웃
- **Response (200):**
  ```json
  {
    "success": true,
    "message": "로그아웃되었습니다"
  }
  ```

### 4. GET `/auth/member/me`
- **설명:** 현재 사용자 정보 조회
- **Headers:** `Authorization: Bearer {token}`
- **Response (200):**
  ```json
  {
    "success": true,
    "message": "사용자 정보 조회 성공",
    "data": {
      "memberId": 1,
      "memberCode": "abc123def456",
      "memberEmail": "user@example.com",
      "memberNickName": "사용자명",
      "memberPhone": "010-1234-5678",
      "coupleStatus": "COUPLE",
      "coupleId": 1,
      "memberRole": "USER",
      "isEmailVerified": true
    }
  }
  ```

### 5. POST `/auth/couple/register`
- **설명:** 커플 등록
- **Request Body:**
  ```json
  {
    "memberId": 1,
    "coupleCode": "COUPLE123"
  }
  ```
- **Response (200):**
  ```json
  {
    "success": true,
    "message": "커플 등록이 완료되었습니다",
    "data": {
      "coupleId": 1,
      "memberA": {
        "memberId": 1,
        "memberNickName": "사용자A"
      },
      "memberB": {
        "memberId": 2,
        "memberNickName": "사용자B"
      }
    }
  }
  ```

### 6. GET `/auth/verify-email`
- **설명:** 이메일 인증
- **Query Parameters:**
  - `token`: 인증 토큰
- **Response (200):**
  ```json
  {
    "success": true,
    "message": "이메일 인증이 완료되었습니다"
  }
  ```

### 7. POST `/auth/resend-verification`
- **설명:** 인증 이메일 재발송
- **Request Body:**
  ```json
  {
    "email": "user@example.com"
  }
  ```
- **Response (200):**
  ```json
  {
    "success": true,
    "message": "인증 이메일이 재발송되었습니다"
  }
  ```

### 8. GET `/auth/check-verification/{email}`
- **설명:** 이메일 인증 상태 확인
- **Response (200):**
  ```json
  {
    "isVerified": true
  }
  ```

---

## 채팅방 API

### 1. POST `/rooms/`
- **설명:** 채팅방 생성
- **Headers:** `Authorization: Bearer {token}`
- **Request Body:**
  ```json
  {
    "room_name": "우리의 대화방",
    "couple_id": 1
  }
  ```
- **Response (200):**
  ```json
  {
    "room_id": 1,
    "room_name": "우리의 대화방",
    "couple_id": 1,
    "created_at": "2024-07-04T10:00:00.000Z"
  }
  ```
- **에러:**
  - 403: 커플 관계가 아니거나 권한 없음
  - 400: 이미 존재하는 채팅방

### 2. GET `/rooms/`
- **설명:** 사용자의 채팅방 목록 조회
- **Headers:** `Authorization: Bearer {token}`
- **Response (200):**
  ```json
  [
    {
      "room_id": 1,
      "room_name": "우리의 대화방",
      "couple_id": 1,
      "created_at": "2024-07-04T10:00:00.000Z"
    }
  ]
  ```

### 3. GET `/rooms/{room_id}`
- **설명:** 특정 채팅방 정보 조회
- **Headers:** `Authorization: Bearer {token}`
- **Path Parameters:**
  - `room_id`: 채팅방 ID
- **Response (200):**
  ```json
  {
    "room_id": 1,
    "room_name": "우리의 대화방",
    "couple_id": 1,
    "created_at": "2024-07-04T10:00:00.000Z"
  }
  ```
- **에러:**
  - 404: 채팅방을 찾을 수 없음

---

## 세션 API

### 1. POST `/sessions/`
- **설명:** 새로운 대화 세션 생성
- **Headers:** `Authorization: Bearer {token}`
- **Request Body:**
  ```json
  {
    "room_id": 1,
    "topic": "topic_1_situation"
  }
  ```
- **Response (200):**
  ```json
  {
    "session_id": 1,
    "room_id": 1,
    "user_a_id": 1,
    "user_b_id": 2,
    "topic": "topic_1_situation",
    "start_time": "2024-07-04T10:00:00.000Z",
    "end_time": null,
    "is_active": true,
    "extension_used": false
  }
  ```

### 2. GET `/sessions/`
- **설명:** 사용자의 세션 목록 조회
- **Headers:** `Authorization: Bearer {token}`
- **Response (200):**
  ```json
  [
    {
      "session_id": 1,
      "room_id": 1,
      "user_a_id": 1,
      "user_b_id": 2,
      "topic": "topic_1_situation",
      "start_time": "2024-07-04T10:00:00.000Z",
      "end_time": "2024-07-04T10:30:00.000Z",
      "is_active": false,
      "extension_used": true
    }
  ]
  ```

### 3. GET `/sessions/{session_id}`
- **설명:** 특정 세션 정보 조회
- **Headers:** `Authorization: Bearer {token}`
- **Path Parameters:**
  - `session_id`: 세션 ID
- **Response (200):**
  ```json
  {
    "session_id": 1,
    "room_id": 1,
    "user_a_id": 1,
    "user_b_id": 2,
    "topic": "topic_1_situation",
    "start_time": "2024-07-04T10:00:00.000Z",
    "end_time": null,
    "is_active": true,
    "extension_used": false
  }
  ```

### 4. GET `/sessions/{session_id}/messages`
- **설명:** 세션의 메시지 목록 조회
- **Headers:** `Authorization: Bearer {token}`
- **Path Parameters:**
  - `session_id`: 세션 ID
- **Response (200):**
  ```json
  [
    {
      "message_id": 1,
      "session_id": 1,
      "room_id": 1,
      "sender_id": 1,
      "is_ai_message": false,
      "content": "안녕하세요",
      "timestamp": "2024-07-04T10:00:00.000Z"
    }
  ]
  ```

### 5. PUT `/sessions/{session_id}/end`
- **설명:** 세션 종료
- **Headers:** `Authorization: Bearer {token}`
- **Path Parameters:**
  - `session_id`: 세션 ID
- **Response (200):**
  ```json
  {
    "session_id": 1,
    "room_id": 1,
    "user_a_id": 1,
    "user_b_id": 2,
    "topic": "topic_1_situation",
    "start_time": "2024-07-04T10:00:00.000Z",
    "end_time": "2024-07-04T10:30:00.000Z",
    "is_active": false,
    "extension_used": true
  }
  ```

### 6. PUT `/sessions/{session_id}/extend`
- **설명:** 세션 연장
- **Headers:** `Authorization: Bearer {token}`
- **Path Parameters:**
  - `session_id`: 세션 ID
- **Response (200):**
  ```json
  {
    "session_id": 1,
    "room_id": 1,
    "user_a_id": 1,
    "user_b_id": 2,
    "topic": "topic_1_situation",
    "start_time": "2024-07-04T10:00:00.000Z",
    "end_time": null,
    "is_active": true,
    "extension_used": true
  }
  ```

### 7. POST `/sessions/{session_id}/respond`
- **설명:** 세션 질문에 대한 응답
- **Headers:** `Authorization: Bearer {token}`
- **Path Parameters:**
  - `session_id`: 세션 ID
- **Request Body:**
  ```json
  {
    "response_value": "extend_yes"
  }
  ```
- **Response (200):**
  ```json
  {
    "success": true,
    "message": "응답이 기록되었습니다"
  }
  ```

### 8. WebSocket `/sessions/ws/{room_id}/{user_id}`
- **설명:** 세션 WebSocket 연결
- **Path Parameters:**
  - `room_id`: 채팅방 ID
  - `user_id`: 사용자 ID
- **Query Parameters:**
  - `token`: JWT 토큰

---

## 감정분석 API

### 1. POST `/emotion/analyze`
- **설명:** 메시지의 감정 및 부정적 표현 분석
- **Request Body:**
  ```json
  {
    "message": "오늘 정말 기분이 좋아요!",
    "room_id": 1,
    "user_id": "1"
  }
  ```
- **Response (200):**
  ```json
  {
    "emotion": "기쁨",
    "bad_words": [],
    "needs_mediation": false
  }
  ```

### 2. GET `/emotion/keywords`
- **설명:** 감정 키워드 목록 반환
- **Response (200):**
  ```json
  {
    "emotion_keywords": ["기쁨", "슬픔", "화남", "사랑", "감사"]
  }
  ```

### 3. GET `/emotion/bad-words`
- **설명:** 부정적 표현 목록 반환
- **Response (200):**
  ```json
  {
    "bad_words": ["바보", "멍청이", "싫어"]
  }
  ```

### 4. GET `/emotion/emotions/{room_id}`
- **설명:** 방의 최근 감정 메시지 로그 조회
- **Path Parameters:**
  - `room_id`: 채팅방 ID
- **Response (200):**
  ```json
  [
    {
      "message_id": 1,
      "content": "오늘 정말 기분이 좋아요!",
      "emotion": "기쁨",
      "bad_words": [],
      "timestamp": "2024-07-04T10:00:00.000Z"
    }
  ]
  ```

### 5. GET `/emotion/stats/{room_id}`
- **설명:** 방의 감정 통계 조회
- **Path Parameters:**
  - `room_id`: 채팅방 ID
- **Response (200):**
  ```json
  {
    "room_id": 1,
    "emotion_stats": {
      "기쁨": 3,
      "슬픔": 2
    },
    "bad_word_count": 1,
    "total_analyzed_messages": 5
  }
  ```

---

## 채팅 API

### 1. GET `/chat/sessions/{room_id}`
- **설명:** 방의 세션 ID 목록 조회
- **Path Parameters:**
  - `room_id`: 채팅방 ID
- **Response (200):**
  ```json
  [1, 2, 3]
  ```

### 2. GET `/chat/logs/{session_id}`
- **설명:** 세션의 채팅 로그 조회
- **Path Parameters:**
  - `session_id`: 세션 ID
- **Response (200):**
  ```json
  [
    {
      "role": "user",
      "speaker": "사용자A",
      "content": "안녕하세요",
      "timestamp": "2024-07-04T10:00:00.000Z"
    }
  ]
  ```

---

## WebSocket API

### WebSocket `/websocket/chat/{room_id}/{user_id}`
- **설명:** 실시간 채팅 WebSocket 연결
- **Path Parameters:**
  - `room_id`: 채팅방 ID
  - `user_id`: 사용자 ID

#### 메시지 타입

##### 1. ping/pong
```json
// 클라이언트 → 서버
{
  "type": "ping"
}

// 서버 → 클라이언트
{
  "type": "pong"
}
```

##### 2. 일반 메시지
```json
// 클라이언트 → 서버
{
  "type": "message",
  "session_id": 1,
  "content": "안녕하세요"
}

// 서버 → 클라이언트 (브로드캐스트)
{
  "type": "message",
  "session_id": 1,
  "user_id": 1,
  "username": "사용자A",
  "content": "안녕하세요",
  "timestamp": "2024-07-04T10:00:00.000Z"
}
```

##### 3. 세션 액션
```json
// 클라이언트 → 서버
{
  "type": "session_action",
  "session_id": 1,
  "action_value": "extend_yes"
}
```

##### 4. 세션 시작
```json
// 클라이언트 → 서버
{
  "type": "initiate_session",
  "topic": "topic_1_situation"
}
```

##### 5. 시스템 메시지
```json
// 서버 → 클라이언트
{
  "type": "system_message",
  "session_id": 1,
  "content": "대화 시간이 종료되었습니다."
}
```

##### 6. 질문 메시지
```json
// 서버 → 클라이언트
{
  "type": "question",
  "session_id": 1,
  "question": "계속하시겠습니까?",
  "options": [
    {
      "text": "네. 아직 시간이 필요합니다",
      "value": "extend_yes"
    },
    {
      "text": "아니오. 넘어가겠습니다",
      "value": "extend_no"
    }
  ]
}
```

##### 7. 에러 메시지
```json
// 서버 → 클라이언트
{
  "type": "error",
  "message": "유효하지 않은 세션입니다."
}
```

---

## 공통 사항

### 인증
- 대부분의 API는 JWT 토큰 인증이 필요합니다
- 헤더에 `Authorization: Bearer {token}` 형식으로 토큰을 포함해야 합니다

### 에러 응답
```json
{
  "detail": "에러 메시지"
}
```

### 상태 코드
- 200: 성공
- 400: 잘못된 요청
- 401: 인증 실패
- 403: 권한 없음
- 404: 리소스를 찾을 수 없음
- 500: 서버 내부 오류

### 데이터 형식
- 모든 날짜는 ISO 8601 형식 (`YYYY-MM-DDTHH:mm:ss.sssZ`)
- 모든 ID는 정수형
- JSON 응답은 UTF-8 인코딩