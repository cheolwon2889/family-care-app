-- 가족케어 (family-care-app) 개발·데모용 샘플 시드 데이터
-- 001_init.sql 실행 후 실행 (중복 실행 안전: ON CONFLICT DO NOTHING)

INSERT INTO families (id, invite_code, senior_name, no_reply_alert_enabled, no_reply_alert_hours)
VALUES (
    '11111111-1111-4111-8111-111111111111',
    '482915',
    '김순자',
    TRUE,
    24
)
ON CONFLICT (invite_code) DO NOTHING;

INSERT INTO family_members (id, family_id, role, display_name, relation_label, phone, device_id)
VALUES
    (
        '22222222-2222-4222-8222-222222222221',
        '11111111-1111-4111-8111-111111111111',
        'senior',
        '김순자',
        '어머니',
        '010-1111-2222',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1'
    ),
    (
        '22222222-2222-4222-8222-222222222222',
        '11111111-1111-4111-8111-111111111111',
        'guardian',
        '민지',
        '딸 민지',
        '010-2345-6789',
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2'
    )
ON CONFLICT (family_id, device_id) DO NOTHING;

INSERT INTO voice_packs (id, family_id, slot_type, recorder_member_id, recorder_tag, audio_url, transcript, duration_ms)
VALUES
    (
        '33333333-3333-4333-8333-333333333331',
        '11111111-1111-4111-8111-111111111111',
        'morning_med',
        '22222222-2222-4222-8222-222222222222',
        '딸 민지',
        'https://example.invalid/audio/morning_med.m4a',
        '엄마, 잘 주무셨어요? 아침 혈압약 꼭 챙겨 드세요~',
        4800
    ),
    (
        '33333333-3333-4333-8333-333333333332',
        '11111111-1111-4111-8111-111111111111',
        'evening_med',
        '22222222-2222-4222-8222-222222222222',
        '아들 현우',
        'https://example.invalid/audio/evening_med.m4a',
        '어머니 저녁 식사 맛있게 하셨어요? 저녁 약도 잊지 마세요!',
        4500
    ),
    (
        '33333333-3333-4333-8333-333333333333',
        '11111111-1111-4111-8111-111111111111',
        'greeting',
        '22222222-2222-4222-8222-222222222222',
        '손주 서연',
        'https://example.invalid/audio/greeting.m4a',
        '할머니 보고 싶어요! 오늘도 건강하게 잘 지내고 계세요~',
        5000
    ),
    (
        '33333333-3333-4333-8333-333333333334',
        '11111111-1111-4111-8111-111111111111',
        'smishing_alert',
        '22222222-2222-4222-8222-222222222222',
        '딸 민지',
        'https://example.invalid/audio/smishing_alert.m4a',
        '엄마, 이거 사기일 수 있대요! 파란 글씨 누르지 말고 나한테 전화해!',
        4900
    )
ON CONFLICT (family_id, slot_type) DO NOTHING;

INSERT INTO med_schedules (id, family_id, title, dosage_text, scheduled_time, voice_pack_id, source)
VALUES
    (
        '44444444-4444-4444-8444-444444444441',
        '11111111-1111-4111-8111-111111111111',
        '아침 고혈압 약',
        '아침 식후 30분 · 1알',
        '08:00:00',
        '33333333-3333-4333-8333-333333333331',
        'ai_scan'
    ),
    (
        '44444444-4444-4444-8444-444444444442',
        '11111111-1111-4111-8111-111111111111',
        '저녁 혈압 약',
        '저녁 식후 30분 · 1알',
        '19:00:00',
        '33333333-3333-4333-8333-333333333332',
        'manual'
    )
ON CONFLICT (id) DO NOTHING;

INSERT INTO care_events (family_id, actor_member_id, event_type, schedule_id, summary, payload)
SELECT
    '11111111-1111-4111-8111-111111111111',
    '22222222-2222-4222-8222-222222222221',
    'med_done',
    '44444444-4444-4444-8444-444444444441',
    '약 먹었어요',
    '{"replyLabel":"약 먹었어요"}'::jsonb
WHERE NOT EXISTS (
    SELECT 1 FROM care_events
    WHERE family_id = '11111111-1111-4111-8111-111111111111'
      AND event_type = 'med_done'
);

INSERT INTO ai_scans (family_id, requested_by, scan_type, risk_level, headline, summary_lines, parsed_schedule)
SELECT
    '11111111-1111-4111-8111-111111111111',
    '22222222-2222-4222-8222-222222222221',
    'smishing',
    'danger',
    '사기 문자 위험!',
    '["모르는 번호로 온 택배·지원금 주소예요","파란 글씨를 누르면 나쁜 앱이 깔릴 수 있어요","기관은 문자로 비밀번호를 묻지 않아요"]'::jsonb,
    NULL
WHERE NOT EXISTS (
    SELECT 1 FROM ai_scans
    WHERE family_id = '11111111-1111-4111-8111-111111111111'
      AND scan_type = 'smishing'
);
