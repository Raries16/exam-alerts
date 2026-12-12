"""Sorting notices into sections and building short headings.

Section: by keywords (English + Hindi) in the official title. A parser may
pass a "section_hint" when the website itself groups the notice (e.g. a
page that only lists open advertisements).

Short heading: BODY + exam + type + year, built by fixed rules. If a clean
heading can't be built, None is returned and the app shows the official
title instead (agreed fallback)."""
import re

# Checked in this order: a "result of a recruitment exam" is a Result,
# an "admit card for a recruitment" is an Admit Card, and so on.
KEYWORDS = [
    ("Answer Key", ["answer key", "answer-key", "provisional key", "final key",
                    "उत्तर कुंजी"]),
    ("Admit Card", ["admit card", "e-admit", "call letter", "city slip", "exam city",
                    "city intimation", "intimation of exam district", "information slip",
                    "प्रवेश पत्र", "सिटी स्लिप", "परीक्षा जनपद"]),
    ("Result", ["result", "merit list", "cut off", "cutoff", "cut-off", "selection list",
                "final recommendation", "score card", "scorecard", "marks",
                "परिणाम", "चयन सूची", "प्राप्तांक"]),
    ("Latest Job", ["recruitment", "advertisement", "advt", "vacancy", "vacancies",
                    "online form", "apply online", "notification for",
                    "भर्ती", "रिक्ति"]),
]
TYPE_WORD = {"Latest Job": "Recruitment", "Admit Card": "Admit Card",
             "Answer Key": "Answer Key", "Result": "Result"}


def section_for(title, hint=None):
    t = title.lower()
    for name, words in KEYWORDS:
        if any(w in t for w in words):
            return name
    return hint or "Other"


def _is_english(s):
    hindi = sum(1 for c in s if "ऀ" <= c <= "ॿ")
    return hindi <= len(s) * 0.05


# Words that describe the notice, not the exam: removed from the exam name.
NOISE = re.compile(
    r"\b(important|public|notice|notices|release of|information regarding|regarding|"
    r"uploading of|tentative|provisional|final|revised|corrigendum|addendum|"
    r"results?|admit cards?|answer keys?|merit list|cut ?off marks?|call letters?|"
    r"along with.*|for the candidates of|candidates of|schedule.*|instructions.*|"
    r"the post of|post of|recruitment of|recruitment for|recruitment|"
    r"advt\.?\s*no\.?.*|advertisement.*|\(.*?\)|examination|exam|competitive|"
    r"online form|main|mains|model|comp|comp\.|vacancy|vacancies|list|preamble|press note|"
    r"for|of|the|and|to|in|on)\b", re.I)


def _clean_name(part):
    name = NOISE.sub(" ", re.sub(r"20\d\d(-\d\d)?", " ", part))
    name = re.sub(r"[^\w&/.\- ]", " ", name)
    name = " ".join(name.split()).strip(" .-/&")
    name = re.sub(r"\s*[-/]\s*$|^\s*[-/]\s*", "", name)
    return name if 2 <= len(name) <= 45 else None


def _exam_name(title):
    t = re.sub(r"\(.*?\)", " ", title)            # drop bracketed parts
    t = re.sub(r"^\s*\d+\s*-\s*exam\s*/\s*20\d\d\s*-?", " ", t, flags=re.I)  # "25-Exam/2026-"
    t = re.sub(r"/\d+\b", " ", t)                  # trailing codes like "/25"
    parts = [p for p in re.split(r"\s[-–:|]\s|:\s", t) if re.search(r"[A-Za-z]{3}", p)]
    # "Forester 2026 : Schedule ..." - the part with the year usually names
    # the exam; use it if it gives a usable name, else the longest other part.
    with_year = [n for n in map(_clean_name, [p for p in parts if re.search(r"20\d\d", p)]) if n]
    if with_year:
        return max(with_year, key=len)
    others = [n for n in map(_clean_name, parts) if n]
    return max(others, key=len) if others else None


def short_heading(body, title, section, posted_year=None):
    """posted_year is used when the title itself mentions no year."""
    if section == "Other" or not _is_english(title):
        return None
    m = re.search(r"\b(20\d\d)\b", title)
    year = m.group(1) if m else posted_year
    exam = _exam_name(title)
    if not year or not exam:
        return None
    if exam.lower().startswith(body.lower()):
        exam = exam[len(body):].strip()
    heading = " ".join(f"{body} {exam} {TYPE_WORD[section]} {year}".split())
    return heading if len(heading) <= 70 else None
