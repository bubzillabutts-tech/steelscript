#!/usr/bin/env python3
import sys, os, re, html, json, hashlib, tempfile, subprocess

BASE = "https://" + "rentry.co"
CATBOX = "https://" + "catbox.moe/user/api.php"
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

VERSIONS = ["5.2.0", "5.1.0", "5.0.0"]

def version_hash(ver):
    ver_hex = ver.strip().encode("utf-8").hex()
    return hashlib.sha256(ver_hex.encode("utf-8")).hexdigest()[:12]

def to_slug(name):
    return name.replace("_", "-").lower()

def make_prefix(kind, ver):
    return f"{kind}-{version_hash(ver)}-"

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
    m = re.search(r"(https://files\.catbox\.moe/[A-Za-z0-9._-]+)", res.stdout)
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

def publish_item(kind, name, code_path, ver=None):
    target_ver = ver or VERSIONS[0]
    prefix = make_prefix(kind, target_ver)
    slug = to_slug(name)
    st, _ = fetch_page(prefix, name)
    if st == 200:
        sys.stderr.write(f"'{name}' already exists for v{target_ver} ({BASE}/{prefix}{slug})!\n")
        sys.exit(4)

    cb_url = upload_catbox(code_path)
    if not cb_url:
        sys.exit(3)

    tag = "// STEEL_PROJ: " if kind == "project" else "// STEEL_PKG: "
    payload = f"{tag}{name} (v{target_ver})\n{cb_url}\n"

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

def get_item(name, target_ver=None, kind_filter=None):
    slug = to_slug(name)
    kinds = (kind_filter,) if kind_filter else ("package", "project")
    versions = [target_ver] if target_ver else VERSIONS
    prefixes = [make_prefix(k, v) for v in versions for k in kinds]
    if not target_ver:
        if kind_filter == "package":
            prefixes.append("steelpkg-")
        elif kind_filter == "project":
            prefixes.append("steelproj-")
        else:
            prefixes.extend(["steelpkg-", "steelproj-"])

    for prefix in prefixes:
        url = f"{BASE}/{prefix}{slug}"
        res = subprocess.run(["curl", "-fsSL", "--max-time", "8", "-A", UA, url], capture_output=True, text=True, errors="replace")
        if res.returncode == 0 and res.stdout:
            m = re.search(r"https://files\.catbox\.moe/[A-Za-z0-9._-]+", res.stdout)
            if m:
                raw = subprocess.run(["curl", "-fsSL", "--max-time", "10", m.group(0)], capture_output=True, text=True, errors="replace")
                if raw.returncode == 0 and raw.stdout.strip():
                    print(raw.stdout, end="")
                    sys.exit(0)
    sys.exit(1)

if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "publish":
        publish_item("package", sys.argv[2], sys.argv[3])
    elif cmd == "publish-proj":
        publish_item("project", sys.argv[2], sys.argv[3])
    elif cmd == "get":
        ver = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] else None
        get_item(sys.argv[2], ver, "package")
    elif cmd == "get-proj":
        ver = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] else None
        get_item(sys.argv[2], ver, "project")
