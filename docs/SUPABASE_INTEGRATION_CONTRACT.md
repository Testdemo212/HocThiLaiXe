# HocThiLaiXe.app — Supabase Integration Contract

> **Đã thay thế từ 2026-12-03:** đăng nhập và phòng thi online chuyển sang Firebase (xem `docs/FIREBASE_SETUP.md` và `docs/ONLINE_BACKEND_DECISION.md`). App không còn gọi Supabase. Tài liệu này giữ lại làm lịch sử; các nguyên tắc (không gửi đáp án xuống máy, máy chủ chấm điểm, không nới luật bảo mật) vẫn áp dụng cho backend mới.

## Existing owner-confirmed SQL capabilities

The owner has confirmed that the canonical SQL script already includes:
- strict Row Level Security (RLS);
- profile quota management of 5 uses per day;
- `threshold_penalties`;
- dynamic configuration in `app_configs`;
- hidden Admin key verification via `verify_admin_key`.

These are existing capabilities, not missing work. Do not recreate them or rerun schema initialization.

The exact SQL source and RPC signatures must be reconciled before writing client calls. The current GitHub repository does not contain the canonical SQL file in its tracked tree. The Notion project page contains the source PDF and Dart attachments; the SQL must be referenced from the owner's existing canonical SQL source rather than reconstructed from memory.

## Reviewed table inventory

The schema snapshot previously reviewed for this project includes:

| Table | Purpose in application |
|---|---|
| `dataset_versions` | Versioned question dataset and active-version selection |
| `questions` | Official question bank and answer metadata |
| `traffic_signs` | Traffic sign reference data |
| `profiles` | User profile, selected license, and daily quota state |
| `practice_history` | Submitted practice exam history |
| `saved_lessons` | User's saved lesson questions with retention policy |
| `saved_sets` | Saved question sets |
| `study_rooms` | Competition room and lifecycle |
| `study_room_members` | Room membership and participant result state |
| `study_room_questions` | Question sequence assigned to a room |
| `threshold_penalties` | Existing penalty/threshold tracking |
| `app_configs` | Dynamic application configuration |
| `admin_keys` | Hashed Admin key records |
| `admin_audit_log` | Admin action audit trail |

This inventory is a navigation aid. The canonical SQL remains authoritative for column types, defaults, constraints, foreign keys, indexes, RLS policies, grants, and function signatures.

## Dart-side repository behavior observed

### Dataset resolution

The current `QuestionRepository`:
1. selects `id, version_code, is_active` from `dataset_versions`;
2. filters by `version_code = 2025_v1`;
3. requires the selected dataset to be active;
4. filters question reads by `questions.dataset_version_id`.

### Learning read

The learning query selects:
`id, question_number, chapter_number, prompt, options, correct_option, is_critical, image_url, explanation, tip, law_reference_note`.

The answer key is intentionally available to the learning model because the learning experience reveals answers. This read must remain governed by the intended RLS policy and application role.

### Exam read

The exam query selects:
`id, question_number, chapter_number, prompt, options, is_critical, image_url, applicable_licenses`.

It deliberately does not select `correct_option`. The current code filters `applicable_licenses` after fetching the dataset rows; confirm whether the canonical schema/RLS and dataset size justify moving license filtering into the database query.

### Exam submission

The Dart model defines an injected `ExamSubmitter` contract that accepts license code, question-ID-to-answer mapping, and timeout state. No concrete production adapter is currently wired from the Practice tab.

Before enabling exam start, map this contract to the exact server-side function in the canonical SQL:
- exact function name and argument names/types;
- authenticated caller requirements;
- EXECUTE grants;
- question/answer validation rules;
- authoritative deadline/timeout behavior;
- critical-question rule;
- pass threshold source;
- atomic persistence into `practice_history`;
- returned result shape and error codes.

Do not assume `verify_admin_key` is the exam grading function. Do not send the answer key to the mobile client. Do not trust a client-calculated score.

## RLS and privilege verification matrix

Before release, verify from the actual SQL and authenticated test sessions:

| Data/action | Required verification |
|---|---|
| Active dataset metadata | Intended app role can read only the active public dataset metadata |
| Official question reads | Learning role can read the fields required by the learning flow |
| Exam question reads | Exam role cannot read the correct-answer field |
| Profile reads/writes | A user can access only their own profile |
| Daily quota | Server-side atomic enforcement; no client-only counter |
| Practice history | User can read only their own history; writes use trusted server logic |
| Saved lessons/sets | User isolation and expiration/retention rules |
| Room create/join | Authenticated membership, capacity, Join Code uniqueness, quota enforcement |
| Room state changes | Host/member authorization and valid state transitions |
| Realtime | Publication membership and row-level visibility match RLS |
| Admin verification | Hashed key verification, rate limiting, audit behavior, no raw key persistence |

Do not weaken RLS to make a client query pass. Diagnose the exact policy, grants, and role first.

## Realtime room contract still to be mapped

The Flutter room screens are currently prototypes. Before implementation, document the actual SQL contract for:
- room creation and Join Code generation;
- joining/leaving and maximum capacity;
- host ownership and start/end transitions;
- room question assignment and ordering;
- member readiness and submission;
- reconnect and stale-member handling;
- result persistence and threshold penalties;
- Realtime tables/events and authorization.

All state-changing operations must be authorized server-side. Realtime is a notification/replication mechanism, not an authorization boundary.

## No database writes performed

This documentation update does not execute SQL, modify RLS, create tables/functions, or write any Supabase records.
