"""Replace the 6.9 inch iPhone screenshots of the editable App Store version with the files in a folder.

usage: store_screenshots.py FOLDER [LOCALE ...]   (default locale en-US)
Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH, ASC_APP_ID
Files are uploaded in name order. Only a version that can still be edited is touched.
"""
import glob, hashlib, os, sys, time
import jwt, requests

BASE = "https://api.appstoreconnect.apple.com/v1"
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
DISPLAY = "APP_IPHONE_67"  # the 6.9 inch slot (1320 x 2868)


def headers():
    key = open(os.environ["ASC_KEY_PATH"]).read()
    now = int(time.time())
    tok = jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
                     key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})
    return {"Authorization": "Bearer " + tok, "Content-Type": "application/json"}


def call(method, path, **kw):
    r = requests.request(method, path if path.startswith("http") else BASE + path, headers=headers(), timeout=120, **kw)
    if r.status_code >= 400:
        sys.exit(f"{method} {path}: HTTP {r.status_code}\n{r.text[:2000]}")
    return r.json() if r.content else {}


def main():
    folder = sys.argv[1]
    locales = sys.argv[2:] or ["en-US"]
    files = sorted(glob.glob(os.path.join(folder, "*.png")))
    if not files:
        sys.exit(f"no PNG files in {folder}")
    app = os.environ["ASC_APP_ID"]
    versions = call("GET", f"/apps/{app}/appStoreVersions", params={"filter[platform]": "IOS", "limit": 20})["data"]
    editable = [v for v in versions if v["attributes"].get("appStoreState") in EDITABLE]
    if not editable:
        sys.exit("no editable App Store version: " + ", ".join(f'{v["attributes"]["versionString"]}={v["attributes"].get("appStoreState")}' for v in versions))
    version = editable[0]
    print(f'version {version["attributes"]["versionString"]} ({version["attributes"]["appStoreState"]})')
    locs = call("GET", f'/appStoreVersions/{version["id"]}/appStoreVersionLocalizations', params={"limit": 50})["data"]
    for locale in locales:
        loc = next((l for l in locs if l["attributes"]["locale"] == locale), None)
        if not loc:
            print(f"skip {locale}: no localization (have {', '.join(l['attributes']['locale'] for l in locs)})")
            continue
        sets = call("GET", f'/appStoreVersionLocalizations/{loc["id"]}/appScreenshotSets', params={"limit": 50})["data"]
        shot_set = next((s for s in sets if s["attributes"]["screenshotDisplayType"] == DISPLAY), None)
        if not shot_set:
            shot_set = call("POST", "/appScreenshotSets", json={"data": {"type": "appScreenshotSets",
                "attributes": {"screenshotDisplayType": DISPLAY},
                "relationships": {"appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": loc["id"]}}}}})["data"]
        old = call("GET", f'/appScreenshotSets/{shot_set["id"]}/appScreenshots', params={"limit": 50})["data"]
        for s in old:
            call("DELETE", f'/appScreenshots/{s["id"]}')
        print(f"{locale}: removed {len(old)} old screenshots")
        ids = []
        for path in files:
            data = open(path, "rb").read()
            shot = call("POST", "/appScreenshots", json={"data": {"type": "appScreenshots",
                "attributes": {"fileName": os.path.basename(path), "fileSize": len(data)},
                "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": shot_set["id"]}}}}})["data"]
            for op in shot["attributes"]["uploadOperations"]:
                part = data[op["offset"]:op["offset"] + op["length"]]
                r = requests.request(op["method"], op["url"], data=part,
                                     headers={h["name"]: h["value"] for h in op.get("requestHeaders", [])}, timeout=300)
                if r.status_code >= 400:
                    sys.exit(f"upload {path}: HTTP {r.status_code} {r.text[:500]}")
            call("PATCH", f'/appScreenshots/{shot["id"]}', json={"data": {"type": "appScreenshots", "id": shot["id"],
                "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}})
            ids.append(shot["id"])
            print(f"{locale}: uploaded {os.path.basename(path)}")
        call("PATCH", f'/appScreenshotSets/{shot_set["id"]}/relationships/appScreenshots',
             json={"data": [{"type": "appScreenshots", "id": i} for i in ids]})
        for _ in range(30):
            states = [call("GET", f"/appScreenshots/{i}")["data"]["attributes"]["assetDeliveryState"]["state"] for i in ids]
            if all(s == "COMPLETE" for s in states):
                break
            if any(s == "FAILED" for s in states):
                sys.exit(f"{locale}: processing failed: {states}")
            time.sleep(10)
        print(f"{locale}: {len(ids)} screenshots, states {states}")


main()
