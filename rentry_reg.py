#!/usr/bin/env python3
import sys, os, re, html, json, tempfile, subprocess

BASE = "https://" + "rentry.co"
CATBOX = "https://" + "catbox.moe/user/api.php"
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

def to_slug(name):
    return name.replace("_", "-").lower()

def fetch_page(prefix, name):
    slug = to_slug(name)
    url = f"{BASE}/{prefix}{slug}"
    res = subprocess.run(
        ["curl", "-sS", "--max-time", "8", "-L", "-w", "\n%{http_code}", "-A", UA, url],
        capture_output=True, text=True
    )
    if res.returncode != 0 or "\n" not in res.stdout:
        return 0, ""
    body, code = res.stdout.rsplit("\n", 1)
    st = int(code.strip() or 0)
    if st != 200:
        return st, ""
    m = re.search(r'<div[^>]*class="[^"]*entry-text[^"]*"[^>]*>(.*?)</div>\s*</article>', body, re.DOTALL)
    if not m:
        m = re.search(r'<article[^>]*>(.*?)</article>', body, re.DOTALL)
    if not m:
        return 404, ""
    txt = re.sub(r'<[^>]+>', '', m.group(1))
    txt = html.unescape(txt).strip() + "\n"
    return 200, txt

def upload_catbox(code_path):
    res = subprocess.run(
        ["curl", "-fsSL", "--max-time", "10", "-F", "reqtype=fileupload", "-F", f"fileToUpload=@{code_path}", CATBOX],
        capture_output=True, text=True
    )
    url = res.stdout.strip()
    return url if url.startswith("http") else ""

def publish_item(prefix, name, code_path):
    slug = to_slug(name)
    st, _ = fetch_page(prefix, name)
    if st == 200:
        sys.stderr.write(f"'{name}' already exists at {BASE}/{prefix}{slug}!\n")
        sys.exit(4)

    cb_url = upload_catbox(code_path)
    if not cb_url:
        sys.exit(3)

    tag = "// STEEL_PROJ: " if prefix == "steelproj-" else "// STEEL_PKG: "
    payload = f"{tag}{name}\n{cb_url}\n"

    cj = tempfile.NamedTemporaryFile(delete=False)
    cj.close()
    try:
        subprocess.run(["curl", "-fsSL", "--max-time", "8", "-A", UA, "-c", cj.name, BASE + "/"], stdout=subprocess.DEVNULL, check=True)
        csrf = ""
        for line in open(cj.name, "r", errors="replace"):
            if "\tcsrftoken\t" in line:
                csrf = line.strip().split("\t")[-1]
        res = subprocess.run(
            [
                "curl", "-sS", "--max-time", "8", "-L", "-A", UA, "-b", cj.name, "-c", cj.name,
                "-H", f"Referer: {BASE}/",
                "--data-urlencode", f"csrfmiddlewaretoken={csrf}",
                "--data-urlencode", f"url={prefix}{slug}",
                "--data-urlencode", f"text={payload}",
                BASE + "/api/new"
            ],
            capture_output=True, text=True
        )
        try:
            data = json.loads(res.stdout)
        except Exception:
            sys.exit(3)
        if str(data.get("status")) != "200":
            sys.stderr.write(str(data) + "\n")
            sys.exit(3)
        print(f"{prefix}{slug}", data.get("edit_code", ""), cb_url)
    finally:
        if os.path.exists(cj.name):
            os.unlink(cj.name)

def get_item(name):
    for prefix, tag in [("steelpkg-", "// STEEL_PKG: "), ("steelproj-", "// STEEL_PROJ: ")]:
        st, body = fetch_page(prefix, name)
        if st == 200 and f"{tag}{name}" in body:
            idx = body.index(f"{tag}{name}")
            content = body[idx:].strip().splitlines()
            if len(content) >= 2 and content[1].strip().startswith("http"):
                raw = subprocess.run(["curl", "-fsSL", "--max-time", "10", content[1].strip()], capture_output=True, text=True)
                if raw.returncode == 0 and raw.stdout.strip():
                    print(raw.stdout, end="")
                    sys.exit(0)
            else:
                print(body[idx:], end="")
                sys.exit(0)
    sys.exit(1)

if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "publish": publish_item("steelpkg-", sys.argv[2], sys.argv[3])
    elif cmd == "publish-proj": publish_item("steelproj-", sys.argv[2], sys.argv[3])
    elif cmd in ("get", "get-proj"): get_item(sys.argv[2])
