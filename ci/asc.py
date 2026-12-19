#!/usr/bin/env python3
"""App Store Connect: najde aplikaci, podpisový profil a další číslo buildu.

Běží v GitHub Actions (větev kulicka-testflight v repu mnemo, kde jsou
tajné klíče týmu). Profil pro com.jirifilipec.arena si vyzvedne, nebo když
žádný aktivní s naším certifikátem není, vytvoří nový. Výsledky zapíše
do $GITHUB_ENV: APP_APPLE_ID, PROF_UUID, BUILD_NUMBER.
"""
import base64, json, os, re, subprocess, sys, time, urllib.error, urllib.request

import jwt

BUNDLE = os.environ.get("BUNDLE_ID", "com.jirifilipec.arena")
API = "https://api.appstoreconnect.apple.com/v1"

key = open(os.path.expanduser(
    f"~/.appstoreconnect/private_keys/AuthKey_{os.environ['ASC_KEY_ID']}.p8")).read()
token = jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "exp": int(time.time()) + 1100,
                    "aud": "appstoreconnect-v1"}, key, algorithm="ES256",
                   headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})


def call(method, path, body=None):
    url = path if path.startswith("http") else API + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method, headers={
        "Authorization": f"Bearer {token}", "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        payload = e.read().decode(errors="replace")
        print(f"HTTP {e.code} {method} {url}\n{payload}", file=sys.stderr)
        sys.exit(1)


def env(name, value):
    print(f"{name}={value}")
    with open(os.environ["GITHUB_ENV"], "a") as f:
        f.write(f"{name}={value}\n")


# 1) Aplikace
apps = call("GET", f"/apps?filter[bundleId]={BUNDLE}")["data"]
if not apps:
    sys.exit(f"Aplikace s bundle ID {BUNDLE} v App Store Connect není")
app_id = apps[0]["id"]
env("APP_APPLE_ID", app_id)

# 2) Další číslo buildu = nejvyšší dosavadní + 1
versions = []
url = f"/builds?filter[app]={app_id}&limit=200&fields[builds]=version"
while url:
    page = call("GET", url)
    versions += [b["attributes"]["version"] for b in page["data"]]
    url = page.get("links", {}).get("next")
numbers = [int(v.split(".")[0]) for v in versions if re.fullmatch(r"\d+(\.\d+)*", v)]
# Build, který Apple ještě zpracovává, v /builds chybí — proto pojistka
# z čísla běhu workflow (roste s každým během). Bere se vyšší z obou.
run = int(os.environ.get("GITHUB_RUN_NUMBER", "0"))
env("BUILD_NUMBER", max((max(numbers) if numbers else 0) + 1, run + 19))

# 3) Náš certifikát (ten z p12 v klíčence) ↔ certifikát v App Store Connect
pems = subprocess.run(["security", "find-certificate", "-a", "-p", "build.keychain"],
                      capture_output=True, text=True, check=True).stdout
ours = {re.sub(r"\s", "", block) for block in
        re.findall(r"-----BEGIN CERTIFICATE-----(.*?)-----END CERTIFICATE-----", pems, re.S)}
cert_id = None
for cert in call("GET", "/certificates?limit=200")["data"]:
    content = re.sub(r"\s", "", cert["attributes"].get("certificateContent") or "")
    if content in ours:
        cert_id = cert["id"]
        print("Certifikát:", cert["attributes"].get("name"), cert["attributes"].get("expirationDate"))
        break
if not cert_id:
    sys.exit("Certifikát z p12 v App Store Connect nenalezen")

# 4) Bundle ID → existující aktivní App Store profil s naším certifikátem, jinak nový
bundles = call("GET", f"/bundleIds?filter[identifier]={BUNDLE}")["data"]
bundle = next((b for b in bundles if b["attributes"]["identifier"] == BUNDLE), None)
if not bundle:
    sys.exit(f"Bundle ID {BUNDLE} neexistuje")

content = None
for prof in call("GET", f"/bundleIds/{bundle['id']}/profiles?limit=50")["data"]:
    a = prof["attributes"]
    if a.get("profileType") != "IOS_APP_STORE" or a.get("profileState") != "ACTIVE":
        continue
    certs = call("GET", f"/profiles/{prof['id']}/certificates?limit=50")["data"]
    if any(c["id"] == cert_id for c in certs):
        print("Profil (existující):", a.get("name"), a.get("expirationDate"))
        content = a["profileContent"]
        break

if content is None:
    created = call("POST", "/profiles", {"data": {
        "type": "profiles",
        "attributes": {"name": f"Kulicka GH {os.environ.get('GITHUB_RUN_ID', int(time.time()))}",
                       "profileType": "IOS_APP_STORE"},
        "relationships": {
            "bundleId": {"data": {"type": "bundleIds", "id": bundle["id"]}},
            "certificates": {"data": [{"type": "certificates", "id": cert_id}]},
        }}})["data"]
    print("Profil (nový):", created["attributes"]["name"])
    content = created["attributes"]["profileContent"]

raw = base64.b64decode(content)
uuid = re.search(rb"<key>UUID</key>\s*<string>([^<]+)</string>", raw).group(1).decode()
folder = os.path.expanduser("~/Library/MobileDevice/Provisioning Profiles")
os.makedirs(folder, exist_ok=True)
with open(os.path.join(folder, f"{uuid}.mobileprovision"), "wb") as f:
    f.write(raw)
env("PROF_UUID", uuid)
