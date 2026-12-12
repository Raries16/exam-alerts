"""Parser for uppsc.up.nic.in "All Notifications" table (open
recruitments with advertisement number, dates and a link to the advert)."""
import html
import re
from datetime import datetime

from common import fetch, make_id

SOURCE = "uppsc.up.nic.in"
BODY = "UPPSC"
URL = "https://uppsc.up.nic.in/CandidatePages/Notifications.aspx"
HOME = "https://uppsc.up.nic.in/"


def _clean(s):
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", s))).strip()


def _d(s):
    m = re.search(r"\d{2}/\d{2}/\d{4}", s or "")
    return datetime.strptime(m.group(0), "%d/%m/%Y").date().isoformat() if m else None


def scrape():
    page = fetch(URL)
    items = []
    for row in re.findall(r"<tr.*?</tr>", page, re.S | re.I)[1:]:  # skip header
        cells = [_clean(c) for c in re.findall(r"<td[^>]*>(.*?)</td>", row, re.S | re.I)]
        if len(cells) < 6:
            continue
        exam, advt, start, last = cells[1], cells[3], cells[4], cells[5]
        m = re.search(r"View_Advertisement\.aspx\?ID=\d+&(?:amp;)?flag=E", row)
        # Direct advert page if present, else the official notifications page.
        link = ("https://uppsc.up.nic.in/OuterPages/" + m.group(0).replace("&amp;", "&")) if m else URL
        advt_no = advt.split(",")[0].strip()
        posted = _d(advt.split(",")[-1]) or _d(start)
        if not exam or not posted:
            continue
        item = {"id": make_id(SOURCE, link + advt_no), "body": BODY,
                "title": f"{exam} (Advt. No. {advt_no})" if advt_no else exam,
                "posted_date": posted, "source": SOURCE, "link": link,
                "section_hint": "Latest Job"}  # this page lists open applications
        if _d(start):
            item["applications_open"] = _d(start)
        if _d(last):
            item["last_date"] = _d(last)
        items.append(item)
    items += _whats_new()
    return items


def _whats_new():
    """Homepage "What's New" notices. They show no posting date, so the
    main script dates them by when we first see them ("First seen")."""
    out, seen = [], set()
    page = fetch(HOME)
    for title, href in re.findall(r"<a title='([^']+)' href=(Open_PDF_DB\.aspx\?[^\s>]+)", page):
        title = _clean(title).rstrip(".").strip()
        link = HOME + href
        if not title or link in seen:
            continue
        seen.add(link)
        out.append({"id": make_id(SOURCE, link), "body": BODY, "title": title,
                    "posted_date": None, "first_seen": True,
                    "source": SOURCE, "link": link})
    return out
