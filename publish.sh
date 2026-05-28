#!/usr/bin/env python3
import sys
import os
import re
import json
import subprocess
import time
import urllib.request
import urllib.error
import base64
import markdown as md_lib
from datetime import datetime, timezone
from pathlib import Path

SCRIPT_DIR = Path(__file__).parent.resolve()
DATA_DIR   = SCRIPT_DIR / "data"

CONFLUENCE_BASE = "https://g2crowd.atlassian.net/wiki"
SPACE_KEY       = "SR"
EMAIL           = os.environ.get("CONFLUENCE_EMAIL", "ahenderson@g2.com")
API_TOKEN       = os.environ["CONFLUENCE_API_TOKEN"]

TODAY = datetime.now(timezone.utc).strftime("%Y-%m-%d")


def auth_header():
    creds = base64.b64encode(f"{EMAIL}:{API_TOKEN}".encode()).decode()
    return {"Authorization": f"Basic {creds}", "Content-Type": "application/json"}


def confluence_request(method, path, body=None):
    url = f"{CONFLUENCE_BASE}{path}"
    data = json.dumps(body).encode() if body else None
    req = urllib.request.Request(url, data=data, headers=auth_header(), method=method)
    try:
        with urllib.request.urlopen(req) as resp:
            return json.loads(resp.read())
    except urllib.error.HTTPError as e:
        err = e.read().decode()
        try:
            return {"_error": True, "status": e.code, "detail": json.loads(err)}
        except Exception:
            return {"_error": True, "status": e.code, "detail": err}


def parse_frontmatter(text):
    if not text.startswith("---\n"):
        return {}, text
    end = text.find("\n---\n", 4)
    if end == -1:
        return {}, text
    fm_block = text[4:end]
    body = text[end + 5:]
    fm = {}
    for line in fm_block.splitlines():
        if ":" in line:
            k, _, v = line.partition(":")
            fm[k.strip()] = v.strip().strip('"')
    return fm, body


def extract_h1(text):
    for line in text.splitlines():
        if line.startswith("# "):
            return line[2:].strip()
    return None


def md_to_storage(body_md):
    return md_lib.markdown(body_md, extensions=["tables", "fenced_code", "nl2br", "attr_list"])


def is_template(name):
    return name.startswith("TEMPLATE") or name.startswith("PLAYBOOK_TEMPLATE")


def find_all_publishable():
    files = []
    for path in sorted(DATA_DIR.rglob("*.md")):
        if is_template(path.name):
            continue
        fm, _ = parse_frontmatter(path.read_text())
        if fm.get("confluence_page_id", "").strip():
            files.append(path)
    return files


def find_changed():
    # Files changed in the last commit
    r1 = subprocess.run(["git", "diff-tree", "--no-commit-id", "-r", "--name-only", "HEAD"], capture_output=True, text=True, cwd=SCRIPT_DIR)
    # Files staged or unstaged (for when run outside a commit hook context)
    r2 = subprocess.run(["git", "diff", "--name-only", "HEAD"], capture_output=True, text=True, cwd=SCRIPT_DIR)
    r3 = subprocess.run(["git", "diff", "--cached", "--name-only"], capture_output=True, text=True, cwd=SCRIPT_DIR)
    changed = set(r1.stdout.strip().splitlines()) | set(r2.stdout.strip().splitlines()) | set(r3.stdout.strip().splitlines())
    files = []
    for rel in sorted(changed):
        path = SCRIPT_DIR / rel
        if not path.exists() or path.suffix != ".md":
            continue
        fm, _ = parse_frontmatter(path.read_text())
        if fm.get("confluence_page_id", "").strip():
            files.append(path)
    return files


def publish_file(path):
    path = Path(path).resolve()
    rel = path.relative_to(SCRIPT_DIR)
    text = path.read_text()
    fm, body = parse_frontmatter(text)

    if is_template(path.name):
        return "SKIP", f"{rel} — template file"

    page_id = fm.get("confluence_page_id", "").strip()
    if not page_id:
        return "SKIP", f"{rel} — no confluence_page_id"

    title = extract_h1(body) or path.stem
    storage = md_to_storage(body)

    current = confluence_request("GET", f"/rest/api/content/{page_id}?expand=version")
    if current.get("_error"):
        return "ERROR", f"{rel} — could not fetch page {page_id}: {current.get('status')} {current.get('detail','')}"
    current_version = current.get("version", {}).get("number", 1)

    result = confluence_request("PUT", f"/rest/api/content/{page_id}", {
        "id": page_id,
        "type": "page",
        "status": "current",
        "title": title,
        "body": {"storage": {"value": storage, "representation": "storage"}},
        "version": {"number": current_version + 1, "message": f"Published from local — {TODAY}"}
    })

    if result.get("_error"):
        detail = result.get("detail", "")
        if isinstance(detail, dict):
            detail = detail.get("message", json.dumps(detail))
        return "ERROR", f"{rel} — {result.get('status')} {detail}"

    webui = result.get("_links", {}).get("webui", "")
    return "OK", f"{rel} → page {page_id}  {CONFLUENCE_BASE}{webui}"


def create_page(path):
    path = Path(path).resolve()
    rel = path.relative_to(SCRIPT_DIR)
    text = path.read_text()
    fm, body = parse_frontmatter(text)

    title = extract_h1(body) or path.stem
    storage = md_to_storage(body)

    result = confluence_request("POST", "/rest/api/content", {
        "type": "page",
        "status": "current",
        "title": title,
        "space": {"key": SPACE_KEY},
        "body": {"storage": {"value": storage, "representation": "storage"}}
    })

    if result.get("_error"):
        detail = result.get("detail", "")
        if isinstance(detail, dict):
            detail = detail.get("message", json.dumps(detail))
        return "ERROR", f"{rel} — {result.get('status')} {detail}"

    new_page_id = result["id"]
    webui = result.get("_links", {}).get("webui", "")

    if text.startswith("---\n"):
        new_text = re.sub(r'^---\n', f'---\nconfluence_page_id: "{new_page_id}"\n', text, count=1)
    else:
        new_text = f'---\nconfluence_page_id: "{new_page_id}"\n---\n\n{text}'
    path.write_text(new_text)

    return "CREATED", f"{rel} → page {new_page_id}  {CONFLUENCE_BASE}{webui}  (frontmatter updated)"


def cmd_status():
    print(f"\n{'FILE':<65} {'PAGE ID':<15} STATE")
    print("─" * 100)
    for path in sorted(DATA_DIR.rglob("*.md")):
        rel = str(path.relative_to(SCRIPT_DIR))
        fm, _ = parse_frontmatter(path.read_text())
        page_id = fm.get("confluence_page_id", "").strip()
        if not page_id:
            print(f"{rel:<65} {'—':<15} no page id")
            continue
        current = confluence_request("GET", f"/rest/api/content/{page_id}?expand=version")
        if current.get("_error"):
            state = f"ERROR {current.get('status')}"
        else:
            state = f"v{current.get('version',{}).get('number','?')}"
        print(f"{rel:<65} {page_id:<15} {state}")


def run(command):
    ts = datetime.now().strftime("%I:%M %p")
    print(f"\n{ts} — Publishing ({command})")
    print("─" * 60)

    results = {"OK": [], "SKIP": [], "ERROR": [], "CREATED": []}

    if command == "status":
        cmd_status()
        return

    if command.startswith("create "):
        target = command[7:].strip()
        status, msg = create_page(SCRIPT_DIR / target)
        print(f"{status:<8} {msg}")
        results[status].append(msg)

    elif command == "all":
        files = find_all_publishable()
        if not files:
            print("No files with a confluence_page_id found.")
            return
        for f in files:
            status, msg = publish_file(f)
            print(f"{status:<8} {msg}")
            results[status].append(msg)

    elif command == "changed":
        files = find_changed()
        if not files:
            print("No changed files with a confluence_page_id.")
            return
        for f in files:
            status, msg = publish_file(f)
            print(f"{status:<8} {msg}")
            results[status].append(msg)

    else:
        target = SCRIPT_DIR / command
        if not target.exists():
            print(f"ERROR   File not found: {target}")
            return
        status, msg = publish_file(target)
        print(f"{status:<8} {msg}")
        results[status].append(msg)

    print("─" * 60)
    parts = []
    if results["OK"] or results["CREATED"]:
        parts.append(f"Published: {len(results['OK']) + len(results['CREATED'])}")
    if results["SKIP"]:
        parts.append(f"Skipped: {len(results['SKIP'])}")
    if results["ERROR"]:
        parts.append(f"Errors: {len(results['ERROR'])}")
    print("  ".join(parts) if parts else "Nothing to do.")


def main():
    os.chdir(SCRIPT_DIR)
    command = " ".join(sys.argv[1:]) if len(sys.argv) > 1 else "all"
    interval = int(os.environ.get("INTERVAL", "0"))
    run(command)
    if interval > 0:
        print(f"\nContinuous mode — re-publishing every {interval // 60}m.")
        while True:
            time.sleep(interval)
            run(command)


if __name__ == "__main__":
    main()
