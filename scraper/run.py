"""Run every source parser and merge new items into data/notifications.json.

Usage:  python3 scraper/run.py
One failing site is reported and skipped; the others still update."""
import json
import os
import sys
from datetime import datetime, timezone

sys.path.insert(0, os.path.dirname(__file__))
from sources import ibps, ssc  # one small parser per website

SOURCES = [ssc, ibps]
OUT = os.path.join(os.path.dirname(__file__), "..", "data", "notifications.json")


def main():
    existing, before = {}, []
    if os.path.exists(OUT):
        with open(OUT, encoding="utf-8") as f:
            for it in json.load(f).get("notifications", []):
                existing[it["id"]] = it
                before.append(it)

    added, failed = 0, []
    for src in SOURCES:
        try:
            items = src.scrape()
            print(f"{src.SOURCE}: {len(items)} items")
            if not items:
                failed.append(f"{src.SOURCE} (0 items: layout may have changed)")
            for it in items:
                if it["id"] not in existing:
                    added += 1
                existing[it["id"]] = it  # refresh with latest values
        except Exception as e:  # keep going with the other sites
            failed.append(f"{src.SOURCE} ({e})")
            print(f"{src.SOURCE}: FAILED – {e}")

    items = sorted(existing.values(), key=lambda i: i["posted_date"], reverse=True)
    if items == before:
        print("No changes; file left as is.")  # avoids an hourly commit
    else:
        os.makedirs(os.path.dirname(OUT), exist_ok=True)
        with open(OUT, "w", encoding="utf-8") as f:
            json.dump({
                "is_sample": False,
                "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                "notifications": items,
            }, f, ensure_ascii=False, indent=1)
    print(f"New: {added}  Total: {len(items)}  Failed: {failed or 'none'}")
    if failed:
        sys.exit(1)  # makes the hourly job show as failed so the owner is emailed


if __name__ == "__main__":
    main()
