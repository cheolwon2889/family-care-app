-- 가족케어 (family-care-app) PostgreSQL v1.0 초기 스키마
-- Supabase SQL Editor 또는 DBeaver에서 바로 실행 가능

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. 가족 그룹 & 6자리 초대코드
CREATE TABLE IF NOT EXISTS families (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    invite_code             CHAR(6) NOT NULL UNIQUE CHECK (invite_code ~ '^[0-9]{6}$'),
    senior_name             TEXT NOT NULL,
    no_reply_alert_enabled  BOOLEAN NOT NULL DEFAULT TRUE,
    no_reply_alert_hours    SMALLINT NOT NULL DEFAULT 24 CHECK (no_reply_alert_hours BETWEEN 6 AND 72),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. 가족 구성원 (어르신은 회원가입 없이 device_id + 초대코드로 연결)
CREATE TABLE IF NOT EXISTS family_members (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    family_id       UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    role            TEXT NOT NULL CHECK (role IN ('senior', 'guardian')),
    display_name    TEXT NOT NULL,
    relation_label  TEXT NOT NULL, -- 예: '어머니', '딸 민지', '아들 현우'
    phone           TEXT,          -- 바로 전화·문자용
    device_id       UUID NOT NULL,
    push_token      TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (family_id, device_id)
);

CREATE INDEX IF NOT EXISTS idx_family_members_family
    ON family_members (family_id, role);

-- 3. 자녀 목소리 5초 보이스팩 (상황별 4슬롯)
CREATE TABLE IF NOT EXISTS voice_packs (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    family_id           UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    slot_type           TEXT NOT NULL CHECK (slot_type IN ('morning_med', 'evening_med', 'greeting', 'smishing_alert')),
    recorder_member_id  UUID REFERENCES family_members(id) ON DELETE SET NULL,
    recorder_tag        TEXT NOT NULL, -- 예: '딸 민지', '아들 현우', '손주 서연'
    audio_url           TEXT NOT NULL,
    transcript          TEXT NOT NULL, -- 어르신 화면 큰 말풍선 자막
    duration_ms         INT NOT NULL CHECK (duration_ms BETWEEN 500 AND 5500),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (family_id, slot_type)
);

-- 4. 복약 · 안부 일정
CREATE TABLE IF NOT EXISTS med_schedules (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    family_id       UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    title           TEXT NOT NULL,       -- 예: '고혈압 약'
    dosage_text     TEXT NOT NULL,       -- 예: '아침 식후 30분 · 1알'
    scheduled_time  TIME NOT NULL,       -- 예: '08:30:00'
    voice_pack_id   UUID REFERENCES voice_packs(id) ON DELETE SET NULL,
    source          TEXT NOT NULL DEFAULT 'manual' CHECK (source IN ('manual', 'ai_scan')),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_med_schedules_family_active
    ON med_schedules (family_id, is_active, scheduled_time);

-- 5. 통합 케어 이벤트 타임라인 (안부 답장 · 복약 완료 · 음성 발송 · 요청형 위치 공유)
CREATE TABLE IF NOT EXISTS care_events (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    family_id       UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    actor_member_id UUID REFERENCES family_members(id) ON DELETE SET NULL,
    event_type      TEXT NOT NULL CHECK (
                        event_type IN (
                            'med_done',
                            'greeting_reply',
                            'call_request',
                            'voice_sent',
                            'location_request',
                            'location_shared'
                        )
                    ),
    schedule_id     UUID REFERENCES med_schedules(id) ON DELETE SET NULL,
    summary         TEXT NOT NULL,
    payload         JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_care_events_family_time
    ON care_events (family_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_care_events_family_type
    ON care_events (family_id, event_type, created_at DESC);

-- 6. AI 만능 판별기 기록 (스미싱 · 약봉투 · 우편물 / 원본 이미지 미보관 강제)
CREATE TABLE IF NOT EXISTS ai_scans (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    family_id       UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    requested_by    UUID REFERENCES family_members(id) ON DELETE SET NULL,
    scan_type       TEXT NOT NULL CHECK (scan_type IN ('smishing', 'med_bag', 'mail')),
    risk_level      TEXT NOT NULL CHECK (risk_level IN ('danger', 'warn', 'safe')),
    headline        TEXT NOT NULL,
    summary_lines   JSONB NOT NULL DEFAULT '[]'::jsonb,
    parsed_schedule JSONB,
    input_hash      TEXT,
    image_retained  BOOLEAN NOT NULL DEFAULT FALSE CHECK (image_retained = FALSE),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ai_scans_family_type_time
    ON ai_scans (family_id, scan_type, created_at DESC);
