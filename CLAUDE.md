# Project brief: Exam Alerts (Android app for students)

Open this folder in Claude Code and say: "Read CLAUDE.md and start with Phase 1."

## Background (decisions so far)
- I'm in India. The app is for students; goal is to publish it on Google Play later.
- Account type for Play Store (organisation registered in India vs personal) is still undecided; not needed until Phase 4.
- I will test with a few friends (sharing the APK) before publishing.
- There is no official API for the source websites, so the data comes from scraping their public notification pages.
- The screens were designed first and approved. Visual reference files are in `design-reference/` (open the .html files in a browser, they are phone-sized 390x844). Match them closely.

## What we are building
An Android app for students in India. It shows all new exam notifications from a few official websites in one feed, so students don't have to visit each site. A daily job checks the websites and adds new notifications. The app only reads the results.

I am not a developer. Explain choices briefly, run the commands yourself, fix build errors yourself, and tell me exactly what I need to do by hand (installing tools, accounts, etc.). Work in phases and stop after each one so I can test.

## Phases
1. **App with sample data.** Build the screens below, reading from a local `notifications.json`. Produce a debug APK I can install on my phone to test.
2. **Scraper.** A script that reads the source websites and writes new items into `notifications.json`. Run daily on GitHub Actions (free) and commit the updated file. The app loads that file from the repo's raw URL (with an offline cache).
3. **Push notifications.** Firebase Cloud Messaging alert when new items are found.
4. **Play Store release.** Build a signed Android App Bundle (.aab), app icon, privacy policy page, store listing text.

Start with Phase 1 only.

## Tech choice
Pick the simplest stack that gives me an installable APK and later an AAB on my computer (Flutter or Expo/React Native are both fine). Tell me which you chose and why in two lines. Keep the code simple and well commented.

## Data format (`notifications.json`)
Each notification:
- `id` (stable unique string, e.g. a hash of source + link)
- `category` (e.g. SSC, UPSC, Banking, Railways; the list will change)
- `title`
- `posted_date` (YYYY-MM-DD)
- `last_date` (YYYY-MM-DD, optional)
- `source` (website name)
- `link` (official notification URL, required)
- `summary` (short text, optional)

Use clearly fake sample data in Phase 1, and show a small "Sample data" label in the app while it is in use.

## Screens (design is approved)
Phone layout, light theme, rounded cards, 44px minimum touch targets.

**Colors:** background `#F6F7F9`, text `#14213D`, secondary text `#5B6472`, borders `#E3E6EB`, cards white, primary blue `#1F4FD8`, category chip background `#EAF0FF`, deadline orange `#B93E00`. Font: Inter (or system font).

**1. Home feed**
- Header: "Exam Alerts" with subtitle "All notifications, one place", and a bell icon button on the right.
- Search box: "Search exams or notifications".
- Category chips in a horizontal row: All (selected = dark navy fill, white text), then the categories.
- List grouped under "TODAY" and "EARLIER" headings.
- Card: category chip (top left), blue "New" badge (top right, only if not opened yet; otherwise show the posted date), title (16px semibold), calendar icon with "Last date: 4 Jan 2027" in orange, and a bookmark button to save.
- Bottom bar with three tabs: Feed, Saved, Settings (active tab in blue).

**2. Notification detail**
- Back button and bookmark button at the top.
- Category chip, large title, "Source: ssc.gov.in · Posted 2 Dec 2026".
- A card with rows: Notification date, Applications open (if known), Last date to apply (orange).
- Short summary text.
- Large blue button "Open official notification" (opens the link in the browser).
- Small centered note: "Details may change. Verify on the official website."

**3. Saved** tab: same cards, only saved ones. Empty state with a short message.

**4. Settings** tab: choose which categories to show, and an "About" section with the verify-on-official-site disclaimer.

## Behavior
- Newest first. Search matches title and category. Saved items and "opened" state are stored on the device.
- Works offline with the last loaded data.
- No login, no ads, no tracking for now.

## Important rules
- Always show the source and a link to the official notification. Never present scraped text as official.
- Scraper (Phase 2): respect each site's robots.txt and terms, use a polite request rate (once an hour; changed from once a day on 10 Dec 2026), handle a site failing without breaking the others, and keep one small parser per website so a layout change only breaks that one.

## First reply I want from you
1. The stack you chose and why (two lines).
2. What I need to install on my computer, step by step.
3. Then start building Phase 1.
