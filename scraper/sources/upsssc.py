"""Parser for upsssc.gov.in. The homepage loads notices and live
advertisements as JSON with POST requests (found in the browser)."""
import json
from datetime import datetime

from common import fetch, make_id

SOURCE = "upsssc.gov.in"
BODY = "UPSSSC"
BASE = "https://upsssc.gov.in/"
HDR = ("Content-Type: application/json; charset=utf-8",)


def _rows(method):
    d = json.loads(fetch(BASE + "Default.aspx/" + method, post="{}", headers=HDR))["d"]
    d = json.loads(d) if isinstance(d, str) else d
    return d.get("data", d) if isinstance(d, dict) else d


def _dmy(s):
    try:
        return datetime.strptime(s, "%d/%m/%Y").date().isoformat()
    except (TypeError, ValueError):
        return None


def scrape():
    items = []
    # 1. Notices (mostly Hindi titles), date as YYYYMMDD.
    for r in _rows("GetNotice"):
        title = " ".join((r.get("notice_Caption") or "").split())
        href = r.get("href_URL") or ""
        link = href if href.startswith("http") else (BASE + href if href else BASE)
        e = r.get("entry_Date") or ""
        if title and len(e) == 8:
            items.append({"id": make_id(SOURCE, link + title), "body": BODY,
                          "title": title, "posted_date": f"{e[:4]}-{e[4:6]}-{e[6:]}",
                          "source": SOURCE, "link": link})
    # 2. Live advertisements (English), with advert date and last date.
    for r in _rows("GetLiveAdvertisements"):
        title = " ".join((r.get("exam_Name_Other") or "").split())
        posted = _dmy(r.get("advertisement_Date"))
        link = r.get("pathurl") or BASE + "AllNotifications.aspx"
        if not title or not posted:
            continue
        item = {"id": make_id(SOURCE, link + title), "body": BODY, "title": title,
                "posted_date": posted, "source": SOURCE, "link": link,
                "section_hint": "Latest Job"}  # the site lists these as advertisements
        if _dmy(r.get("app_Reg_LastDate")):
            item["last_date"] = _dmy(r.get("app_Reg_LastDate"))
        items.append(item)
    return items
