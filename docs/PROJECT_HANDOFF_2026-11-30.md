# GPLX600 — Project Handoff (2026-11-30)

## Authority and scope

The current owner-approved V1 scope is four product areas:
1. Bài học
2. Ôn luyện
3. Lớp Thi Đua
4. Cá nhân

The earlier two-area note is superseded by the later release-scope decision on the Notion project page dated 2026-11-30. Keep the historical note for traceability; do not treat it as the current scope.

Product: HocThiLaiXe.app. Owner: Phan Thành Hưng. Design: Pyincc. Contact: pyincc@bothelper.vn. Website: https://bothelper.vn/thiluyenlx.

## Repository and delivery evidence

- Repository: private `Testdemo212/HocThiLaiXe`.
- Working branch: `feature/practice-exam-engine`.
- PR: #1, still open and not merged.
- Workflow run: #39, ID `46423533981`, commit `d517b8b5f508bf41d70f964dfa237e5b54f5ea8a`.
- Run #39 conclusion: SUCCESS. The job completed Flutter analysis, automated tests, release APK build, and artifact upload.
- Artifact: `Release-APK`, artifact ID `15380875567`, archive size 22,521,334 bytes.
- Extracted APK SHA-256: `f7e46dd1d60f0c3a840883abb38182f5fdafe9eb0fbae0bf4554087fec167be7`.

**Signing warning:** the APK is built using the Release build variant, but `android/app/build.gradle` currently assigns `signingConfigs.debug` to the release build type. The APK certificate also identifies itself as `Android Debug`. This artifact is suitable for technical installation checks, not a production-signed commercial release. Configure an owner-controlled release keystore and protected CI secrets before commercial distribution. Never commit the keystore or passwords.

## Source-of-truth and data integrity

- The 600-question source PDF is attached to the Notion project page.
- The source dataset has not yet been converted into a validated JSON import package in this repository.
- No question text, option order, or correct answer may be rewritten, normalized, inferred, or generated.
- The knowledge handbook is separate supplementary learning content. It must not overwrite or be merged into the official question/answer bank.
- No SQL was executed and no Supabase rows were written during this handoff.
- The last owner-reported Supabase snapshot had schema/tables but no question rows. The current database row count has not been re-queried in this handoff.

## Implementation status from the current PR branch

### Bài học — partially connected

- `QuestionRepository` resolves `dataset_versions.version_code = 2025_v1`, then queries `questions` by `dataset_version_id`.
- Learning queries select prompt, options, correct answer, critical flag, image, explanation, tip, and law note.
- The learning model validates answer index bounds and supports JSON arrays or keyed objects.
- The screen checks connectivity and displays chapter counts.
- The expected per-chapter counts are still hardcoded in the screen; they are not evidence of imported rows.
- End-to-end learning against the real 600 rows remains unverified until the dataset is imported and read on device.

### Ôn luyện — foundation present, start remains locked

- Exam configuration and timed exam UI/model exist.
- The exam question model deliberately excludes `correct_option`.
- The exam screen accepts an injected `ExamSubmitter` and has a countdown, answer selection, timeout, and result UI.
- The current Practice tab does not start an exam; it displays a locked state.
- The repository contains the `ExamSubmitter` type contract, but no verified production adapter/RPC mapping is wired from the Practice tab.
- Do not unlock exam start until the exact server-side grading contract is reconciled with the owner-provided SQL and verified. Do not grade from an answer key stored on the client.

The current repository legal-compliance document lists these product configurations; they are repository configuration values, not an independent legal opinion:

| License | Questions | Duration | Pass score |
|---|---:|---:|---:|
| B | 50 | 33 minutes | 45 |
| C1 | 60 | 40 minutes | 54 |
| C | 70 | 47 minutes | 63 |
| D1, D2, D | 80 | 53 minutes | 72 |

### Lớp Thi Đua — prototype only

- The current screen displays a hardcoded quota value and uses a sample Join Code.
- The lobby contains hardcoded sample participants.
- The host start action is a no-op.
- No production room repository, authenticated create/join flow, or verified Supabase Realtime subscription is wired.
- Do not present the current screen as a working multiplayer feature.

### Cá nhân — prototype only; Admin flow is unsafe

- Profile identity and latest result are hardcoded sample values.
- The Admin dialog currently accepts the entered value and shows a success message without invoking `verify_admin_key`.
- This must be replaced with a verified server-side Admin verification call before any Admin functionality is exposed. Never store the raw Admin key in the app.

## Owner-confirmed SQL capabilities

The owner has confirmed that the existing SQL script includes:
- strict RLS permissions;
- `profiles` quota management (5 uses/day);
- `threshold_penalties`;
- dynamic `app_configs`;
- hidden Admin key verification through `verify_admin_key`.

Do not recreate these tables/functions or rerun initialization SQL. The exact function signatures, grants, and policies must be read from the canonical SQL before Dart adapters are written. The presence of `verify_admin_key` does not by itself prove that it is the exam-grading function.

Known table names from the reviewed schema snapshot:
`admin_audit_log`, `admin_keys`, `app_configs`, `dataset_versions`, `practice_history`, `profiles`, `questions`, `saved_lessons`, `saved_sets`, `study_room_members`, `study_room_questions`, `study_rooms`, `threshold_penalties`, `traffic_signs`.

## Next execution order

1. Extract and validate all 600 source questions against the Notion PDF; preserve every prompt, option, and answer.
2. Produce a validation report and a small JSON fixture using exact source records. Do not fabricate sample questions.
3. Reconcile the canonical SQL: table columns, RLS matrix, RPC signatures, grants, quota behavior, and Realtime publication.
4. Import a small approved batch, verify row counts and read permissions, then import the full dataset only after reconciliation.
5. Finish Bài học end-to-end.
6. Wire secure exam submission and test every license configuration, timeout, unanswered questions, and critical-question rule.
7. Implement authenticated room creation/join, state transitions, and Realtime.
8. Replace hardcoded profile data and wire Admin verification.
9. Configure release signing, rebuild, verify signature, and perform device UAT.

## Guardrails

- No changes to official answers or question wording.
- No SQL execution, Supabase writes, full data import, or production deployment without explicit owner approval.
- No merge to `main` without explicit approval.
- A successful CI build is not proof of backend functionality or device UAT.
