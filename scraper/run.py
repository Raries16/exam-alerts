"""Run every source parser and write the data files the app reads.

Usage:  python3 scraper/run.py

Writes:
  data/notifications_v2.json  - all sources, new format (current app)
  data/notifications.json     - SSC + IBPS only, old format, so older app
                                versions keep working (agreed)
One failing site is reported and skipped (its last known notices are kept);
the others still update. The run is marked failed (GitHub emails the owner)
only when a site has failed 6 runs (hours) in a row."""
import json
import os
import sys
from datetime import date, datetime, timedelta, timezone

sys.path.insert(0, os.path.dirname(__file__))
from common import link_works  # noqa: E402
from sections import section_for, short_heading  # noqa: E402
from sources import bpsc, ibps, nta, rpsc, rssb, ssc, upessc, uppsc, upsssc  # noqa: E402

SOURCES = [ssc, ibps, nta, uppsc, upsssc, upessc, rpsc, rssb, bpsc]
HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "..", "data")
OUT_V2 = os.path.join(DATA, "notifications_v2.json")
OUT_OLD = os.path.join(DATA, "notifications.json")
# Failure counts between runs (kept by GitHub's cache, not committed).
STATUS = os.environ.get("STATUS_FILE", os.path.join(HERE, ".status.json"))
ALERT_AFTER = 6  # failed runs in a row before the owner is emailed
KEEP_DAYS = 90   # notices from the last 90 days, plus older ones still open
TODAY = datetime.now(timezone(timedelta(hours=5, minutes=30))).date()  # India time


def _load(path, default):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def _write_if_changed(path, items, before, extra):
    if items == before:
        return False
    with open(path, "w", encoding="utf-8") as f:
        json.dump({"is_sample": False,
                   "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                   **extra, "notifications": items}, f, ensure_ascii=False, indent=1)
    return True


def main():
    old_v2 = _load(OUT_V2, {}).get("notifications", [])
    prev = {i["id"]: i for i in old_v2}
    status = _load(STATUS, {})
    fresh, failed = [], []

    for src in SOURCES:
        try:
            items = src.scrape()
            if not items:
                raise ValueError("0 items: layout may have changed")
            status[src.SOURCE] = 0
            print(f"{src.SOURCE}: {len(items)} items")
        except Exception as e:  # keep going with the other sites
            status[src.SOURCE] = status.get(src.SOURCE, 0) + 1
            failed.append(src.SOURCE)
            print(f"{src.SOURCE}: FAILED ({status[src.SOURCE]} in a row) - {e}")
            # Keep this site's last known notices until it works again.
            fresh += [dict(i, _kept=True) for i in old_v2 if i["source"] == src.SOURCE]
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
            fresh.append(it)

    v2, legacy_new = [], []
    for it in fresh:
        if it.pop("_kept", False):
            v2.append(it)
            continue
        section = section_for(it["title"], it.pop("section_hint", None))
        heading = short_heading(it["body"], it["title"], section, it["posted_date"][:4])
        if it["source"] in (ssc.SOURCE, ibps.SOURCE):  # old file, old format
            legacy_new.append({k: v for k, v in it.items() if k != "body"})
        it.pop("category", None)
        item = {"id": it["id"], "body": it["body"], "section": section,
                "title": it["title"], "heading": heading,
                "posted_date": it["posted_date"], "source": it["source"], "link": it["link"]}
        for k in ("first_seen", "applications_open", "last_date"):
            if it.get(k):
                item[k] = it[k]
        v2.append(item)

    # Last 90 days, plus older notices whose last date hasn't passed (agreed).
    cutoff = (TODAY - timedelta(days=KEEP_DAYS)).isoformat()
    v2 = [i for i in v2 if i["posted_date"] >= cutoff or i.get("last_date", "") >= TODAY.isoformat()]
    v2.sort(key=lambda i: i["posted_date"], reverse=True)
    os.makedirs(DATA, exist_ok=True)
    changed = _write_if_changed(OUT_V2, v2, old_v2, {})

    # Old file: same behaviour as before (keeps history, SSC + IBPS only).
    old = _load(OUT_OLD, {}).get("notifications", [])
    merged = {i["id"]: i for i in old}
    for i in legacy_new:
        merged[i["id"]] = i
    legacy = sorted(merged.values(), key=lambda i: i["posted_date"], reverse=True)
    _write_if_changed(OUT_OLD, legacy, old, {})

    with open(STATUS, "w") as f:
        json.dump(status, f)
    print(f"Total: {len(v2)}  Changed: {changed}  Failed now: {failed or 'none'}")
    long_down = [s for s, n in status.items() if n >= ALERT_AFTER]
    if long_down:
        print(f"ALERT: down for {ALERT_AFTER}+ runs in a row: {long_down}")
        sys.exit(1)  # marks the GitHub run failed so the owner is emailed


if __name__ == "__main__":
    main()
