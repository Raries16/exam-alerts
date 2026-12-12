"""Parser for upessc.up.gov.in notice board (loaded as JSON with a POST
request). Each board entry can hold several notices (PDF links)."""
import html
import json
import re

from common import fetch, make_id

SOURCE = "upessc.up.gov.in"
BODY = "UPESSC"
BASE = "https://upessc.up.gov.in"


def _clean(s):
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", s))).strip()


def scrape():
    raw = json.loads(fetch(BASE + "/Home/Get_WhatsNew", post="",
                           headers=("X-Requested-With: XMLHttpRequest",)))
    rows = json.loads(raw) if isinstance(raw, str) else raw
    items = []
    for r in rows:
        group = _clean(r.get("notice_title_english") or "")
        date = (r.get("created_date") or "")[:10]
        for href, text in re.findall(r'href="([^"]+)"[^>]*>(.*?)</a>',
                                     r.get("notice_details") or "", re.S):
            text = _clean(text)
            if not href.lower().endswith(".pdf") or not text:
                continue  # skip bare "Click Here" login links
            link = href if href.startswith("http") else BASE + href
            items.append({"id": make_id(SOURCE, link), "body": BODY,
                          "title": f"{group} – {text}" if group else text,
                          "posted_date": date, "source": SOURCE, "link": link})
    return items
