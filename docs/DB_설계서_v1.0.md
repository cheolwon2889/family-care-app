# DB 설계서 v1.0 — 가족케어 (PostgreSQL / Supabase)

> - **DB 엔진**: `Supabase (PostgreSQL)` — DBeaver 직접 연결 가능
> - **앱 로컬 캐시 (`AsyncStorage`)**: 기기 역할(`senior`/`guardian`), `familyId`, `memberId`, `deviceId`, 오프라인 재생용 보이스팩 로컬 경로
> - **1차 범위**: 복약 · 5초 보이스팩 안부 · AI 판별(스미싱·약봉투·우편물) · 요청형 위치 공유 (**건강 관리 테이블은 2차 확장**)

---

## 1. 설계 핵심 원칙 (과설계 금지 · 프라이버시 우선)

1. **어르신 무회원가입 연동 (`device_id` + `invite_code`)**
   - `families.invite_code (CHAR(6) UNIQUE)`와 `family_members.device_id (UUID)` 조합만으로 어르신이 별도 계정·비밀번호 없이 가족 그룹에 연결됩니다.
2. **통합 이벤트 타임라인 (`care_events`)**
   - 안부 답장, 복약 완료, 음성 전송, 위치 요청/공유를 4~5개 작은 테이블로 쪼개지 않고 `care_events (event_type + payload JSONB)` 1개 테이블로 통합해 보호자 홈 타임라인을 단일 인덱스 조회로 끝냅니다.
3. **개인정보 DB 레벨 강제 (`ai_scans.image_retained = FALSE`)**
   - 약봉투·우편물·문자 스크린샷 원본 이미지는 판별 직후 폐기하고 요약 결과만 저장하도록 `CHECK (image_retained = FALSE)` 제약 조건을 스키마에 명시합니다.
4. **2차 건강 관리 확장 대비**
   - 2차에서 혈압·맥박·활동량을 붙일 때 기존 6개 테이블을 건드리지 않고 `health_logs (family_id FK, metric_type, value_json, measured_at)` 1개 테이블만 추가하면 됩니다.

---

## 2. 전체 ERD (6개 테이블)

```mermaid
erDiagram
    families {
        uuid id PK
        char6 invite_code UK "6자리 초대코드 (예: 482915)"
        text senior_name "김순자"
        boolean no_reply_alert_enabled "24시간 미응답 알림"
        smallint no_reply_alert_hours "기본 24"
        timestamptz created_at
        timestamptz updated_at
    }

    family_members {
        uuid id PK
        uuid family_id FK
        text role "senior | guardian"
        text display_name "민지 / 김순자"
        text relation_label "딸 민지 / 어머니"
        text phone "바로 전화·문자용"
        uuid device_id "무로그인 기기 식별자"
        text push_token "푸시 토큰 (nullable)"
        timestamptz created_at
    }

    voice_packs {
        uuid id PK
        uuid family_id FK
        text slot_type "morning_med | evening_med | greeting | smishing_alert"
        uuid recorder_member_id FK
        text recorder_tag "딸 민지 / 아들 현우 / 손주 서연"
        text audio_url "Storage 경로"
        text transcript "화면 말풍선 자막"
        int duration_ms "500..5500 (5초 제한)"
        timestamptz updated_at
    }

    med_schedules {
        uuid id PK
        uuid family_id FK
        text title "고혈압 약"
        text dosage_text "아침 식후 30분 · 1알"
        time scheduled_time "08:30"
        uuid voice_pack_id FK "연결된 보이스팩 (nullable)"
        text source "manual | ai_scan"
        boolean is_active
        timestamptz created_at
    }

    care_events {
        bigint id PK
        uuid family_id FK
        uuid actor_member_id FK
        text event_type "med_done | greeting_reply | call_request | voice_sent | location_request | location_shared"
        uuid schedule_id FK "복약 완료 시 연결 (nullable)"
        text summary "약 먹었어요 / 대연시장 앞 위치 전송"
        jsonb payload "부가 메타데이터"
        timestamptz created_at
    }

    ai_scans {
        bigint id PK
        uuid family_id FK
        uuid requested_by FK
        text scan_type "smishing | med_bag | mail"
        text risk_level "danger | warn | safe"
        text headline "사기 문자 위험! / 전기요금 고지서"
        jsonb summary_lines "쉬운 3줄 요약 배열"
        jsonb parsed_schedule "약봉투 자동 등록 초안 (nullable)"
        text input_hash "중복 판별 캐시용 SHA-256"
        boolean image_retained "항상 FALSE (원본 미보관)"
        timestamptz created_at
    }

    families ||--o{ family_members : "구성원"
    families ||--o{ voice_packs : "5초 보이스팩 4슬롯"
    families ||--o{ med_schedules : "복약·안부 일정"
    families ||--o{ care_events : "안부·복약·위치 타임라인"
    families ||--o{ ai_scans : "스미싱·약봉투·우편물 기록"
    family_members ||--o{ voice_packs : "녹음자"
    voice_packs ||--o{ med_schedules : "알림 음성"
    med_schedules ||--o{ care_events : "복용 완료 기록"
```

---

## 3. 실행용 SQL 파일

- **스키마 DDL**: [db/001_init.sql](file:///C:/Users/Admin/Desktop/김철원/family-care-app/db/001_init.sql) — Supabase SQL Editor 또는 DBeaver에서 그대로 실행 가능
- **샘플 시드 데이터**: [db/seed.sql](file:///C:/Users/Admin/Desktop/김철원/family-care-app/db/seed.sql) — `김순자 어머니` · `딸 민지` · 초대코드 `482915` · 4종 보이스팩 · 복약 일정 · 타임라인/스미싱 예시 데이터

---

## 4. 앱 로컬 저장 (`AsyncStorage` 4키)

| Key | 역할 | 비고 |
| :--- | :--- | :--- |
| `fc:session` | `{ role, familyId, memberId, deviceId, seniorName, guardianPhone }` | 재실행 시 온보딩 스킵 |
| `fc:voice_cache` | `{ morning_med: localUri, ... }` | 오프라인 시 보이스팩 로컬 재생 |
| `fc:ui_prefs` | `{ fontScale: 'large' \| 'xlarge' }` | 어르신 글자 크기 설정 |
| `fc:last_dashboard` | 직전 대시보드 응답 캐시 | 네트워크 불안정 시 폴백 표시 |
