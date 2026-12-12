"""Parser for ibps.in "Recruitment" page (list of recruitments IBPS runs
for other organisations, with registration start/end dates)."""
import html
import re
from datetime import datetime

from common import fetch, make_id

SOURCE = "ibps.in"
CATEGORY = "IBPS"
URL = "https://www.ibps.in/index.php/recruitment/"

# One row = <a href="..."> ... org ... details ... start date ... end date </a>
ROW = re.compile(
    r'<a href="(?P<link>https://ibpsreg\.ibps\.in/[^"]+)"[^>]*>\s*<div class="detail-section">.*?'
    r'detail-first-heading">(?P<org>.*?)</div>.*?'
    r'detail-second-heading">(?P<details>.*?)</div>.*?'
    r'<div>(?P<start>\d{2}-\w{3}-\d{4})</div>\s*<div>(?P<end>\d{2}-\w{3}-\d{4})</div>',
    re.S)


def _clean(s):
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", s))).strip()


def _date(s):
    return datetime.strptime(s, "%d-%b-%Y").date()


def scrape():
    items, warnings = [], []
    for m in ROW.finditer(fetch(URL)):
        org, details = _clean(m["org"]), _clean(m["details"])
        start, end = _date(m["start"]), _date(m["end"])
        item = {
            "id": make_id(SOURCE, m["link"]),
            "category": CATEGORY,
            "body": org,  # the hiring organisation (agreed)
            "section_hint": "Latest Job",  # this page lists recruitments
            "title": f"{org} – {details}",
            # IBPS gives no "posted" date; registration start is the
            # earliest official date shown, so we use it.
            "posted_date": start.isoformat(),
            "applications_open": start.isoformat(),
            "last_date": end.isoformat(),
            "source": SOURCE,
            "link": m["link"],
        }
        if end < start:
            # Site shows an impossible date: don't guess, leave it out.
            del item["last_date"]
            warnings.append(f"IBPS: end date {m['end']} is before start for '{item['title']}', omitted")
        items.append(item)
    for w in warnings:
        print("WARNING:", w)
    return items
