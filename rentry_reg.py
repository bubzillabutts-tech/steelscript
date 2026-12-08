#!/usr/bin/env python3
import sys, json, urllib.request, urllib.parse, http.cookiejar

BASE = "https://" + "rentry.co"
PREFIX = "steelpkg-"

def req_raw(slug):
    url = f"{BASE}/{PREFIX}{slug}/raw"
    req = urllib.request.Request(url, headers={"User-Agent": "steelscript/2.6"})
    try:
        with urllib.request.urlopen(req, timeout=8) as r:
            return r.status, r.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as e:
        return e.code, ""
    except Exception:
        return 0, ""

def publish_pkg(name, code_path):
    st, _ = req_raw(name)
    if st == 200:
        sys.stderr.write(f"Package name '{name}' is already taken globally!\n")
        sys.exit(4)
    code = open(code_path, "r", encoding="utf-8").read()
    if not code.startswith(f"// STEEL_PKG: {name}"):
        code = f"// STEEL_PKG: {name}\n" + code
    cj = http.cookiejar.CookieJar()
    opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
    opener.addheaders = [("User-Agent", "steelscript/2.6"), ("Referer", BASE + "/")]
    opener.open(BASE + "/", timeout=10).read()
    csrf = next((c.value for c in cj if c.name == "csrftoken"), "")
    data = urllib.parse.urlencode({
        "csrfmiddlewaretoken": csrf,
        "url": f"{PREFIX}{name}",
        "text": code
    }).encode("utf-8")
    resp = opener.open(BASE + "/api/new", data=data, timeout=10).read().decode("utf-8", errors="replace")
    res = json.loads(resp)
    if str(res.get("status")) != "200":
        sys.exit(3)
    print(f"{PREFIX}{name}", res.get("edit_code", ""), f"{BASE}/{PREFIX}{name}/raw")

def get_pkg(name):
    st, body = req_raw(name)
    if st == 200 and body.startswith(f"// STEEL_PKG: {name}"):
        print(body, end="")
        sys.exit(0)
    sys.exit(1)

if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "publish": publish_pkg(sys.argv[2], sys.argv[3])
    elif cmd == "get": get_pkg(sys.argv[2])
