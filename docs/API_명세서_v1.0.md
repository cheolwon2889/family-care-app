# API 명세서 v1.0 — 가족케어 (시니어 올인원 가족 케어 앱)

> - **Base URL (로컬 개발)**: `http://localhost:4000`
> - **인증 방식 (1차 MVP)**:
>   - 어르신: 회원가입 없이 `6자리 초대코드` + 기기 `deviceId (UUID)`로 가족 연동 → 발급된 `memberId` / `familyId`를 기기 `AsyncStorage`에 저장
>   - 보호자: 가족 생성 후 발급된 `memberId` / `familyId` 저장 *(2차 Supabase Auth 연동 시 `Authorization: Bearer <token>` 헤더로 확장)*
>   - 요청 헤더: `X-Device-Id: <uuid>`, `X-Member-Id: <uuid>`
> - **보안 원칙**: AI API 키(`GEMINI_API_KEY`)와 스토리지 키는 **서버 `.env`에만 보관**, 스미싱·약봉투·우편물 판별 이미지는 판별 즉시 메모리에서 폐기

---

## 1. 엔드포인트 전체 목록 (12개)

| ID | Method | Endpoint | 요구사항 | 역할 |
| :--- | :---: | :--- | :--- | :--- |
| API-01 | `GET` | `/api/health` | NFR-05 | 서버·DB·AI 연동 상태 확인 |
| API-02 | `POST` | `/api/families` | ONB-03 | 보호자 가족 그룹 생성 & 6자리 초대코드 발급 |
| API-03 | `POST` | `/api/families/join` | ONB-02 | 어르신 6자리 초대코드 연동 (무회원가입) |
| API-04 | `GET` | `/api/families/:familyId/dashboard` | GRD-01, SNR-01 | 홈 통합 상태(최신 답장·오늘 일정·최근 스미싱 알림·위치 요청 여부) 조회 |
| API-05 | `PATCH` | `/api/families/:familyId/settings` | GRD-05 | 24시간 미응답 알림 토글·부모님 이름 수정 |
| API-06 | `GET` | `/api/families/:familyId/voice-packs` | GRD-02, SNR-02 | 4개 슬롯 보이스팩 목록·오디오 URL 조회 |
| API-07 | `PUT` | `/api/families/:familyId/voice-packs/:slotType` | GRD-02 | 5초 보이스팩 녹음 업로드·교체 (`<= 5.5초`) |
| API-08 | `GET` / `POST` | `/api/families/:familyId/schedules` | GRD-04, SNR-04 | 복약·안부 일정 목록 조회 / 등록 (보호자 대리 또는 약봉투 AI 자동 등록) |
| API-09 | `DELETE` | `/api/families/:familyId/schedules/:scheduleId` | GRD-04 | 복약·안부 일정 비활성화/삭제 |
| API-10 | `GET` / `POST` | `/api/families/:familyId/events` | SNR-02, SNR-05, GRD-01, GRD-03 | 원터치 답장·위치 요청·위치 문자 완료·음성 발송 기록 및 타임라인 조회 |
| API-11 | `POST` | `/api/ai/analyze` | SNR-03, SNR-04 | AI 만능 판별기 (스미싱·약봉투·우편물 판별 + 쉬운 3줄 요약) |
| API-12 | `GET` | `/api/families/:familyId/scans` | GRD-03 | 스미싱·약봉투·우편물 판별 기록 목록 조회 (`?scanType=`) |

---

## 2. 핵심 API 요청·응답 상세

### `POST /api/families/join` (어르신 6자리 코드 연동)
- **Request**:
```json
{
  "inviteCode": "482915",
  "deviceId": "8f2b1c40-6b4e-4d1c-9c3a-1b2e3f4a5b6c"
}
```
- **200 OK**:
```json
{
  "familyId": "11111111-1111-4111-8111-111111111111",
  "memberId": "22222222-2222-4222-8222-222222222222",
  "role": "senior",
  "seniorName": "김순자",
  "guardianName": "딸 민지",
  "guardianPhone": "010-2345-6789"
}
```

### `POST /api/ai/analyze` (AI 만능 판별기 — 스미싱 / 약봉투 / 우편물)
- **Request** (`application/json` 또는 `multipart/form-data`):
  - `familyId`: UUID
  - `kind`: `"auto"` | `"smishing"` | `"med_bag"` | `"mail"`
  - `text`: 붙여넣기 문자 텍스트 *(선택)*
  - `imageBase64` 또는 파일: 촬영/갤러리 이미지 *(선택 — `text`·이미지 중 최소 1개 필수, 최대 5MB)*
- **200 OK (스미싱 위험 예시)**:
```json
{
  "scanId": 104,
  "scanType": "smishing",
  "riskLevel": "danger",
  "headline": "사기 문자 위험!",
  "summaryLines": [
    "모르는 번호로 온 택배·지원금 주소예요",
    "파란 글씨를 누르면 나쁜 앱이 깔릴 수 있어요",
    "기관은 문자로 비밀번호를 묻지 않아요"
  ],
  "autoPlayVoiceSlot": "smishing_alert",
  "parsedSchedule": null,
  "disclaimer": "AI 참고 결과이며, 금전·개인정보 요구 시 반드시 가족에게 확인하세요."
}
```
- **200 OK (약봉투 예시 — `parsedSchedule` 포함)**:
```json
{
  "scanId": 105,
  "scanType": "med_bag",
  "riskLevel": "safe",
  "headline": "고혈압 약 · 아침 식후 30분 · 1알",
  "summaryLines": [
    "대연내과 처방 약봉투예요",
    "아침 식사 후 30분에 1알 드세요",
    "아래 버튼으로 매일 알림을 켤 수 있어요"
  ],
  "autoPlayVoiceSlot": null,
  "parsedSchedule": {
    "title": "고혈압 약",
    "dosageText": "아침 식후 30분 · 1알",
    "scheduledTime": "08:30"
  },
  "disclaimer": "AI 참고 결과이며, 금전·개인정보 요구 시 반드시 가족에게 확인하세요."
}
```

### `POST /api/families/:familyId/events` (원터치 답장 / 위치 요청·공유)
- **Request**:
```json
{
  "actorMemberId": "22222222-2222-4222-8222-222222222222",
  "eventType": "med_done",
  "scheduleId": "44444444-4444-4444-8444-444444444444",
  "summary": "약 먹었어요",
  "payload": { "replyLabel": "약 먹었어요" }
}
```
- 허용 `eventType`: `med_done` | `greeting_reply` | `call_request` | `voice_sent` | `location_request` | `location_shared`

---

## 3. 공통 에러 규격
| HTTP | 의미 | 예시 응답 |
| :---: | :--- | :--- |
| `400` | 잘못된 입력/유효성 오류 | `{ "error": "inviteCode must be 6 digits" }` |
| `404` | 초대코드·가족·일정 없음 | `{ "error": "Invalid invite code" }` |
| `413` | 이미지/음성 용량 초과 | `{ "error": "Audio must be 5.5s or less" }` |
| `502` | 외부 AI API 오류 (폴백 안내 포함) | `{ "error": "AI analysis failed", "fallbackMessage": "지금은 확인이 어려워요. 가족에게 전화로 물어보세요." }` |
