"""Parser for ssc.gov.in "Notice Board".

The site loads its notice board from a JSON address (found by watching the
official page in a browser). If SSC changes it, only this file needs fixing."""
import json
import re
from datetime import datetime, timedelta, timezone
from urllib.parse import quote

from common import fetch, make_id

SOURCE = "ssc.gov.in"
CATEGORY = "SSC"
URL = ("https://ssc.gov.in/api/general-website/portal/notice-boards?page=1&limit=10"
       "&contentType=notice-boards&key=createdAt&order=DESC&isAttachment=true&language=english"
       "&attributes=id,headline,examId,contentType,redirectUrl,startDate,endDate,language,createdAt")
IST = timezone(timedelta(hours=5, minutes=30))


def scrape():
    data = json.loads(fetch(URL))
    items = []
    for row in data.get("data", []):
        title = re.sub(r"\s+", " ", row.get("headline") or "").strip()
        # Official link: the attached PDF, else the redirect URL given by SSC.
        link = None
        for att in row.get("attachments") or []:
            if att.get("path"):
                link = "https://ssc.gov.in/api/attachment/" + quote(att["path"].replace("\\", "/"))
                break
        if not link and row.get("redirectUrl"):
            link = row["redirectUrl"]
        if not title or not link or not row.get("createdAt"):
            continue  # never publish an item without an official link
        posted = datetime.fromisoformat(row["createdAt"].replace("Z", "+00:00")).astimezone(IST)
        items.append({
            "id": make_id(SOURCE, link),
            "category": CATEGORY,
            "body": "SSC",
            "title": title,
            "posted_date": posted.strftime("%Y-%m-%d"),
            "source": SOURCE,
            "link": link,
        })
    return items
