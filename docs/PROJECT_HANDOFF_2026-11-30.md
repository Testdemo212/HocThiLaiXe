# HocThiLaiXe.app — Project Handoff (2026-11-30)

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

## Live Supabase audit — 2026-12-01

Read-only inspection was performed against Supabase project `pyincc-hocthilaixe` (project ref `baohtubxbxfkkixfnhss`).

- Project status: `ACTIVE_HEALTHY`; PostgreSQL engine 17, version `17.12.0.002`.
- `public.dataset_versions`: 0 rows at audit time.
- `public.questions`: 0 rows at audit time.
- `dataset_versions.id` is UUID; `questions.dataset_version_id` is UUID and has a foreign key to `dataset_versions.id`.
- `dataset_versions.version_code` is unique; `is_active` is boolean.
- The questions table contains `prompt`, JSONB `options`, `correct_option`, chapter/question numbers, critical flag, license array, and optional learning-support fields.
- RLS is enabled on both tables. SELECT policies currently target `authenticated` with predicate `true`; there is no SELECT policy for `anon`. Admin management policies also target `authenticated` and call `is_admin()`.
- Table grants exist for `anon` and `authenticated`, but grants do not bypass RLS. An unauthenticated client using only the anon role cannot read these two tables under the observed policies.
- `lib/main.dart` initializes Supabase from compile-time `SUPABASE_URL` and `SUPABASE_ANON_KEY`. The checked Dart source search did not find a sign-in method; an authenticated user session therefore remains unverified.
- The GitHub Actions workflow already passes both secrets as `--dart-define` values to the Release APK build.
- The current Flutter repository correctly resolves `2025_v1` to its UUID and filters `questions.dataset_version_id`. The old `dataset_version` string-column query is incompatible with the live schema.
- No database rows, RLS policies, grants, tables, functions, or migrations were changed during this audit.

### Live integration blockers

1. There is no `2025_v1` dataset row and no question data to display.
2. The app's actual authenticated-session flow has not been demonstrated, while the read policies require role `authenticated`.
3. The official 600-question source still needs exact extraction and validation before import. Do not use fabricated sample questions or edit official answers.
4. Do not add an `anon` SELECT policy simply to make the app query succeed; preserve the intended RLS model and implement/verify the intended user authentication flow.

### Next safe actions

1. Confirm and implement the intended sign-in/session flow, then verify SELECT as an authenticated test user.
2. Extract the official source PDF and generate the validated 600-record import package.
3. Obtain explicit approval for the import batch and execute it only after schema, answer-index convention, and RLS have been validated.
4. Rebuild the APK and perform real-device UAT after data is available.


## Email/password authentication and public learning read — 2026-12-01

Owner decision: use Supabase Email/Password authentication. The Bài học tab remains accessible without a session; the Lớp Thi Đua and Cá nhân tabs require a signed-in session.

### Implemented on PR #1

- Added `lib/features/auth/screens/login_screen.dart` with email validation, password minimum-length validation, sign-in, sign-up, loading/error states, and handling for email-confirmation-required signups.
- Updated `lib/main.dart`: the app opens on MainShell without forcing login; selecting Lớp Thi Đua or Cá nhân opens LoginScreen if there is no current Supabase session.
- Updated `ProfileScreen` to display the real authenticated email and support sign-out. Removed the former hardcoded learner identity and fake Admin-success interaction.
- Updated `QuestionRepository` and `DrivingQuestion`: anonymous reads request question text/options without `correct_option`; authenticated learning reads may include the answer field.
- Updated the lesson card: anonymous users can read question text and options, while answer review is available only when the answer field is returned to an authenticated session.
- Existing exam query continues to omit `correct_option`.

### Supabase migration applied

Two migrations were applied to project `pyincc-hocthilaixe`:

1. `public_read_official_question_bank`: added SELECT RLS policies for `anon` and `authenticated` on `dataset_versions` and `questions`; revoked anonymous write privileges on those two tables.
2. `limit_anonymous_question_columns`: revoked table-wide SELECT from `anon` on `questions` and granted column-level SELECT only for question content/metadata fields. The `correct_option` column is intentionally excluded from anonymous access. Authenticated table-level SELECT remains governed by the existing authenticated policy.

This is intentionally safer than granting anonymous SELECT on every column, which would expose the full answer key to unauthenticated clients. Public users can browse questions/options; authenticated users can retrieve the learning answer. No question rows were inserted and no sample questions were fabricated.

### Remaining blockers / verification

- `dataset_versions` and `questions` were empty at the last row-count audit. No `2025_v1` dataset or official question rows have been inserted, so there is no live lesson content to display yet.
- Email/password code is committed, but successful signup/sign-in and session persistence have not yet been tested on a physical device.
- The app still does not implement saved lesson writes, quota consumption, study-room create/join, or Admin RPC verification. These must use the existing canonical SQL/RPC contract and remain unavailable until wired.
- GitHub Actions run #54 (ID `46481041888`) was observed in progress for head commit `2197ecde66aaf1d434ac787ad011af3589cbe1ae`; do not report CI success until a completed successful conclusion is fetched.
- PR #1 remains open and unmerged. No production deployment or release was performed.


## Cập nhật trạng thái — 2026-12-02

Mục này thay thế các ghi chú cũ phía trên khi mâu thuẫn. Thương hiệu hiển thị: **HocThiLaiXe.app**.

- Repo `Testdemo212/HocThiLaiXe` hiện **công khai** (ghi chú "private" ở trên đã cũ). Đừng đưa khóa bí mật vào repo.
- PR #1 không còn là luồng làm việc hiện tại. PR #6 (Ôn luyện offline) đã merge vào `main`. PR #7 (60 câu điểm liệt
  chính thức) và PR #8 (màn hình FAQ & Trách nhiệm) đang chờ chủ dự án merge.
- Ôn luyện cá nhân **chấm điểm tại máy**, chạy offline, bộ 600 câu và đáp án đóng gói trong app. Quyết định này thay
  thế nguyên tắc "không chấm bằng đáp án lưu ở client" chỉ cho Ôn luyện cá nhân; Lớp Thi Đua vẫn phải chấm phía server.
  Xem [`OFFLINE_PRACTICE.md`](OFFLINE_PRACTICE.md).
- Supabase (dự án `pyincc-hocthilaixe`), kiểm tra chỉ đọc ngày 2026-12-02: `dataset_versions` 1 dòng, `questions` 600 dòng,
  số dòng `is_critical = true` là 0. Cờ này sẽ đặt bằng `supabase/fix_question_data.sql` (có trong PR #7) sau khi chủ dự
  án duyệt; script chưa được chạy.
- CI cố định Flutter 3.29.0 ở cả `build_apk.yml` và `android-display-uat.yml`.
- Nguồn dữ liệu: bộ 600 câu của Cục CSGT năm 2025 (CV 2262/CSGT-P5). Đối chiếu mẫu với bản PDF công khai: cấu trúc 6
  chương 180/25/58/37/185/115 khớp, Câu 1 và Câu 19 khớp từng chữ. Chưa đối chiếu toàn bộ đáp án.
- Còn chờ chủ dự án: xoay khóa `sb_secret_…` đã lộ và build lại bằng khóa publishable; quy ước `correct_option` trước khi
  chạy SQL sửa dữ liệu; ký phát hành bằng keystore riêng và đổi `applicationId`; thử trên thiết bị thật; chính sách quyền
  riêng tư; tên nhà phát hành hiển thị; tư vấn pháp lý về chuyển dữ liệu ra nước ngoài.

## Cập nhật trạng thái — 2026-12-02 (tab Tiện ích và rà soát giao diện)

- Ứng dụng có **4 tab**: Trang chủ, Ôn luyện, Cá nhân, Tiện ích. Tên hiển thị đầy đủ **HocThiLaiXe.app (Version 1)** lấy từ
  một nơi (`lib/core/brand.dart`), dùng cho tiêu đề ứng dụng, nhãn Android, đầu trang Trang chủ và Tiện ích.
- Tab Tiện ích: tra cứu (4 liên kết), tin giao thông và tin sát hạch/đào tạo (RSS), góp ý, email hỗ trợ, hỏi đáp và trách
  nhiệm (đã chuyển từ tab Cá nhân sang đây). Chi tiết: [`UTILITIES_TAB.md`](UTILITIES_TAB.md). Khảo sát bên ngoài:
  [`EXTERNAL_RESEARCH.md`](EXTERNAL_RESEARCH.md).
- Bỏ trùng lặp: Trang chủ không còn nút lịch sử, "Thi đua một mình", "Tất cả chế độ ôn luyện", Câu hay sai, Câu đã lưu
  và ghi chú cấu trúc đề (các mục này có ở tab Ôn luyện và Cá nhân). Widget dùng chung `SectionTitle`, `GlassTile` ở
  `lib/core/widgets/common.dart`.
- Đã xóa mã không còn được dùng: `learn_screen.dart`, `practice_exam_screen.dart`, `question_repository.dart`,
  `question_image_viewer.dart` (lớp truy vấn Supabase cũ; hợp đồng Supabase trong tài liệu vẫn giữ để dùng cho phòng online).
  Hai model `driving_question.dart` và `question.dart` còn được test cấu hình đề dùng.
- Phụ thuộc mới: `http`, `xml`, `url_launcher`; manifest thêm `<queries>` (https, mailto).
- Còn chờ chủ dự án: xác nhận liên kết tra cứu điểm thi chính thức (xem UTILITIES_TAB.md mục 4), email hỗ trợ muốn dùng,
  và các mục tồn đọng ở phần trên.

## Cập nhật trạng thái — 2026-12-02 (ảnh, màn hình, FAQ pháp lý)

- **Ảnh câu hỏi:** ảnh tách từ PDF chỉ rộng khoảng 150-690 px nên bị mờ khi phóng ra màn hình điện thoại. 319 ảnh trong
  `assets/questions/` đã được phóng 2× (Lanczos + làm nét nhẹ) và xóa nhiễu gần-trắng bằng
  `tools/enhance_question_images.py`; nội dung ảnh không đổi, tên file và `index.json` giữ nguyên. Ảnh gốc nằm trong lịch
  sử git (trước commit này). Dung lượng ảnh tăng từ khoảng 3,2 MB lên 9,1 MB. Giới hạn: không thể sắc hơn ảnh nguồn; muốn
  nét hơn nữa cần bản PDF/ảnh độ phân giải cao.
- **Trình xem ảnh** (`question_image_view.dart`): vẽ ảnh ở độ rộng lớn nhất mà vẫn nét (`fittedImageWidth`), lọc ảnh chất
  lượng cao, căn giữa; chạm để mở toàn màn hình, chụm hai ngón hoặc chạm đúp để phóng (tối đa 6×).
- **Màn hình nhiều thiết bị** (`lib/core/layout.dart`, `main.dart`): tràn viền (edge-to-edge) với thanh hệ thống trong suốt;
  nội dung rộng tối đa 720 dp và căn giữa trên máy tính bảng/ngang; cỡ chữ hệ thống giới hạn 0,9-1,3×; các danh sách cuộn
  cộng thêm khoảng đệm thanh điều hướng; bật lấy mẫu lại cảm ứng (`resamplingEnabled`); `GlassCard` bỏ `BackdropFilter`
  khi `blur` = 0 (câu hỏi dùng blur 0) để cuộn nhẹ hơn. **Chưa thử trên máy thật**, cần kiểm tra trên vài cỡ máy.
- **FAQ & miễn trừ:** thêm mục Căn cứ pháp lý có liên kết (`lib/core/legal_sources.dart`, ngày rà soát `legalReviewedOn`),
  sửa quy tắc điểm liệt thành "đúng một câu mỗi đề", thêm các câu hỏi mới. So sánh với 3 app khác:
  [`COMPETITOR_DISCLAIMERS.md`](COMPETITOR_DISCLAIMERS.md).
- **Còn lệch so với công văn** (chưa sửa, chờ chủ dự án): đề thi thử rút ngẫu nhiên, chưa chia nhóm câu hỏi và có thể có
  nhiều hơn một câu điểm liệt (xem EXTERNAL_RESEARCH.md mục 5 trên PR #19).
