"""Extract questions, underlined answers and inline images from the official 600-question PDF.

Usage: python3 -I extract_pdf.py <pdf> <out_dir>
Writes: <out_dir>/questions_extracted.json, <out_dir>/images/q_NNN[_k].png, <out_dir>/report.txt
Nothing is rewritten: text is copied as extracted; answers come only from underline graphics.
"""
import json
import re
import sys
from pathlib import Path

import pymupdf

pdf_path, out_dir = sys.argv[1], Path(sys.argv[2])
img_dir = out_dir / "images"
img_dir.mkdir(parents=True, exist_ok=True)

doc = pymupdf.open(pdf_path)
Q_RE = re.compile(r"^Câu\s+(\d+)[.:]\s*")
OPT_RE = re.compile(r"^([1-4])\.\s*")
CHAP_RE = re.compile(r"^CHƯƠNG\s+([IVX]+)\.")
ROMAN = {"I": 1, "II": 2, "III": 3, "IV": 4, "V": 5, "VI": 6}

questions = {}
cur = None          # current question dict
cur_opt = None      # current option dict
chapter = None
started = False
in_heading = False
warnings = []

for pno, page in enumerate(doc, start=1):
    # underline rectangles: thin filled black rects
    unders = []
    for d in page.get_drawings():
        r = d["rect"]
        if r.height <= 1.6 and r.width > 8 and d.get("fill") is not None and max(d["fill"]) < 0.5:
            unders.append(r)

    items = []
    for b in page.get_text("rawdict")["blocks"]:
        if b["type"] != 0:
            continue
        for ln in b["lines"]:
            chars = [c for sp in ln["spans"] for c in sp["chars"]]
            text = "".join(c["c"] for c in chars)
            if not text.strip():
                continue
            # split multi-column option lines ("1. A      3. B")
            cuts = [m.start(1) for m in re.finditer(r"\s{3,}([1-4])\.\s", text)]
            bounds = [0] + cuts + [len(text)]
            for a, z in zip(bounds[:-1], bounds[1:]):
                seg = chars[a:z]
                segtext = text[a:z]
                if not segtext.strip():
                    continue
                x0 = min(c["bbox"][0] for c in seg); x1 = max(c["bbox"][2] for c in seg if c["c"].strip())
                items.append(("t", (x0, ln["bbox"][1], x1, ln["bbox"][3]), segtext))
    for im in page.get_image_info(xrefs=True):
        items.append(("i", im["bbox"], im))
    items.sort(key=lambda it: (round(it[1][1] / 4), it[1][0]))

    for kind, bbox, payload in items:
        if kind == "i":
            if cur is None:
                continue
            w = bbox[2] - bbox[0]
            h = bbox[3] - bbox[1]
            if w < 20 or h < 20:
                continue
            cur["_images"].append((payload["xref"], pno))
            continue
        text = payload.strip()
        raw = payload
        m = CHAP_RE.match(text)
        if m:
            chapter = ROMAN[m.group(1)]
            in_heading = True
            continue
        mq = Q_RE.match(text)
        if mq:
            in_heading = False
            started = True
            num = int(mq.group(1))
            cur = {"question_number": num, "chapter_number": chapter, "page": pno,
                   "prompt_lines": [raw[mq.end():].strip()], "options": [], "_images": []}
            questions[num] = cur
            cur_opt = None
            continue
        if not started or cur is None or in_heading:
            continue
        if re.fullmatch(r"\s*\d{1,3}\s*", text):  # page number
            continue
        mo = OPT_RE.match(text)
        underlined = any(
            u.y0 >= bbox[1] + (bbox[3] - bbox[1]) * 0.5 and u.y1 <= bbox[3] + 3
            and u.x1 > bbox[0] and u.x0 < bbox[2]
            and (min(u.x1, bbox[2] + 2) - max(u.x0, bbox[0] - 2)) > 0.6 * (u.x1 - u.x0)
            for u in unders
        )
        if mo:
            idx = int(mo.group(1))
            cur_opt = {"index": idx, "lines": [raw[mo.end():].strip()], "underlined_lines": int(underlined), "total_lines": 1}
            cur["options"].append(cur_opt)
        elif cur_opt is not None:
            cur_opt["lines"].append(text)
            cur_opt["total_lines"] += 1
            cur_opt["underlined_lines"] += int(underlined)
        else:
            cur["prompt_lines"].append(text)

out = []
for num in sorted(questions):
    q = questions[num]
    opts = []
    for o in q["options"]:
        opts.append({"index": o["index"], "text": " ".join(x.strip() for x in o["lines"]).strip(),
                     "underlined": o["underlined_lines"] > 0,
                     "all_lines_underlined": o["underlined_lines"] == o["total_lines"]})
    opts.sort(key=lambda o: o["index"])
    correct = [o["index"] for o in opts if o["underlined"]]
    saved = []
    seen = set()
    for k, (xref, pno) in enumerate(q["_images"], start=1):
        if xref in seen:
            continue
        seen.add(xref)
        pix = pymupdf.Pixmap(doc, xref)
        if pix.colorspace is not None and pix.colorspace.n > 3:
            pix = pymupdf.Pixmap(pymupdf.csRGB, pix)
        name = f"q_{num:03d}.png" if len(q["_images"]) == 1 else f"q_{num:03d}_{k}.png"
        pix.save(str(img_dir / name))
        saved.append(name)
    out.append({"question_number": num, "chapter_number": q["chapter_number"], "page": q["page"],
                "prompt": " ".join(x.strip() for x in q["prompt_lines"]).strip(),
                "options": opts, "correct_indexes": correct, "images": saved})

(out_dir / "questions_extracted.json").write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")

# ---- validation report
nums = [q["question_number"] for q in out]
rep = []
rep.append(f"questions parsed: {len(out)} (expected 600); missing: {sorted(set(range(1,601))-set(nums))}")
by_ch = {}
for q in out:
    by_ch[q["chapter_number"]] = by_ch.get(q["chapter_number"], 0) + 1
rep.append(f"per chapter: {dict(sorted(by_ch.items()))} (expected 180,25,58,37,185,115)")
cnt = {}
for q in out:
    cnt[len(q["options"])] = cnt.get(len(q["options"]), 0) + 1
rep.append(f"option-count distribution: {dict(sorted(cnt.items()))}")
no_ans = [q["question_number"] for q in out if len(q["correct_indexes"]) == 0]
multi = [q["question_number"] for q in out if len(q["correct_indexes"]) > 1]
rep.append(f"no underline answer: {len(no_ans)} -> {no_ans[:40]}")
rep.append(f"multiple underlined: {len(multi)} -> {multi[:40]}")
partial = [q["question_number"] for q in out for o in q["options"] if o["underlined"] and not o["all_lines_underlined"]]
rep.append(f"answer option only partly underlined: {len(partial)} -> {partial[:40]}")
imgq = [q["question_number"] for q in out if q["images"]]
rep.append(f"questions with images: {len(imgq)}; total image files: {sum(len(q['images']) for q in out)}")
rep.append(f"questions with >1 image: {[q['question_number'] for q in out if len(q['images'])>1]}")
rep.append(f"empty prompt: {[q['question_number'] for q in out if not q['prompt']]}")
(out_dir / "report.txt").write_text("\n".join(rep), encoding="utf-8")
print("\n".join(rep))
