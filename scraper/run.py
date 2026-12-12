"""Run the source parsers and write the data files the app reads.

Two modes (agreed split, because 4 state websites block GitHub's
servers outside India):

  python3 scraper/run.py           GitHub, hourly. Scrapes the 5 sites
                                   below, adds the Mac's file, writes:
      data/notifications_v2.json   all sources, new format (current app)
      data/notifications.json      SSC + IBPS only, old format, so older
                                   app versions keep working
  python3 scraper/run.py --mac     Your Mac, every 3 hours. Scrapes the 4
                                   state sites into data/mac_items.json.

One failing site is skipped (its last known notices are kept). Alerts
(GitHub run marked failed, so the owner is emailed), at most once a day:
  - a site failed 6 runs in a row, or
  - the Mac hasn't uploaded for 24 hours."""
import json
import os
import sys
from datetime import datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(__file__))
from common import link_works  # noqa: E402
from sections import section_for, short_heading  # noqa: E402
from sources import bpsc, ibps, nta, rpsc, rssb, ssc, upessc, uppsc, upsssc  # noqa: E402

GITHUB_SOURCES = [ssc, ibps, nta, uppsc, bpsc]
MAC_SOURCES = [upsssc, upessc, rpsc, rssb]
HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "..", "data")
OUT_V2 = os.path.join(DATA, "notifications_v2.json")
OUT_OLD = os.path.join(DATA, "notifications.json")
MAC_FILE = os.path.join(DATA, "mac_items.json")
# GitHub's failure counts between runs (kept by GitHub's cache).
STATUS = os.environ.get("STATUS_FILE", os.path.join(HERE, ".status.json"))
ALERT_AFTER = 6          # failed runs in a row before an alert
MAC_SILENT_HOURS = 24    # no Mac upload for this long -> alert
ALERT_EVERY_HOURS = 24   # repeat an ongoing alert at most once a day
KEEP_DAYS = 90           # last 90 days, plus older notices still open
NOW = datetime.now(timezone.utc)
TODAY = (NOW + timedelta(hours=5, minutes=30)).date()  # India date


def _load(path, default):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def _dump(path, data):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)


def collect(sources, prev_items, status):
    """Scrape each source. Returns raw items; a failed site keeps its
    previous items. status = {source: failures in a row}, updated."""
    prev = {i["id"]: i for i in prev_items}
    out = []
    for src in sources:
        try:
            items = src.scrape()
            if not items:
                raise ValueError("0 items: layout may have changed")
            status[src.SOURCE] = 0
            print(f"{src.SOURCE}: {len(items)} items")
        except Exception as e:  # keep going with the other sites
            status[src.SOURCE] = status.get(src.SOURCE, 0) + 1
            print(f"{src.SOURCE}: FAILED ({status[src.SOURCE]} in a row) - {e}")
            out += [i for i in prev_items if i["source"] == src.SOURCE]
            continue
        fallback = getattr(src, "CHECK_LINKS_FALLBACK", None)
        for it in items:
            p = prev.get(it["id"])
            # No posting date on the site: date = when we first saw it.
            if it.get("first_seen"):
                it["posted_date"] = p["posted_date"] if p else TODAY.isoformat()
            else:
                it.pop("first_seen", None)
            if fallback:  # check each new link once; reuse the earlier result
                it["link"] = p["link"] if p else (it["link"] if link_works(it["link"]) else fallback)
            out.append(it)
    return out


def run_mac():
    old = _load(MAC_FILE, {})
    status = old.get("status", {})
    prev = old.get("items")
    if prev is None:  # first run: start from the notices already published
        mine = {s.SOURCE for s in MAC_SOURCES}
        prev = [i for i in _load(OUT_V2, {}).get("notifications", []) if i["source"] in mine]
    items = collect(MAC_SOURCES, prev, status)
    os.makedirs(DATA, exist_ok=True)
    # Always written (with the time) so GitHub can tell the Mac is alive.
    _dump(MAC_FILE, {"uploaded_at": NOW.isoformat(timespec="seconds"),
                     "status": status, "items": items})
    print(f"Mac total: {len(items)}")


def _finish(it):
    """Raw item -> the app's format, with section and short heading."""
    if "section" in it:  # kept from the earlier file: already done
        return it
    section = section_for(it["title"], it.get("section_hint"))
    item = {"id": it["id"], "body": it["body"], "section": section,
            "title": it["title"],
            "heading": short_heading(it["body"], it["title"], section, it["posted_date"][:4]),
            "posted_date": it["posted_date"], "source": it["source"], "link": it["link"]}
    for k in ("first_seen", "applications_open", "last_date"):
        if it.get(k):
            item[k] = it[k]
    return item


def run_github():
    old_v2 = _load(OUT_V2, {}).get("notifications", [])
    status = _load(STATUS, {})
    gh_sources = {s.SOURCE for s in GITHUB_SOURCES}
    raw = collect(GITHUB_SOURCES, [i for i in old_v2 if i["source"] in gh_sources],
                  status.setdefault("sites", {}))
    mac = _load(MAC_FILE, {})
    raw += mac.get("items", [])

    # Old file: same behaviour as before (keeps history, SSC + IBPS only).
    old = _load(OUT_OLD, {}).get("notifications", [])
    merged = {i["id"]: i for i in old}
    for i in raw:
        if i["source"] in (ssc.SOURCE, ibps.SOURCE) and "section" not in i:
            merged[i["id"]] = {k: v for k, v in i.items()
                               if k not in ("body", "section_hint", "first_seen")}
    legacy = sorted(merged.values(), key=lambda i: i["posted_date"], reverse=True)
    if legacy != old:
        _dump(OUT_OLD, {"is_sample": False, "generated_at": NOW.isoformat(timespec="seconds"),
                        "notifications": legacy})

    v2 = [_finish(i) for i in raw]
    cutoff = (TODAY - timedelta(days=KEEP_DAYS)).isoformat()
    v2 = [i for i in v2 if i["posted_date"] >= cutoff or i.get("last_date", "") >= TODAY.isoformat()]
    v2.sort(key=lambda i: (i["posted_date"], i["id"]), reverse=True)
    changed = v2 != old_v2
    if changed:
        _dump(OUT_V2, {"is_sample": False, "generated_at": NOW.isoformat(timespec="seconds"),
                       "notifications": v2})
    print(f"Total: {len(v2)}  Changed: {changed}")

    # Alerts.
    problems = [f"{s} failed {n} runs in a row (GitHub)"
                for s, n in status["sites"].items() if n >= ALERT_AFTER]
    problems += [f"{s} failed {n} runs in a row (Mac)"
                 for s, n in mac.get("status", {}).items() if n >= ALERT_AFTER]
    try:
        mac_age = NOW - datetime.fromisoformat(mac["uploaded_at"])
    except (KeyError, ValueError):
        mac_age = timedelta(days=999)
    if mac_age >= timedelta(hours=MAC_SILENT_HOURS):
        problems.append(f"Mac has not uploaded for {int(mac_age.total_seconds() // 3600)} hours")
    send = False
    if problems:
        for p in problems:
            print("PROBLEM:", p)
        last = status.get("last_alert")
        if not last or NOW - datetime.fromisoformat(last) >= timedelta(hours=ALERT_EVERY_HOURS):
            status["last_alert"] = NOW.isoformat(timespec="seconds")
            send = True
        else:
            print("Alert already sent in the last 24 hours; not repeating yet.")
    else:
        status.pop("last_alert", None)  # recovered: next problem alerts at once
    _dump(STATUS, status)
    if send:
        print("ALERT: emailing the owner (run marked failed).")
        sys.exit(1)


if __name__ == "__main__":
    run_mac() if "--mac" in sys.argv else run_github()
