"""Parser for nta.gov.in (NTA's new website). It publishes notices as a
JSON list (found by watching the official page in a browser)."""
import json

from common import fetch, make_id

SOURCE = "nta.gov.in"
BODY = "NTA"
API = ("https://nta.gov.in/cms/api/notices?locale=en&populate=document"
       "&pagination%5Bpage%5D={page}&pagination%5BpageSize%5D=25")


def scrape():
    items = []
    for page in range(1, 5):  # 4 pages x 25 = up to 100 latest notices
        data = json.loads(fetch(API.format(page=page)))
        for n in data.get("data", []):
            title = " ".join((n.get("title") or "").split())
            date = n.get("issueDate") or (n.get("publishedAt") or "")[:10]
            doc = n.get("document") or {}
            # Official PDF if attached, else the notice's page on nta.gov.in.
            link = ("https://nta.gov.in/cms" + doc["url"]) if doc.get("url") else \
                f"https://nta.gov.in/notices/{n.get('documentId')}/"
            if title and date:
                items.append({"id": make_id(SOURCE, link), "body": BODY,
                              "title": title, "posted_date": date,
                              "source": SOURCE, "link": link})
        if page >= data.get("meta", {}).get("pagination", {}).get("pageCount", 1):
            break
    return items
