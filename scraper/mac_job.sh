#!/bin/bash
# Runs on the owner's Mac every 3 hours (launchd: com.examalerts.mac).
# Scrapes the 4 state websites that block GitHub, uploads
# data/mac_items.json, then asks GitHub to rebuild the app's file now.
set -u
GH="$HOME/development/gh/bin/gh"
cd "$(dirname "$0")/.." || exit 1
echo "=== $(date) ==="
git -c "credential.helper=!$GH auth git-credential" pull -q --rebase || exit 1
/usr/bin/python3 scraper/run.py --mac || exit 1
git add data/mac_items.json
git commit -q -m "Mac update: $(date -u '+%F %H:%M') UTC" || exit 0
git -c "credential.helper=!$GH auth git-credential" push -q || exit 1
"$GH" workflow run scrape.yml -R Raries16/exam-alerts
