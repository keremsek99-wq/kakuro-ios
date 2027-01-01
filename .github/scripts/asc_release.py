"""Check or submit the editable App Store version.

usage: asc_release.py check | fill | submit | update
update : when the live version is out, opens the version in project.yml (MARKETING_VERSION),
         adds store/whats-new.txt, its newest processed build and Game Center, and submits it.
         Does nothing while another version is in review.
fill   : writes the store texts, URLs, category, age rating answers and review details below.
check  : prints what App Review needs and what is missing. Changes nothing.
submit : attaches the newest processed build and queues eligible in-app purchases.
         First purchases of each type must go with the app version in App Store Connect.
Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH, ASC_APP_ID
"""
import os, sys, time
import jwt, requests

BASE = "https://api.appstoreconnect.apple.com"
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
PRODUCTS = {
    "com.keremsekerci.kakuro.hints20": "CONSUMABLE",
    "com.keremsekerci.kakuro.hints60": "CONSUMABLE",
    "com.keremsekerci.kakuro.noads": "NON_CONSUMABLE",
}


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


def purchase_plan(app):
    """Inspect the three products the game sells. Never submit unrelated products."""
    result = call("GET", f"/v1/apps/{app}/inAppPurchasesV2", params={"limit": 50})
    if (not isinstance(result, dict) or result.get("error") or not isinstance(result.get("data"), list)
            or (result.get("links") or {}).get("next")):
        sys.exit("Cannot verify the complete in-app purchase catalog. Check App Store Connect before submitting.")
    found = {}
    for product in result["data"]:
        attrs = product.get("attributes") or {}
        sku = attrs.get("productId")
        if sku not in PRODUCTS:
            continue
        state = attrs.get("state")
        print(f"iap {sku}: {state}")
        if (sku in found or not product.get("id") or attrs.get("inAppPurchaseType") != PRODUCTS[sku]
                or state not in {"APPROVED", "IN_REVIEW", "WAITING_FOR_REVIEW", "READY_TO_SUBMIT"}):
            sys.exit(f"Check the product type, unique ID and review status for {sku} in App Store Connect.")
        found[sku] = (product["id"], state)
    absent = PRODUCTS.keys() - found.keys()
    if absent:
        sys.exit("Missing in-app purchases in App Store Connect: " + ", ".join(sorted(absent)))
    if len({key for key, _ in found.values()}) != len(PRODUCTS):
        sys.exit("Duplicate App Store Connect IDs in the purchase catalog. Check all three products.")
    approved = {PRODUCTS[sku] for sku, (_, state) in found.items() if state == "APPROVED"}
    ready = {sku: key for sku, (key, state) in found.items() if state == "READY_TO_SUBMIT"}
    first = [sku for sku in ready if PRODUCTS[sku] not in approved]
    if first:
        sys.exit("Attach the first purchases to the app version in App Store Connect and submit them "
                 "with that version. Check the App Review message if rejected. Products: " + ", ".join(first))
    return ready


def queue_purchases(ready):
    for sku, key in ready.items():
        result = call("POST", "/v1/inAppPurchaseSubmissions", json={"data": {
            "type": "inAppPurchaseSubmissions", "relationships": {
                "inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": key}}
            }}})
        if not result or result.get("error") or not (result.get("data") or {}).get("id"):
            sys.exit(f"Could not confirm submission of {sku}. No version submitted. Check its status "
                     "in App Store Connect and attach it to the version if required.")
        print(f"iap {sku} queued")


PAGES = "https://keremsek99-wq.github.io/kakuro-ios"
DESCRIPTION = """Otto runs a tiny lunch counter on Harbor Street, and his guests are very particular about numbers.

Otto's Counter is Kakuro, the cross-sum puzzle, served the cozy way. Every guest wants an exact total. Fill the plates with the digits 1 to 9 so each guest gets precisely what they ordered, and never serve one guest the same digit twice.

WHY YOU'LL STAY FOR SECONDS
• 600 lunches, from 4×4 warm-ups to busy 8×8 counters
• Every lunch has exactly one answer and can be solved by logic alone. No guessing, ever.
• A new daily special every day, with a streak and a Game Center leaderboard
• Stuck? Otto explains why a digit has to go where it goes, instead of just filling it in
• Notes, undo, and a hold-to-note shortcut that pencils in every digit that still fits
• Earn stars and watch your counter get prettier
• Twelve regulars join the counter as you play, each with their own take on lunch
• Gentle haptics, optional sounds and VoiceOver support

PLAY YOUR WAY
Free to play. A one-time purchase removes ads between puzzles. Optional videos for extra hints stay available. You can also buy packs of 20 or 60 hints."""
KEYWORDS = "sudoku,math,logic,brain,daily,cozy,otter,calm,crossword,addition,grid,teaser,offline,relaxing,digits"
PROMO = "A new daily special every day. Feed the guests, keep your streak."
SUBTITLE = "Cross Sums Number Puzzles"
COPYRIGHT = "2026 Kerem Şekerci"
NOTES = """1. Purpose and audience: Otto's Counter is a single-player Kakuro (cross-sum) number puzzle for adults and teens who like logic puzzles. It offers calm, offline-friendly logic practice: 600 ladder puzzles and one daily puzzle, each with exactly one solution reachable by logic.

2. Using the app: no account or login. Launch the app and tap Open the counter. The first lunch teaches the rules step by step. Tap a plate, then a digit. Hint explains the next logical move before placing it. The daily special is on the home screen. All features work without sample files.

3. External services: Google AdMob (ads) with Google User Messaging Platform (consent), Apple StoreKit (In-App Purchase), Apple Game Center (optional leaderboards), iOS local notifications (optional daily reminder, scheduled on the device). We run no servers and no analytics service.

4. Regions: the game works the same in every available region. The ad consent form appears only where the law requires it (for example EEA and UK). Prices are shown in the local currency by the App Store.

5. Regulated industry or third-party material: not applicable. All art, puzzles and text are our own.

6. In-App Purchase: Remove Ads (non-consumable) turns off ads between puzzles; optional rewarded videos for hints stay available. Hints 20 and Hints 60 (consumable) add hints. Remove ads is on the home screen; hint packs open by tapping the hint count on the home screen. Settings > Restore ad removal restores Remove Ads. Interstitial ads can appear from the end of Lunch 6."""
BOOL_KEYS = {"advertising", "gambling", "healthOrWellnessTopics", "lootBox", "messagingAndChat", "parentalControls",
             "ageAssurance", "unrestrictedWebAccess", "userGeneratedContent", "seventeenPlus",
             "datingAndRelationships", "sharedLocation", "socialMedia", "socialMediaAgeRestricted"}
LEAVE = {"kidsAgeBand", "ageRatingOverride", "ageRatingOverrideV2", "koreaAgeRatingOverride", "developerAgeRatingInfoUrl", "gracRatingClassificationNumber"}


def reuse_contact(skip_app):
    """The App Review contact from the newest version of another app on this account."""
    for other in call("GET", "/v1/apps", params={"limit": 50, "fields[apps]": "name"})["data"]:
        if other["id"] == skip_app:
            continue
        for ver in call("GET", f'/v1/apps/{other["id"]}/appStoreVersions', params={"limit": 5})["data"]:
            rd = call("GET", f'/v1/appStoreVersions/{ver["id"]}/appStoreReviewDetail', ok404=True)
            a = ((rd or {}).get("data") or {}).get("attributes") or {}
            keys = ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")
            if all(a.get(k) for k in keys):
                print(f'review contact reused from {other["attributes"]["name"]} {ver["attributes"]["versionString"]}')
                return {k: a[k] for k in keys}
    return None


def fill(app, v, info):
    def show(label, r):
        print(("ok   " if not (isinstance(r, dict) and r.get("error")) else "FAIL ") + label)
    show("copyright", call("PATCH", f'/v1/appStoreVersions/{v["id"]}', json={"data": {"type": "appStoreVersions", "id": v["id"], "attributes": {"copyright": COPYRIGHT}}}))
    for loc in call("GET", f'/v1/appStoreVersions/{v["id"]}/appStoreVersionLocalizations', params={"limit": 50})["data"]:
        if loc["attributes"]["locale"] != "en-US":
            continue
        show("en-US texts and URLs", call("PATCH", f'/v1/appStoreVersionLocalizations/{loc["id"]}', json={"data": {"type": "appStoreVersionLocalizations", "id": loc["id"],
             "attributes": {"description": DESCRIPTION, "keywords": KEYWORDS, "promotionalText": PROMO,
                            "supportUrl": f"{PAGES}/support.html", "marketingUrl": f"{PAGES}/"}}}))
    show("category Games > Puzzle, Board", call("PATCH", f'/v1/appInfos/{info["id"]}', json={"data": {"type": "appInfos", "id": info["id"], "relationships": {
         "primaryCategory": {"data": {"type": "appCategories", "id": "GAMES"}},
         "primarySubcategoryOne": {"data": {"type": "appCategories", "id": "GAMES_PUZZLE"}},
         "primarySubcategoryTwo": {"data": {"type": "appCategories", "id": "GAMES_BOARD"}}}}}))
    for loc in call("GET", f'/v1/appInfos/{info["id"]}/appInfoLocalizations')["data"]:
        if loc["attributes"]["locale"] != "en-US":
            continue
        show("subtitle and privacy URL", call("PATCH", f'/v1/appInfoLocalizations/{loc["id"]}', json={"data": {"type": "appInfoLocalizations", "id": loc["id"],
             "attributes": {"subtitle": SUBTITLE, "privacyPolicyUrl": f"{PAGES}/privacy.html"}}}))
    age = call("GET", f'/v1/appInfos/{info["id"]}/ageRatingDeclaration', ok404=True)
    if age and age.get("data"):
        attrs = {}
        for k, val in age["data"]["attributes"].items():
            if val is None and k not in LEAVE:
                attrs[k] = (k == "advertising") if k in BOOL_KEYS else "NONE"
        if attrs:
            show("age rating answers " + ", ".join(f"{k}={x}" for k, x in attrs.items()), call("PATCH", f'/v1/ageRatingDeclarations/{age["data"]["id"]}',
                 json={"data": {"type": "ageRatingDeclarations", "id": age["data"]["id"], "attributes": attrs}}))
    show("content rights", call("PATCH", f"/v1/apps/{app}", json={"data": {"type": "apps", "id": app, "attributes": {"contentRightsDeclaration": "DOES_NOT_USE_THIRD_PARTY_CONTENT"}}}))
    contact = {k: os.environ.get(e, "").strip() for k, e in (("contactFirstName", "REVIEW_FIRST"), ("contactLastName", "REVIEW_LAST"),
                                                              ("contactPhone", "REVIEW_PHONE"), ("contactEmail", "REVIEW_EMAIL"))}
    review = call("GET", f'/v1/appStoreVersions/{v["id"]}/appStoreReviewDetail', ok404=True)
    current = ((review or {}).get("data") or {}).get("attributes") or {}
    if not all(contact.values()):
        # A contact already set on this version was chosen on purpose. Never replace it.
        if all(current.get(k) for k in contact):
            contact = {k: current[k] for k in contact}
            print("review contact kept")
        else:
            contact = reuse_contact(app) or contact
    attrs = {"notes": NOTES, "demoAccountRequired": False, **{k: x for k, x in contact.items() if x}}
    if review and review.get("data"):
        r = call("PATCH", f'/v1/appStoreReviewDetails/{review["data"]["id"]}', json={"data": {"type": "appStoreReviewDetails", "id": review["data"]["id"], "attributes": attrs}})
    else:
        r = call("POST", "/v1/appStoreReviewDetails", json={"data": {"type": "appStoreReviewDetails", "attributes": attrs,
                 "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": v["id"]}}}}})
    show("review notes" + (" and contact" if all(contact.values()) else " (contact not given)"), r)


def marketing_version():
    for line in open("project.yml"):
        if "MARKETING_VERSION:" in line:
            return line.split(":", 1)[1].strip().strip('"')
    sys.exit("MARKETING_VERSION not found")


def update(app):
    target = marketing_version()
    versions = call("GET", f"/v1/apps/{app}/appStoreVersions", params={"filter[platform]": "IOS", "limit": 20})["data"]
    states = {v["attributes"]["versionString"]: v["attributes"].get("appStoreState") for v in versions}
    print("versions: " + ", ".join(f"{k}={x}" for k, x in states.items()))
    mine = next((v for v in versions if v["attributes"]["versionString"] == target), None)
    if mine and mine["attributes"].get("appStoreState") not in EDITABLE:
        print(f"{target} is already {mine['attributes'].get('appStoreState')}: nothing to do")
        return
    busy = [k for k, x in states.items() if k != target and x not in ("READY_FOR_SALE", "REMOVED_FROM_SALE", "DEVELOPER_REMOVED_FROM_SALE", "REPLACED_WITH_NEW_VERSION")]
    if busy:
        if any(states[k] in {"REJECTED", "METADATA_REJECTED", "INVALID_BINARY"} for k in busy):
            sys.exit("Resolve the existing version in App Store Connect before updating: "
                     + ", ".join(f"{k}={states[k]}" for k in busy))
        print("waiting: " + ", ".join(f"{k}={states[k]}" for k in busy))
        return
    builds = call("GET", "/v1/builds", params={"filter[app]": app, "filter[preReleaseVersion.version]": target,
                                                 "filter[processingState]": "VALID", "sort": "-uploadedDate", "limit": 1})["data"]
    if not builds:
        print(f"no processed build of {target} yet")
        return
    ready = purchase_plan(app)
    if ready:
        sys.exit("Update does not queue purchases. Submit pending products first: " + ", ".join(ready))
    if not mine:
        r = call("POST", "/v1/appStoreVersions", json={"data": {"type": "appStoreVersions",
                 "attributes": {"platform": "IOS", "versionString": target, "releaseType": "AFTER_APPROVAL"},
                 "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})
        if r.get("error"):
            sys.exit("could not open the version")
        mine = r["data"]
        print(f"opened version {target}")
    whats_new = open("store/whats-new.txt").read().strip()
    for loc in call("GET", f'/v1/appStoreVersions/{mine["id"]}/appStoreVersionLocalizations', params={"limit": 50})["data"]:
        if loc["attributes"].get("whatsNew"):
            continue  # Already written for this language. Never replace it with English.
        call("PATCH", f'/v1/appStoreVersionLocalizations/{loc["id"]}', json={"data": {"type": "appStoreVersionLocalizations",
             "id": loc["id"], "attributes": {"whatsNew": whats_new}}})
    call("PATCH", f'/v1/appStoreVersions/{mine["id"]}/relationships/build', json={"data": {"type": "builds", "id": builds[0]["id"]}})
    print(f'attached build {builds[0]["attributes"]["version"]}')
    gc = call("POST", "/v1/gameCenterAppVersions", json={"data": {"type": "gameCenterAppVersions",
              "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": mine["id"]}}}}})
    print("game center on version: " + ("added" if not gc.get("error") else "see above (may already be on)"))
    sub = call("POST", "/v1/reviewSubmissions", json={"data": {"type": "reviewSubmissions", "attributes": {"platform": "IOS"},
               "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})
    if sub.get("error"):
        sys.exit("could not open a review submission (a draft may already exist)")
    sid = sub["data"]["id"]
    item = call("POST", "/v1/reviewSubmissionItems", json={"data": {"type": "reviewSubmissionItems",
                "relationships": {"reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sid}},
                                  "appStoreVersion": {"data": {"type": "appStoreVersions", "id": mine["id"]}}}}})
    if item.get("error"):
        sys.exit("could not add the version to the submission")
    done = call("PATCH", f"/v1/reviewSubmissions/{sid}", json={"data": {"type": "reviewSubmissions", "id": sid, "attributes": {"submitted": True}}})
    if done.get("error"):
        sys.exit("submit refused")
    print(f"submitted {target} for review")


def main():
    mode = sys.argv[1]
    if mode not in {"check", "fill", "submit", "update"}:
        sys.exit("Expected check, fill, submit or update")
    app = os.environ["ASC_APP_ID"]
    if mode == "update":
        update(app)
        return
    versions = call("GET", f"/v1/apps/{app}/appStoreVersions", params={"filter[platform]": "IOS", "limit": 20})["data"]
    v = next((x for x in versions if x["attributes"].get("appStoreState") in EDITABLE), None)
    if not v:
        sys.exit("no editable version: " + ", ".join(f'{x["attributes"]["versionString"]}={x["attributes"].get("appStoreState")}' for x in versions))
    va = v["attributes"]
    print(f'version {va["versionString"]} state {va["appStoreState"]} release {va.get("releaseType")}')
    if mode == "check" and va["appStoreState"] in {"REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}:
        need(False, f'{va["appStoreState"]} — read the App Review message in App Store Connect')
    infos = call("GET", f"/v1/apps/{app}/appInfos")["data"]
    info = next((i for i in infos if i["attributes"].get("appStoreState") in EDITABLE or i["attributes"].get("state") in {"PREPARE_FOR_SUBMISSION", "READY_FOR_DISTRIBUTION"}), infos[0])
    if mode == "fill":
        fill(app, v, info)
        print("-- after fill")
    need(bool(va.get("copyright")) or mode == "fill", "copyright")

    for loc in call("GET", f'/v1/appStoreVersions/{v["id"]}/appStoreVersionLocalizations', params={"limit": 50})["data"]:
        a = loc["attributes"]
        print(f'-- version localization {a["locale"]}')
        need(bool(a.get("description")), f'{a["locale"]} description')
        need(bool(a.get("keywords")), f'{a["locale"]} keywords')
        need(bool(a.get("supportUrl")), f'{a["locale"]} support URL')
        sets = call("GET", f'/v1/appStoreVersionLocalizations/{loc["id"]}/appScreenshotSets', params={"limit": 50})["data"]
        print("     screenshot sets: " + ", ".join(s["attributes"]["screenshotDisplayType"] for s in sets))

    cat = call("GET", f'/v1/appInfos/{info["id"]}/primaryCategory', ok404=True)
    need(bool(cat and cat.get("data")), "primary category")
    for loc in call("GET", f'/v1/appInfos/{info["id"]}/appInfoLocalizations')["data"]:
        a = loc["attributes"]
        print(f'-- app info {a["locale"]}: name={a.get("name")!r} subtitle={a.get("subtitle")!r}')
        need(bool(a.get("privacyPolicyUrl")), f'{a["locale"]} privacy policy URL')
    age = call("GET", f'/v1/appInfos/{info["id"]}/ageRatingDeclaration', ok404=True)
    if age and age.get("data"):
        empty = [k for k, val in age["data"]["attributes"].items() if val is None and k not in LEAVE]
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

    ready = purchase_plan(app)

    if mode in ("check", "fill"):
        if missing and mode == "check":
            sys.exit("Check failed: " + ", ".join(missing))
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
    queue_purchases(ready)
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


if __name__ == "__main__":
    main()
