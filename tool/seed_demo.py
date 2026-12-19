"""Fills the LOCAL Firebase emulators with demo data (never the real project).

    firebase emulators:start --only auth,firestore
    python tool/seed_demo.py
    flutter run --dart-define=USE_EMULATORS=true

Demo login (emulator only): demo@univo.test / univo-demo
That account ("Quiet Owl 27") is a moderator, so every screen can be tried.
"""
import datetime as dt
import json
import os
import urllib.error
import urllib.request

PROJECT = os.environ.get("FIREBASE_PROJECT", "beyond-word-hadwan")
AUTH = "http://127.0.0.1:9099"
STORE = "http://127.0.0.1:8080"
DB = f"projects/{PROJECT}/databases/(default)/documents"
PASSWORD = "univo-demo"  # emulator-only demo password
NOW = dt.datetime.now(dt.timezone.utc)
# A real image for the photo post waiting for review (the app icon).
_ICON = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "branding", "univo_icon.png")
with open(_ICON, "rb") as f:
    DEMO_IMAGE = "data:image/png;base64," + __import__("base64").b64encode(f.read()).decode()

# email prefix -> (nickname, is moderator)
PEOPLE = {
    "demo": ("Quiet Owl 27", True),
    "otter": ("Curious Otter 31", False),
    "panda": ("Kind Panda 18", False),
    "fox": ("Brave Fox 42", False),
    "cat": ("Sleepy Cat 64", False),
    "parrot": ("Witty Parrot 55", False),
}


def http(method, url, body=None, token="owner"):
    req = urllib.request.Request(url, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    data = json.dumps(body).encode() if body is not None else None
    try:
        with urllib.request.urlopen(req, data) as resp:
            text = resp.read().decode()
            return json.loads(text) if text else {}
    except urllib.error.HTTPError as e:
        raise SystemExit(f"{method} {url} failed: {e.code} {e.read().decode()}")


def value(v):
    if v is None:
        return {"nullValue": None}
    if isinstance(v, bool):
        return {"booleanValue": v}
    if isinstance(v, int):
        return {"integerValue": str(v)}
    if isinstance(v, str):
        return {"stringValue": v}
    if isinstance(v, dt.datetime):
        return {"timestampValue": v.isoformat().replace("+00:00", "Z")}
    if isinstance(v, list):
        return {"arrayValue": {"values": [value(x) for x in v]} if v else {}}
    if isinstance(v, dict):
        return {"mapValue": {"fields": {k: value(x) for k, x in v.items()}}}
    raise TypeError(v)


def put(path, data):
    http("PATCH", f"{STORE}/v1/{DB}/{path}", {"fields": {k: value(v) for k, v in data.items()}})


def ago(**kw):
    return NOW - dt.timedelta(**kw)


def keywords(text):
    import re
    words = [w.replace("'", "") for w in re.split(r"[^\w']+", text.lower())]
    return list(dict.fromkeys(w for w in words if len(w) >= 2))[:60]


def main():
    http("DELETE", f"{STORE}/emulator/v1/projects/{PROJECT}/databases/(default)/documents")
    http("DELETE", f"{AUTH}/emulator/v1/projects/{PROJECT}/accounts")

    uid = {}
    for key, (nickname, is_mod) in PEOPLE.items():
        account = http("POST", f"{AUTH}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator",
                       {"email": f"{key}@univo.test", "password": PASSWORD, "returnSecureToken": True},
                       token=None)
        uid[key] = account["localId"]
        put(f"profiles/{uid[key]}", {"nickname": nickname, "createdAt": ago(days=30)})
        put(f"users/{uid[key]}", {"isAdmin": is_mod, "savedPosts": [], "createdAt": ago(days=30)})

    def likes(*keys):
        return [uid[k] for k in keys]

    posts = [
        ("q_print", "otter", "ask", "Anyone know where to print A3 posters near KICT? "
         "The library printer has been down all week 😩", ago(minutes=40),
         likes("panda", "fox", "cat"), "approved"),
        ("news_lib", "panda", "news", "Reminder: the library stays open until 2am during "
         "finals week, starting Monday. Bring a jacket, the aircon is no joke.", ago(hours=2),
         likes("otter", "fox", "cat", "parrot", "demo"), "approved"),
        ("conf_ds", "cat", "confession", "I've been nodding along in Data Structures all "
         "semester and I still don't get recursion. Final is next week. Send help.",
         ago(hours=5), likes("otter", "fox", "parrot", "panda"), "approved"),
        ("lost_bag", "fox", "lost", "Lost a black JanSport near the sports complex yesterday "
         "evening, around 6pm. My notes for three subjects are inside 🙏",
         ago(hours=9), likes("panda"), "approved"),
        ("event_futsal", "parrot", "events", "Friendly futsal this Saturday, 4pm at the sports "
         "complex. Teams of 5, all levels welcome. Reply if you want in!",
         ago(days=1), likes("fox", "otter"), "approved"),
        ("food_nasi", "panda", "food", "Best nasi lemak on campus? Go. I'll start: the stall "
         "behind Mahallah Faruq, extra sambal.", ago(days=2),
         likes("cat", "fox", "otter", "demo", "parrot"), "approved"),
        ("life_cat", "cat", "life", "The orange cat outside the cafeteria has officially "
         "claimed my seat. I sit elsewhere now. This is my life.", ago(days=3),
         likes("panda", "otter", "fox", "parrot"), "approved"),
        ("pending_text", "fox", "life", "Sunset from the KICT rooftop today 🌅",
         ago(minutes=15), [], "pending"),
        ("poll_aircon", "demo", "news", "Library aircon during finals week: how is it for you?",
         ago(hours=1), likes("otter", "fox", "panda"), "approved"),
        ("q_cafe", "cat", "ask", "Which kulliyyah has the best cafe? KICT's keeps closing "
         "early lately 😕", ago(hours=6), likes("demo", "otter"), "approved"),
    ]
    # Kulliyyah / mahallah tags and polls (post id -> extra fields).
    extras = {
        "q_print": {"place": "kict"},
        "food_nasi": {"place": "m_faruq"},
        "q_cafe": {"place": "kict"},
        "poll_aircon": {"poll": ["Way too cold 🥶", "Just right", "Could be colder"],
                        "pollVotes": {"0": 12, "1": 5, "2": 2}},
    }
    for pid, author, topic, text, created, liked, status in posts:
        put(f"posts/{pid}", {
            "authorId": uid[author], "authorName": PEOPLE[author][0], "topic": topic,
            "text": text, "image": DEMO_IMAGE if status == "pending" else None,
            "keywords": keywords(text), "status": status, "likedBy": liked,
            "replyCount": 0, "bestReplyId": None, "place": None, "poll": None,
            "pollVotes": None, "createdAt": created, **extras.get(pid, {}),
        })

    # (author, text, created[, replying to reply number]) - a 4th item makes
    # it a reply to that reply, shown under it with "@nickname".
    replies = {
        "q_print": [
            ("panda", "The print shop at Mahallah Ali does A3, around RM2 a page. "
                      "Open till 10pm.", ago(minutes=30)),
            ("fox", "Cafe next to ICT has a printer too, but only A4 I think.", ago(minutes=25)),
            ("parrot", "+1 for Mahallah Ali, I printed mine there last week.", ago(minutes=12)),
            ("otter", "Thank you!! Going there after class 🙏", ago(minutes=8), 1),
        ],
        "poll_aircon": [
            ("panda", "Bring a hoodie, trust me.", ago(minutes=50)),
            ("fox", "Hoodie AND a blanket. I'm not joking.", ago(minutes=35), 1),
        ],
        "q_cafe": [
            ("demo", "KENMS cafe! Cheap iced latte and it's open till 9.", ago(hours=5)),
            ("parrot", "KICT cafe used to be the best, sad.", ago(hours=4)),
        ],
        "conf_ds": [
            ("otter", "Recursion clicked for me after drawing the call stack on paper. "
                      "You've got this!", ago(hours=4)),
            ("panda", "Same here honestly 😂 study group at the library tomorrow?", ago(hours=3)),
        ],
        "food_nasi": [("fox", "Mahallah Faruq stall is elite. Don't skip the fried chicken.",
                       ago(days=1, hours=20))],
        "event_futsal": [("otter", "Count me in! Can bring 2 friends.", ago(hours=20))],
    }
    for pid, items in replies.items():
        for i, (author, text, created, *to) in enumerate(items):
            target = f"r{to[0]}" if to else None
            put(f"posts/{pid}/replies/r{i + 1}", {
                "authorId": uid[author], "authorName": PEOPLE[author][0], "text": text,
                "parentId": target, "replyToId": target,
                "replyToName": PEOPLE[items[to[0] - 1][0]][0] if to else None,
                "createdAt": created})
        http("PATCH", f"{STORE}/v1/{DB}/posts/{pid}?updateMask.fieldPaths=replyCount",
             {"fields": {"replyCount": value(len(items))}})
    # The asker marked the print-shop reply as the best answer.
    http("PATCH", f"{STORE}/v1/{DB}/posts/q_print?updateMask.fieldPaths=bestReplyId",
         {"fields": {"bestReplyId": value("r1")}})
    # Sleepy Cat picked the demo account's answer.
    http("PATCH", f"{STORE}/v1/{DB}/posts/q_cafe?updateMask.fieldPaths=bestReplyId",
         {"fields": {"bestReplyId": value("r1")}})

    # The demo account's Activity inbox (what the app writes as people act).
    def note(item_id, kind, actor, post_id, reply_id, snippet, created, count=1, read=False):
        put(f"users/{uid['demo']}/activity/{item_id}", {
            "type": kind, "postId": post_id, "replyId": reply_id, "actorId": uid[actor],
            "actorName": PEOPLE[actor][0], "snippet": snippet, "count": count,
            "read": read, "createdAt": created})

    note("r_r2", "reply", "fox", "poll_aircon", "r2",
         "Hoodie AND a blanket. I'm not joking.", ago(minutes=35))
    note("l_poll_aircon", "like", "panda", "poll_aircon", None,
         "Library aircon during finals week: how is it for you?", ago(minutes=40), count=3)
    note("r_r1", "reply", "panda", "poll_aircon", "r1", "Bring a hoodie, trust me.",
         ago(minutes=50))
    note("b_q_cafe", "best", "cat", "q_cafe", "r1",
         "KENMS cafe! Cheap iced latte and it's open till 9.", ago(hours=4, minutes=30), read=True)

    put("reports/rep1", {"postId": "lost_bag", "reporterId": uid["cat"], "reason": "spam",
                         "status": "open", "createdAt": ago(hours=1)})

    print(f"Seeded {len(PEOPLE)} accounts, {len(posts)} posts, "
          f"{sum(len(v) for v in replies.values())} replies, 1 report.")
    print("Demo login: demo@univo.test / univo-demo  (moderator 'Quiet Owl 27')")


if __name__ == "__main__":
    main()
