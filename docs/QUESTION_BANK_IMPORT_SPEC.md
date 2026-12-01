# HocThiLaiXe.app — Question Bank Import Specification

## Purpose

Define the safe conversion path from the owner-provided 600-question source PDF in Notion to a validated JSON import package and the existing Supabase `questions` table.

This document defines validation and mapping only. It does not contain generated or paraphrased questions. The source PDF remains authoritative for question text, option order, and answer key.

## Immutable fields

For every source record, preserve exactly:
- question number;
- chapter number;
- prompt text;
- every answer option and its order;
- correct answer as represented by the source;
- critical-question flag;
- applicable license classes;
- image/media reference;
- explanation, tip, and law reference note when present in the source.

Do not correct spelling, punctuation, legal references, or answer choices during import. Report discrepancies separately for owner review.

## Supabase mapping

The reviewed schema snapshot identifies these columns in `public.questions`:

| Supabase column | Import responsibility |
|---|---|
| `dataset_version_id` | Foreign key to the approved `dataset_versions` row |
| `question_number` | Original source question number |
| `chapter_number` | Original source chapter |
| `prompt` | Exact source question text |
| `options` | JSON array in original option order |
| `correct_option` | Numeric answer index; preserve source convention |
| `is_critical` | Source critical-question flag |
| `applicable_licenses` | Source license applicability |
| `image_url` | Verified uploaded media URL, if present |
| `explanation` | Source explanation, if present |
| `tip` | Source tip, if present |
| `law_reference_note` | Source legal note, if present |

The repository's current learning model treats `correct_option` as a zero-based array index and validates it against the option count. Before import, confirm that the source PDF and canonical SQL use the same convention. Never add or subtract one automatically.

Use a JSON array for `options` to preserve source order. The current Dart parser also accepts keyed objects, but object-key sorting/iteration can introduce ordering ambiguity. Do not use object form for the canonical import unless its key order is proven and tested.

The dataset version lookup in the current Dart repository uses `dataset_versions.version_code = 2025_v1` and requires `is_active = true`. Resolve the actual database UUID for `dataset_version_id` at import time; do not invent it.

## JSON record shape (schema illustration only)

This is a field-shape illustration, not an importable question and not a substitute for source extraction:

```json
{
  "dataset_version_id": "<UUID from the approved dataset_versions row>",
  "question_number": "<exact source number>",
  "chapter_number": "<exact source chapter>",
  "prompt": "<copy verbatim from the official PDF>",
  "options": [
    "<source option A>",
    "<source option B>"
  ],
  "correct_option": "<source index using the verified convention>",
  "is_critical": "<source boolean>",
  "applicable_licenses": ["<source license codes>"],
  "image_url": null,
  "explanation": null,
  "tip": null,
  "law_reference_note": null
}
```

Replace every placeholder only with source-backed values. Never upload the illustration as data.

## Required validation before import

1. Exactly 600 distinct source question numbers are accounted for.
2. No missing or duplicate question numbers.
3. Every question has a non-empty prompt.
4. Every question has the expected number of non-empty options.
5. Every `correct_option` is within the verified index range.
6. The answer text selected by that index matches the official source answer.
7. Every chapter assignment matches the source.
8. Every critical-question flag matches the source.
9. Every applicable license code matches the source.
10. Every image URL resolves to the intended source image; no image is substituted.
11. Optional explanation/tip/legal note fields are copied only when present in the source.
12. Re-import is idempotent and cannot silently duplicate or overwrite approved rows.

## Import sequence

1. Extract source data into a staging JSON file outside production tables.
2. Generate a machine-readable validation report with counts, duplicates, missing numbers, invalid indexes, and per-chapter totals.
3. Manually compare the source PDF and extracted records, including all answer keys.
4. Resolve the dataset version UUID and confirm the canonical SQL constraints.
5. Obtain owner approval for the validation report and import batch.
6. Import a small approved sample into the designated Supabase environment.
7. Verify SELECT behavior under the actual app role and RLS policies.
8. Confirm the sample records render correctly in the Flutter learning flow.
9. Only then import the complete 600-record dataset.
10. Record imported row count, dataset version, import timestamp, source checksum, and validation report checksum.

## Explicit non-goals

- Do not generate questions from general knowledge.
- Do not infer missing answers.
- Do not combine the knowledge handbook with the official question bank.
- Do not modify existing SQL tables or RLS policies as part of a data import.
- Do not run production imports until the owner approves the validation evidence.
