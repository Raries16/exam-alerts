"""Shared helpers: polite HTTP fetching (robots.txt check) and IDs."""
import hashlib
import subprocess
import time
import urllib.robotparser
from urllib.parse import urlparse

USER_AGENT = "ExamAlertsBot/0.1 (student exam notification app; runs once a day)"
_robots = {}


def _get(url, post=None, headers=()):
    """Download with curl (secure HTTPS, follows redirects).
    post: request body for sites that load notices with a POST request.
    Returns (http_status, text)."""
    cmd = ["curl", "-sL", "-m", "30", "-A", USER_AGENT, "-w", "\n%{http_code}"]
    for h in headers:
        cmd += ["-H", h]
    if post is not None:
        cmd += ["-X", "POST", "--data-raw", post]
    cmd.append(url)
    r = subprocess.run(cmd, capture_output=True, text=True, errors="ignore")
    if r.returncode != 0:  # some govt servers drop connections: retry once
        time.sleep(10)
        r = subprocess.run(cmd, capture_output=True, text=True, errors="ignore")
    if r.returncode != 0:
        raise ConnectionError(f"curl error {r.returncode} for {url}")
    body, _, code = r.stdout.rpartition("\n")
    return int(code), body


def allowed(url):
    """True if the site's robots.txt permits us to fetch this URL.
    No robots.txt (404) = allowed. 401/403 = everything disallowed."""
    p = urlparse(url)
    base = f"{p.scheme}://{p.netloc}"
    if base not in _robots:
        rp = urllib.robotparser.RobotFileParser(base + "/robots.txt")
        status, body = _get(base + "/robots.txt")
        if status == 200:
            rp.parse(body.splitlines())
        elif status in (401, 403):
            rp.disallow_all = True
        else:
            rp.allow_all = True
        _robots[base] = rp
    return _robots[base].can_fetch(USER_AGENT, url)


def fetch(url, post=None, headers=()):
    """Download a page as text, after checking robots.txt. Waits 2 s first
    so we never hit a site quickly."""
    if not allowed(url):
        raise PermissionError(f"robots.txt disallows {url}")
    time.sleep(2)
    status, body = _get(url, post, headers)
    if status != 200:
        raise ConnectionError(f"HTTP {status} for {url}")
    return body


def link_works(url):
    """True if the link opens (HTTP 200). Used for sites with broken links."""
    if not allowed(url):
        return True  # not ours to check; keep the official link
    time.sleep(2)
    try:
        return _get(url)[0] == 200
    except ConnectionError:
        return False


def make_id(source, link):
    """Stable unique id = short hash of source + link."""
    return hashlib.sha1(f"{source}|{link}".encode()).hexdigest()[:16]
