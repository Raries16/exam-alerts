"""Parser for rssb.rajasthan.gov.in homepage news list:
"12-12-2026 - Forester 2026 : Schedule ..." linking to a PDF."""
import html
import re
from datetime import datetime

from common import fetch, make_id

SOURCE = "rssb.rajasthan.gov.in"
BODY = "RSSB"
URL = "https://rssb.rajasthan.gov.in/"
# Some RSSB PDF links are broken on RSSB's own site: run.py checks each new
# link once and uses the homepage (where the notice is listed) if broken.
CHECK_LINKS_FALLBACK = URL


# One entry: <span>dd-mm-yyyy</span> - <a href="...news_item/...pdf">title</a>
ITEM = re.compile(r'(\d{2}-\d{2}-\d{4})</span>\s*-\s*<a href="(https?://rssb\.rajasthan\.gov\.in/'
                  r'storage/news_item/[^"]+)"[^>]*>(.*?)</a>', re.S)


def scrape():
    page = re.sub(r"<!--.*?-->", "", fetch(URL), flags=re.S)  # drop commented-out demo items
    items, seen = [], set()
    for date, link, title in ITEM.findall(page):
        title = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", title))).strip()
        if link in seen or not title:
            continue
        seen.add(link)
        items.append({"id": make_id(SOURCE, link), "body": BODY, "title": title,
                      "posted_date": datetime.strptime(date, "%d-%m-%Y").date().isoformat(),
                      "source": SOURCE, "link": link})
    return items
