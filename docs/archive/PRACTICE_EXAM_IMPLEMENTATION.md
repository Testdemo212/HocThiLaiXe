# HocThiLaiXe.app — Practice Exam Implementation Status (lịch sử)

> **Đã được thay thế (2026-12-02).** Ghi chú này mô tả nhánh `feature/practice-exam-engine` khi Ôn luyện còn bị khóa
> và chấm điểm phía server. Từ PR #6, Ôn luyện cá nhân chấm điểm tại máy và chạy offline; chỉ Lớp Thi Đua (nhiều người)
> còn phải chấm phía server. Xem [`OFFLINE_PRACTICE.md`](OFFLINE_PRACTICE.md). Nội dung bên dưới giữ lại để truy vết.

## Implemented on feature/practice-exam-engine

- Practice exam configuration model for C1, C, D1, D2, and D (no B).
- Exam question model with question identity, prompt, ordered options, critical flag, and optional image URL.
- Exam question model deliberately excludes `correct_option`.
- Timed exam screen with question navigation, answer selection, progress, monotonic countdown, lifecycle resume handling, guarded submission, timeout state, and result dialog.
- Submission is represented by an injected `ExamSubmitter` contract. The answer key must not be sent to the mobile client.

## Current product status

- The Practice tab currently displays the configuration cards and an explicit locked state.
- The Practice tab does not fetch an exam question set and does not navigate into `PracticeExamScreen`.
- The repository contains the `ExamSubmitter` function type, but no concrete production adapter is wired to the screen.
- The exact owner-provided SQL function contract must be mapped before exam start is enabled. Do not infer that `verify_admin_key` is a grading RPC.
- No local answer-key grading is implemented or permitted.

## Exam configuration in repository

The current `docs/LEGAL_COMPLIANCE.md` lists the following product configuration:

| License | Questions | Duration | Pass score |
|---|---:|---:|---:|
| B | 50 | 33 minutes | 45 |
| C1 | 60 | 40 minutes | 54 |
| C | 70 | 47 minutes | 63 |
| D1, D2, D | 80 | 53 minutes | 72 |

These are repository configuration values. Their legal applicability must be supported by the owner's approved legal source before public claims are made.

## Data and security constraints

- The official 600-question bank and answer key are immutable.
- Learning mode may reveal the answer for the question being studied, subject to the intended Supabase RLS policy.
- Exam mode must not select the correct-answer column into the client model.
- The server must validate question membership, submitted answers, timeout, critical-question status, pass threshold, and history persistence.
- The mobile client must not calculate or authoritatively submit a final score.
- No SQL schema, RLS policy, function, or database row was changed by this PR.

## CI verification

Workflow run #39 (ID `46423533981`) completed successfully for commit `d517b8b5f508bf41d70f964dfa237e5b54f5ea8a`. Flutter analysis, automated tests, Release APK build, and artifact upload all completed successfully.

The artifact is a Release-variant APK signed with the Android Debug certificate. See `docs/RELEASE_SIGNING_CHECKLIST.md`; production signing and device UAT remain outstanding.

## Next integration gates

1. Validate and import the owner-provided 600-question dataset.
2. Reconcile the exact grading RPC signature and security behavior against the canonical SQL.
3. Implement the concrete `ExamSubmitter` adapter.
4. Connect Practice tab selection, question loading, and screen navigation.
5. Test every configured license, timeout, unanswered questions, critical-question failure, and persisted history.
6. Keep the Practice tab locked until all gates pass.
