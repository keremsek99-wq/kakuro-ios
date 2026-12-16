"""Check or submit the editable App Store version.

usage: asc_release.py check | asc_release.py submit
check  : prints what App Review needs and what is missing. Changes nothing.
submit : attaches the newest processed build of this version, queues the in-app purchases
         that are ready, and submits the version for review.
Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH, ASC_APP_ID
"""
import os, sys, time
import jwt, requests

BASE = "https://api.appstoreconnect.apple.com"
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}


def headers():
    key = open(os.environ["ASC_KEY_PATH"]).read()
    now = int(time.time())
    tok = jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
                     key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})
    return {"Authorization": "Bearer " + tok, "Content-Type": "application/json"}


def call(method, path, ok404=False, **kw):
    r = requests.request(method, BASE + path, headers=headers(), timeout=120, **kw)
    if ok404 and r.status_code == 404:
        return None
    if r.status_code >= 400:
        print(f"!! {method} {path}: HTTP {r.status_code}\n{r.text[:3000]}")
        return {"error": r.status_code, "body": r.text}
    return r.json() if r.content else {}


missing = []


def need(cond, what):
    print(("ok   " if cond else "MISS ") + what)
    if not cond:
        missing.append(what)


def main():
    mode = sys.argv[1]
    app = os.environ["ASC_APP_ID"]
    versions = call("GET", f"/v1/apps/{app}/appStoreVersions", params={"filter[platform]": "IOS", "limit": 20})["data"]
    v = next((x for x in versions if x["attributes"].get("appStoreState") in EDITABLE), None)
    if not v:
        sys.exit("no editable version: " + ", ".join(f'{x["attributes"]["versionString"]}={x["attributes"].get("appStoreState")}' for x in versions))
    va = v["attributes"]
    print(f'version {va["versionString"]} state {va["appStoreState"]} release {va.get("releaseType")}')
    need(bool(va.get("copyright")), "copyright")

    for loc in call("GET", f'/v1/appStoreVersions/{v["id"]}/appStoreVersionLocalizations', params={"limit": 50})["data"]:
        a = loc["attributes"]
        print(f'-- version localization {a["locale"]}')
        need(bool(a.get("description")), f'{a["locale"]} description')
        need(bool(a.get("keywords")), f'{a["locale"]} keywords')
        need(bool(a.get("supportUrl")), f'{a["locale"]} support URL')
        sets = call("GET", f'/v1/appStoreVersionLocalizations/{loc["id"]}/appScreenshotSets', params={"limit": 50})["data"]
        print("     screenshot sets: " + ", ".join(s["attributes"]["screenshotDisplayType"] for s in sets))

    infos = call("GET", f"/v1/apps/{app}/appInfos")["data"]
    info = next((i for i in infos if i["attributes"].get("appStoreState") in EDITABLE or i["attributes"].get("state") in {"PREPARE_FOR_SUBMISSION", "READY_FOR_DISTRIBUTION"}), infos[0])
    cat = call("GET", f'/v1/appInfos/{info["id"]}/primaryCategory', ok404=True)
    need(bool(cat and cat.get("data")), "primary category")
    for loc in call("GET", f'/v1/appInfos/{info["id"]}/appInfoLocalizations')["data"]:
        a = loc["attributes"]
        print(f'-- app info {a["locale"]}: name={a.get("name")!r} subtitle={a.get("subtitle")!r}')
        need(bool(a.get("privacyPolicyUrl")), f'{a["locale"]} privacy policy URL')
    age = call("GET", f'/v1/appInfos/{info["id"]}/ageRatingDeclaration', ok404=True)
    if age and age.get("data"):
        empty = [k for k, val in age["data"]["attributes"].items() if val is None]
        need(not empty, "age rating answered" + (f" (empty: {', '.join(empty[:8])})" if empty else ""))

    review = call("GET", f'/v1/appStoreVersions/{v["id"]}/appStoreReviewDetail', ok404=True)
    rd = (review or {}).get("data") or {}
    ra = rd.get("attributes", {}) if rd else {}
    need(all(ra.get(k) for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")), "review contact")

    price = call("GET", f"/v1/apps/{app}/appPriceSchedule", ok404=True)
    need(bool(price and price.get("data")), "price schedule")

    build = call("GET", f'/v1/appStoreVersions/{v["id"]}/build', ok404=True)
    attached = (build or {}).get("data")
    builds = call("GET", "/v1/builds", params={"filter[app]": app, "filter[preReleaseVersion.version]": va["versionString"],
                                                 "filter[processingState]": "VALID", "sort": "-uploadedDate", "limit": 5})["data"]
    newest = builds[0] if builds else None
    print("builds VALID: " + ", ".join(b["attributes"]["version"] for b in builds))
    print("attached build: " + (attached["attributes"]["version"] if attached else "none"))

    iaps = call("GET", f"/v2/apps/{app}/inAppPurchasesV2", params={"limit": 50})
    iap_list = iaps.get("data", []) if isinstance(iaps, dict) else []
    for i in iap_list:
        print(f'iap {i["attributes"]["productId"]}: {i["attributes"]["state"]}')

    if mode == "check":
        print("\nmissing: " + (", ".join(missing) if missing else "nothing the API can see (App Privacy is checked only on submit)"))
        return

    if missing:
        sys.exit("not submitting, missing: " + ", ".join(missing))
    if not newest:
        sys.exit("no processed build for this version yet")
    if not attached or attached["id"] != newest["id"]:
        r = call("PATCH", f'/v1/appStoreVersions/{v["id"]}/relationships/build', json={"data": {"type": "builds", "id": newest["id"]}})
        if isinstance(r, dict) and r.get("error"):
            sys.exit("could not attach build")
        print(f'attached build {newest["attributes"]["version"]}')
    for i in iap_list:
        if i["attributes"]["state"] == "READY_TO_SUBMIT":
            r = call("POST", "/v1/inAppPurchaseSubmissions", json={"data": {"type": "inAppPurchaseSubmissions",
                     "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": i["id"]}}}}})
            print(f'iap {i["attributes"]["productId"]} queued: {"error" not in (r or {})}')
    sub = call("POST", "/v1/reviewSubmissions", json={"data": {"type": "reviewSubmissions", "attributes": {"platform": "IOS"},
               "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})
    if sub.get("error"):
        sys.exit("could not open a review submission")
    sid = sub["data"]["id"]
    item = call("POST", "/v1/reviewSubmissionItems", json={"data": {"type": "reviewSubmissionItems",
                "relationships": {"reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sid}},
                                  "appStoreVersion": {"data": {"type": "appStoreVersions", "id": v["id"]}}}}})
    if item.get("error"):
        sys.exit("could not add the version to the submission (see the error above)")
    done = call("PATCH", f"/v1/reviewSubmissions/{sid}", json={"data": {"type": "reviewSubmissions", "id": sid, "attributes": {"submitted": True}}})
    if done.get("error"):
        sys.exit("submit refused (see the error above)")
    print(f'submitted for review: version {va["versionString"]} build {newest["attributes"]["version"]}, state {done["data"]["attributes"].get("state")}')


main()
