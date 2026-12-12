"""Parser for rpsc.rajasthan.gov.in homepage: links whose text starts with
a date, e.g. "11/12/2026 Result ... for Asst. Prof."."""
import html
import re
from datetime import datetime
from urllib.parse import urljoin

from common import fetch, make_id

SOURCE = "rpsc.rajasthan.gov.in"
BODY = "RPSC"
URL = "https://rpsc.rajasthan.gov.in/"


def scrape():
    items, seen = [], set()
    for href, text in re.findall(r"<a\s[^>]*href=[\"']([^\"']+)[\"'][^>]*>(.*?)</a>", fetch(URL), re.S | re.I):
        text = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", text))).strip()
        m = re.match(r"(\d{2}/\d{2}/\d{4})\s+(.+)", text)
        link = urljoin(URL, href.strip())
        if not m or link in seen:
            continue
        seen.add(link)
        items.append({"id": make_id(SOURCE, link), "body": BODY, "title": m.group(2),
                      "posted_date": datetime.strptime(m.group(1), "%d/%m/%Y").date().isoformat(),
                      "source": SOURCE, "link": link})
    return items
