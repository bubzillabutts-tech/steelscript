#!/usr/bin/env python3
import sys, os, re, html, json, tempfile, subprocess

BASE = "https://" + "rentry.co"
PREFIX = "steelpkg-"
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

def fetch_page(slug):
    url = f"{BASE}/{PREFIX}{slug}"
    res = subprocess.run(
        ["curl", "-sS", "-L", "-w", "\n%{http_code}", "-A", UA, url],
        capture_output=True, text=True, timeout=12
    )
    if res.returncode != 0 or "\n" not in res.stdout:
        return 0, ""
    body, code = res.stdout.rsplit("\n", 1)
    st = int(code.strip() or 0)
    if st != 200:
        return st, ""
    # Extract raw text from rentry's entry-text pre/code or meta/content container
    m = re.search(r'<div[^>]*class="[^"]*entry-text[^"]*"[^>]*>(.*?)</div>\s*</article>', body, re.DOTALL)
    if not m:
        m = re.search(r'<article[^>]*>(.*?)</article>', body, re.DOTALL)
    if not m:
        return 404, ""
    txt = re.sub(r'<[^>]+>', '', m.group(1))
    txt = html.unescape(txt).strip() + "\n"
    return 200, txt

def publish_pkg(name, code_path):
    st, _ = fetch_page(name)
    if st == 200:
        sys.stderr.write(f"Package '{name}' already exists at {BASE}/{PREFIX}{name}!\n")
        sys.exit(4)
    code = open(code_path, "r", encoding="utf-8").read()
    if not code.startswith(f"// STEEL_PKG: {name}"):
        code = f"// STEEL_PKG: {name}\n" + code

    cj = tempfile.NamedTemporaryFile(delete=False)
    cj.close()
    try:
        subprocess.run(["curl", "-fsSL", "-A", UA, "-c", cj.name, BASE + "/"], stdout=subprocess.DEVNULL, timeout=12, check=True)
        csrf = ""
        for line in open(cj.name, "r", errors="replace"):
            if "\tcsrftoken\t" in line:
                csrf = line.strip().split("\t")[-1]
        res = subprocess.run(
            [
                "curl", "-fsSL", "-A", UA, "-b", cj.name, "-c", cj.name,
                "-H", f"Referer: {BASE}/",
                "--data-urlencode", f"csrfmiddlewaretoken={csrf}",
                "--data-urlencode", f"url={PREFIX}{name}",
                "--data-urlencode", f"text={code}",
                BASE + "/api/new"
            ],
            capture_output=True, text=True, timeout=12, check=True
        )
        data = json.loads(res.stdout)
        if str(data.get("status")) != "200":
            sys.stderr.write(str(data) + "\n")
            sys.exit(3)
        print(f"{PREFIX}{name}", data.get("edit_code", ""), f"{BASE}/{PREFIX}{name}")
    finally:
        if os.path.exists(cj.name):
            os.unlink(cj.name)

def get_pkg(name):
    st, body = fetch_page(name)
    if st == 200 and f"// STEEL_PKG: {name}" in body:
        idx = body.index(f"// STEEL_PKG: {name}")
        print(body[idx:], end="")
        sys.exit(0)
    sys.exit(1)

if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "publish": publish_pkg(sys.argv[2], sys.argv[3])
    elif cmd == "get": get_pkg(sys.argv[2])
