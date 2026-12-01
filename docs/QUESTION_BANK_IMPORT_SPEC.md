# GPLX600 — Question Bank Import Specification

## Purpose

Map the official 600-question source to the existing Supabase schema and Flutter learning screen. The source PDF is authoritative for wording, option order, answer marking, chapter, critical-question status, and media.

## Actual Supabase schema

Verified against project `baohtubxbxfkkixfnhss`:

| Column | Actual representation |
|---|---|
| `dataset_version_id` | UUID foreign key to `dataset_versions.id` |
| `question_number` | Integer 1–600 |
| `chapter_number` | Integer 1–6 |
| `prompt` | Original question text |
| `options` | JSONB object; keys `A`, `B`, `C`, `D` as applicable |
| `correct_option` | Text enum `A`, `B`, `C`, or `D` |
| `is_critical` | Boolean |
| `applicable_licenses` | Text array |
| `image_url` | Nullable text URL |
| `explanation`, `tip`, `law_reference_note` | Text |

The database constraint requires `jsonb_typeof(options) = 'object'` and `correct_option` to be one of A/B/C/D. Do not import options as a JSON array.

## Flutter mapping

The learning model displays options in alphabetical key order and converts the database answer letter to a zero-based UI index:

- A → 0
- B → 1
- C → 2
- D → 3

The parser accepts the database's letter format and legacy numeric values. New imports must use the database's letter format. The exam query must continue excluding `correct_option`.

## Dataset version and display

The current repository looks up `dataset_versions.version_code = '2025_v1'` and requires `is_active = true`. Resolve the actual UUID from the database; never assume a fixed UUID. The app's Learn screen groups questions by chapter and expects chapter totals of 180, 25, 58, 37, 185, and 115.

## Source-preservation rules

- Preserve original question number, chapter, wording, punctuation, option text, and option order.
- Mark the correct option from the source's underlined answer; never infer an answer.
- Preserve the 60 critical-question flags from the official source.
- Preserve source license applicability and question images.
- Do not mix the separate knowledge handbook into this question bank.
- Do not silently correct source wording or legal references.

## Import acceptance

Before importing, confirm:

1. All question numbers 1–600 exist exactly once.
2. Chapter totals are 180, 25, 58, 37, 185, and 115.
3. Every prompt and option is non-empty.
4. Every question has 2–4 source options represented by ordered keys A–D.
5. Every correct answer is an A–D letter matching the underlined source answer.
6. Exactly 60 questions are marked critical, with their numbers matching the official source.
7. License applicability and images are source-backed.
8. The Flutter parser maps A–D correctly and displays the exact option order.
9. Anonymous SELECT returns question content and options without exposing `correct_option`.
10. The final Supabase count is exactly 600 for `2025_v1`, and the app displays all six chapter totals.

Do not create sample/placeholder questions in the official dataset. Do not delete existing datasets. Import only after the source data has been extracted and checked; keep the current dataset untouched until the new version is verified.
