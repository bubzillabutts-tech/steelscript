#!/usr/bin/env python3
import sys, os, json, tempfile, subprocess

BASE = "https://" + "rentry.co"
PREFIX = "steelpkg-"
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

def fetch_raw(slug):
    url = f"{BASE}/{PREFIX}{slug}/raw"
    res = subprocess.run(
        ["curl", "-sS", "-L", "-w", "\n%{http_code}", "-A", UA, "-H", "rentry-auth: steelscript", url],
        capture_output=True, text=True, timeout=12
    )
    if res.returncode != 0 or "\n" not in res.stdout:
        return 0, ""
    body, code = res.stdout.rsplit("\n", 1)
    return int(code.strip() or 0), body

def publish_pkg(name, code_path):
    st, _ = fetch_raw(name)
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
                "--data-urlencode", "metadata=SECRET_RAW_ACCESS_CODE = steelscript",
                BASE + "/api/new"
            ],
            capture_output=True, text=True, timeout=12, check=True
        )
        data = json.loads(res.stdout)
        if str(data.get("status")) != "200":
            sys.stderr.write(str(data) + "\n")
            sys.exit(3)
        print(f"{PREFIX}{name}", data.get("edit_code", ""), f"{BASE}/{PREFIX}{name}/raw")
    finally:
        if os.path.exists(cj.name):
            os.unlink(cj.name)

def get_pkg(name):
    st, body = fetch_raw(name)
    if st == 200 and body.startswith(f"// STEEL_PKG: {name}"):
        print(body, end="")
        sys.exit(0)
    sys.exit(1)

if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "publish": publish_pkg(sys.argv[2], sys.argv[3])
    elif cmd == "get": get_pkg(sys.argv[2])
