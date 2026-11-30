# Practice Exam Implementation Status

## Implemented on feature/practice-exam-engine

- Formal practice exam screen with question navigation, answer selection, progress, and deadline-based countdown.
- Countdown uses elapsed monotonic time and is recalculated when the app resumes; changing the device wall clock does not extend the exam. It is still a client countdown, not a server-authoritative deadline.
- Submission is guarded against duplicate calls and asks for confirmation when unanswered questions remain.
- Result dialog displays raw score, critical-question failure state, timeout state, and the mandatory legal disclaimer.
- Question model validates its shape and deliberately does not contain the correct answer.
- Exam grading is defined as an injected server-side `ExamSubmitter` contract. The answer key must not be sent to the mobile client.

## Exam configurations currently documented in docs/LEGAL_COMPLIANCE.md

| License | Questions | Duration | Pass score |
|---|---:|---:|---:|
| B | 50 | 33 minutes | 45 |
| C1 | 60 | 40 minutes | 54 |
| C | 70 | 47 minutes | 63 |
| D1, D2, D | 80 | 53 minutes | 72 |

These values are sourced from the repository's current legal-compliance document and the latest project changelog. They are not represented as live server configuration.

### Source conflict noted
The uploaded file `Bảng Điều Khiển Phân Tích & Rà Soát Dự Án GPLX600.html` contains older values (B: 30/20/27, C1: 35/22/32, C: 40/24/36, D1/D2/D: 45/26/41) and describes a simulation-test module. Those entries conflict with the current repository legal-compliance document and the latest changelog. They were not used to configure this implementation; the obsolete dashboard values and simulation flow must not silently overwrite the current 2026 scope.

## Explicit integration blocker

The current `QuestionRepository` only selects `question_number,chapter_number,is_critical` to count rows. The repository does not currently expose a verified schema for question prompt, options, image, dataset-to-license mapping, or a server-side grading RPC.

For that reason the Practice tab intentionally does not start an exam yet. Do not fabricate question rows, infer a database schema, expose the answer key through Supabase anon reads, or claim grading is secure until the server-side contract is implemented and verified.

## Verification

- Unit tests cover the documented exam configurations and question-shape validation.
- Workflow is configured for main/feature-branch pushes, pull requests, and manual dispatch.
- No Actions run is currently associated with this PR; build and test status remain unverified.
