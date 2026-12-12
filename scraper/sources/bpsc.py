"""Parser for bpsc.bihar.gov.in homepage notices. The posting date is in
each PDF's file name (e.g. ..._BPSC-20261207-k1n7fl.pdf)."""
import html
import re

from common import fetch, make_id

SOURCE = "bpsc.bihar.gov.in"
BODY = "BPSC"
URL = "https://bpsc.bihar.gov.in/"


def scrape():
    items, seen = [], set()
    for href, text in re.findall(r'<a\s[^>]*href="([^"]+\.pdf)"[^>]*>(.*?)</a>', fetch(URL), re.S | re.I):
        text = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", text))).strip()
        d = re.search(r"BPSC-(\d{4})(\d{2})(\d{2})", href)
        if not d or len(text) < 15 or href in seen:
            continue  # no exact date in file name: skipped rather than guessed
        seen.add(href)
        items.append({"id": make_id(SOURCE, href), "body": BODY, "title": text,
                      "posted_date": f"{d.group(1)}-{d.group(2)}-{d.group(3)}",
                      "source": SOURCE, "link": href})
    return items
