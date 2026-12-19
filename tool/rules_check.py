"""Checks firestore.rules against the local Firebase emulators.

Start the emulators first (they never touch the real project):
    firebase emulators:start --only auth,firestore
Then run:
    python tool/rules_check.py

Uses only the Python standard library. Wipes the emulator data before running.
"""
import json
import os
import secrets
import sys
import urllib.error
import urllib.request

PROJECT = os.environ.get("FIREBASE_PROJECT", "beyond-word-hadwan")
AUTH = "http://127.0.0.1:9099"
STORE = "http://127.0.0.1:8080"
DB = f"projects/{PROJECT}/databases/(default)/documents"

passed, failed = 0, []


def http(method, url, body=None, token=None):
    req = urllib.request.Request(url, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    data = json.dumps(body).encode() if body is not None else None
    try:
        with urllib.request.urlopen(req, data) as resp:
            text = resp.read().decode()
            return resp.status, json.loads(text) if text else {}
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()


def value(v):
    """Python value -> Firestore REST value."""
    if v is None:
        return {"nullValue": None}
    if isinstance(v, bool):
        return {"booleanValue": v}
    if isinstance(v, int):
        return {"integerValue": str(v)}
    if isinstance(v, str):
        return {"stringValue": v}
    if isinstance(v, list):
        return {"arrayValue": {"values": [value(x) for x in v]} if v else {}}
    if isinstance(v, dict):
        return {"mapValue": {"fields": {k: value(x) for k, x in v.items()}}}
    raise TypeError(v)


def fields(d):
    return {k: value(v) for k, v in d.items()}


def name(path):
    return f"{DB}/{path}"


def create(path, data, stamp=True):
    w = {"update": {"name": name(path), "fields": fields(data)},
         "currentDocument": {"exists": False}}
    if stamp:
        w["updateTransforms"] = [{"fieldPath": "createdAt", "setToServerValue": "REQUEST_TIME"}]
    return w


def put(path, data):
    """Create or overwrite, with no precondition (so the rules decide)."""
    return {"update": {"name": name(path), "fields": fields(data)},
            "updateTransforms": [{"fieldPath": "createdAt", "setToServerValue": "REQUEST_TIME"}]}


def update(path, data, increment=None):
    w = {"update": {"name": name(path), "fields": fields(data)},
         "updateMask": {"fieldPaths": list(data.keys())},
         "currentDocument": {"exists": True}}
    if increment:
        w["updateTransforms"] = [{"fieldPath": f, "increment": value(n)} for f, n in increment.items()]
    return w


def delete(path):
    return {"delete": name(path)}


def commit(token, *writes):
    status, _ = http("POST", f"{STORE}/v1/{DB}:commit", {"writes": list(writes)}, token)
    return status


def read(token, path):
    status, _ = http("GET", f"{STORE}/v1/{name(path)}", token=token)
    return status


def query(token, collection, field, op, val):
    body = {"structuredQuery": {
        "from": [{"collectionId": collection}],
        "where": {"fieldFilter": {"field": {"fieldPath": field}, "op": op, "value": value(val)}},
    }}
    status, _ = http("POST", f"{STORE}/v1/{DB}:runQuery", body, token)
    return status


def expect(allowed, label, status):
    """Allowed means HTTP 200; denied must be a real permission refusal (403),
    not some other error such as a malformed request."""
    global passed
    if status == (200 if allowed else 403):
        passed += 1
        print(f"  ok    {'ALLOW' if allowed else 'DENY '}  {label}")
    else:
        failed.append(label)
        print(f"  FAIL  expected {'ALLOW' if allowed else 'DENY'} (got HTTP {status}): {label}")


def sign_up(label):
    email = f"{label}-{secrets.token_hex(3)}@example.test"
    status, body = http("POST", f"{AUTH}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator",
                        {"email": email, "password": secrets.token_urlsafe(12), "returnSecureToken": True})
    assert status == 200, body
    return body["localId"], body["idToken"]


def main():
    # Fresh emulator data.
    http("DELETE", f"{STORE}/emulator/v1/projects/{PROJECT}/databases/(default)/documents")
    http("DELETE", f"{AUTH}/emulator/v1/projects/{PROJECT}/accounts")

    alice, a = sign_up("alice")
    bob, b = sign_up("bob")
    mod, m = sign_up("mod")

    print("Accounts and nicknames")
    expect(False, "bob creates his account as admin",
           commit(b, create(f"users/{bob}", {"isAdmin": True, "savedPosts": []})))
    for uid, tok in ((alice, a), (bob, b), (mod, m)):
        expect(True, "create own private account",
               commit(tok, create(f"users/{uid}", {"isAdmin": False, "savedPosts": []})))
    expect(False, "alice creates bob's account", commit(a, create("users/someone", {"isAdmin": False, "savedPosts": []})))
    expect(False, "invented nickname 'Official Admin 01'",
           commit(a, create(f"profiles/{alice}", {"nickname": "Official Admin 01"})))
    expect(True, "nickname 'Quiet Owl 27'", commit(a, create(f"profiles/{alice}", {"nickname": "Quiet Owl 27"})))
    expect(True, "nickname 'Brave Fox 42'", commit(b, create(f"profiles/{bob}", {"nickname": "Brave Fox 42"})))
    expect(True, "nickname 'Calm Panda 11'", commit(m, create(f"profiles/{mod}", {"nickname": "Calm Panda 11"})))
    expect(False, "change own nickname later", commit(a, update(f"profiles/{alice}", {"nickname": "Kind Cat 33"})))
    expect(False, "alice makes herself admin", commit(a, update(f"users/{alice}", {"isAdmin": True})))
    expect(True, "alice saves a post", commit(a, update(f"users/{alice}", {"savedPosts": ["p1"]})))
    expect(False, "bob reads alice's private account", read(b, f"users/{alice}"))
    expect(True, "alice reads her own private account", read(a, f"users/{alice}"))
    expect(True, "bob reads alice's public nickname", read(b, f"profiles/{alice}"))
    expect(False, "signed-out visitor reads a nickname", read(None, f"profiles/{alice}"))

    # The moderator is promoted directly in the emulator (like setting isAdmin in the console).
    assert commit("owner", update(f"users/{mod}", {"isAdmin": True})) == 200

    def post(author, nick, topic="confession", text="hello campus", image=None, status="approved"):
        return {"authorId": author, "authorName": nick, "topic": topic, "text": text, "image": image,
                "keywords": text.split(), "status": status, "likedBy": [], "replyCount": 0,
                "bestReplyId": None}

    print("Posts")
    expect(True, "alice posts text (live)", commit(a, create("posts/text1", post(alice, "Quiet Owl 27"))))
    expect(False, "alice posts as 'Brave Fox 42'", commit(a, create("posts/fake", post(alice, "Brave Fox 42"))))
    expect(False, "alice posts with bob's id", commit(a, create("posts/fake2", post(bob, "Brave Fox 42"))))
    expect(False, "unknown topic", commit(a, create("posts/fake3", post(alice, "Quiet Owl 27", topic="ads"))))
    expect(False, "photo post that skips review",
           commit(a, create("posts/photo0", post(alice, "Quiet Owl 27", image="data:image/jpeg;base64,AA"))))
    expect(True, "photo post waiting for review",
           commit(a, create("posts/photo1", post(alice, "Quiet Owl 27", image="data:image/jpeg;base64,AA", status="pending"))))
    expect(False, "post that starts with likes",
           commit(a, create("posts/fake4", {**post(alice, "Quiet Owl 27"), "likedBy": [bob, mod]})))
    expect(False, "bob sees alice's post under review", read(b, "posts/photo1"))
    expect(True, "alice sees her own post under review", read(a, "posts/photo1"))
    expect(True, "bob sees an approved post", read(b, "posts/text1"))
    expect(False, "signed-out visitor sees an approved post", read(None, "posts/text1"))
    expect(True, "feed query (approved only)", query(b, "posts", "status", "EQUAL", "approved"))
    expect(False, "query that would include others' pending posts", query(b, "posts", "status", "EQUAL", "pending"))

    print("Likes")
    expect(True, "bob likes", commit(b, update("posts/text1", {"likedBy": [bob]})))
    expect(False, "bob adds a like for alice too", commit(b, update("posts/text1", {"likedBy": [bob, alice]})))
    expect(False, "bob likes twice", commit(b, update("posts/text1", {"likedBy": [bob, bob]})))
    expect(True, "bob unlikes", commit(b, update("posts/text1", {"likedBy": []})))
    expect(False, "bob edits alice's text", commit(b, update("posts/text1", {"text": "hacked"})))
    expect(False, "bob likes a post under review", commit(b, update("posts/photo1", {"likedBy": [bob]})))

    print("Replies and best answers")
    expect(True, "alice asks a question", commit(a, create("posts/q1", post(alice, "Quiet Owl 27", topic="ask", text="where to print"))))
    expect(True, "bob answers (+ reply count)",
           commit(b, create("posts/q1/replies/r1", {"authorId": bob, "authorName": "Brave Fox 42", "text": "Library L2"}),
                  update("posts/q1", {}, increment={"replyCount": 1})))
    expect(False, "bob answers as alice",
           commit(b, create("posts/q1/replies/r2", {"authorId": alice, "authorName": "Quiet Owl 27", "text": "x"})))
    expect(False, "empty reply",
           commit(b, create("posts/q1/replies/r3", {"authorId": bob, "authorName": "Brave Fox 42", "text": ""})))
    expect(False, "reply to a post under review",
           commit(b, create("posts/photo1/replies/r4", {"authorId": bob, "authorName": "Brave Fox 42", "text": "hi"})))
    expect(False, "reply count jumps by 5", commit(b, update("posts/q1", {}, increment={"replyCount": 5})))
    expect(False, "bob picks the best answer on alice's question", commit(b, update("posts/q1", {"bestReplyId": "r1"})))
    expect(False, "alice picks a reply that doesn't exist", commit(a, update("posts/q1", {"bestReplyId": "nope"})))
    expect(True, "alice picks bob's best answer", commit(a, update("posts/q1", {"bestReplyId": "r1"})))
    expect(False, "best answer on a non-Q&A post", commit(a, update("posts/text1", {"bestReplyId": "r1"})))
    expect(True, "bob deletes his answer (clears best answer, count -1)",
           commit(b, delete("posts/q1/replies/r1"),
                  update("posts/q1", {"bestReplyId": None}, increment={"replyCount": -1})))

    print("Reports and moderation")
    report = {"postId": "text1", "reporterId": bob, "reason": "spam", "status": "open"}
    expect(True, "bob reports a post", commit(b, create("reports/rep1", report)))
    expect(False, "report filed in alice's name", commit(b, create("reports/rep2", {**report, "reporterId": alice})))
    expect(False, "unknown report reason", commit(b, create("reports/rep3", {**report, "reason": "boring"})))
    expect(False, "bob reads reports", read(b, "reports/rep1"))
    expect(True, "moderator reads reports", read(m, "reports/rep1"))
    expect(True, "moderator lists open reports", query(m, "reports", "status", "EQUAL", "open"))
    expect(False, "bob approves alice's photo post", commit(b, update("posts/photo1", {"status": "approved"})))
    expect(True, "moderator approves it", commit(m, update("posts/photo1", {"status": "approved"})))
    expect(True, "moderator resolves the report", commit(m, update("reports/rep1", {"status": "resolved"})))
    expect(True, "moderator hides a post", commit(m, update("posts/text1", {"status": "removed"})))
    expect(False, "bob sees the hidden post", read(b, "posts/text1"))
    expect(True, "moderator makes bob a moderator", commit(m, update(f"users/{bob}", {"isAdmin": True})))
    expect(True, "moderator removes bob again", commit(m, update(f"users/{bob}", {"isAdmin": False})))

    print("Kulliyyah and mahallah tags")
    expect(True, "post tagged KICT", commit(a, create("posts/kict1", {**post(alice, "Quiet Owl 27"), "place": "kict"})))
    expect(True, "post tagged Mahallah Ali", commit(a, create("posts/mali1", {**post(alice, "Quiet Owl 27"), "place": "m_ali"})))
    expect(False, "unknown place 'mmu'", commit(a, create("posts/bad_place", {**post(alice, "Quiet Owl 27"), "place": "mmu"})))

    print("Polls")
    poll = {**post(alice, "Quiet Owl 27", topic="news", text="Is the library aircon too cold?"),
            "poll": ["Yes", "No", "Bring a jacket"], "pollVotes": {"0": 0, "1": 0, "2": 0}}
    expect(True, "alice posts a poll", commit(a, create("posts/poll1", poll)))
    expect(False, "poll that starts with votes",
           commit(a, create("posts/poll_bad1", {**poll, "pollVotes": {"0": 9, "1": 0, "2": 0}})))
    expect(False, "poll with 5 options",
           commit(a, create("posts/poll_bad2", {**poll, "poll": ["a", "b", "c", "d", "e"],
                                                "pollVotes": {"0": 0, "1": 0, "2": 0, "3": 0, "4": 0}})))
    expect(False, "poll with no question",
           commit(a, create("posts/poll_bad3", {**poll, "text": "", "keywords": []})))
    expect(False, "poll with an empty option",
           commit(a, create("posts/poll_bad4", {**poll, "poll": ["Yes", "", "Maybe"]})))
    expect(True, "bob votes 'No' (private vote + count +1)",
           commit(b, create(f"posts/poll1/votes/{bob}", {"option": 1}),
                  update("posts/poll1", {}, increment={"pollVotes.`1`": 1})))
    expect(False, "bob votes again",
           commit(b, put(f"posts/poll1/votes/{bob}", {"option": 0}),
                  update("posts/poll1", {}, increment={"pollVotes.`0`": 1})))
    expect(False, "mod bumps the count without a vote", commit(m, update("posts/poll1", {}, increment={"pollVotes.`0`": 1})))
    expect(False, "mod votes once but adds 2",
           commit(m, create(f"posts/poll1/votes/{mod}", {"option": 0}),
                  update("posts/poll1", {}, increment={"pollVotes.`0`": 2})))
    expect(False, "mod votes 'Yes' but bumps 'No'",
           commit(m, create(f"posts/poll1/votes/{mod}", {"option": 0}),
                  update("posts/poll1", {}, increment={"pollVotes.`1`": 1})))
    expect(False, "mod votes for option 7",
           commit(m, create(f"posts/poll1/votes/{mod}", {"option": 7}),
                  update("posts/poll1", {}, increment={"pollVotes.`7`": 1})))
    expect(False, "mod casts bob's vote",
           commit(m, create(f"posts/poll1/votes/{bob}x", {"option": 0}),
                  update("posts/poll1", {}, increment={"pollVotes.`0`": 1})))
    expect(True, "bob sees his own vote", read(b, f"posts/poll1/votes/{bob}"))
    expect(False, "alice sees what bob voted", read(a, f"posts/poll1/votes/{bob}"))

    print("Replies to replies")
    expect(True, "alice posts", commit(a, create("posts/t2", post(alice, "Quiet Owl 27", text="study spots?"))))

    def reply(author, nick, text, parent=None, target=None, target_name=None):
        return {"authorId": author, "authorName": nick, "text": text,
                "parentId": parent, "replyToId": target, "replyToName": target_name}

    def add_reply(tok, rid, data):
        return commit(tok, create(f"posts/t2/replies/{rid}", data), update("posts/t2", {}, increment={"replyCount": 1}))

    expect(True, "bob replies (top level)", add_reply(b, "r1", reply(bob, "Brave Fox 42", "Library L3")))
    expect(True, "mod replies to bob's reply",
           add_reply(m, "r2", reply(mod, "Calm Panda 11", "L3 is packed", "r1", "r1", "Brave Fox 42")))
    expect(True, "alice replies to mod's reply (same thread)",
           add_reply(a, "r3", reply(alice, "Quiet Owl 27", "try L4", "r1", "r2", "Calm Panda 11")))
    expect(False, "a third level (parent is itself a reply to a reply)",
           add_reply(b, "r4", reply(bob, "Brave Fox 42", "deep", "r2", "r2", "Calm Panda 11")))
    expect(False, "reply naming the wrong person",
           add_reply(b, "r5", reply(bob, "Brave Fox 42", "hi", "r1", "r1", "Quiet Owl 27")))
    expect(False, "reply to a reply that doesn't exist",
           add_reply(b, "r6", reply(bob, "Brave Fox 42", "hi", "nope", "nope", "Brave Fox 42")))

    print("Activity inbox")

    def note(kind, actor, nick, post_id, reply_id, snippet="hi", count=1):
        return {"type": kind, "postId": post_id, "replyId": reply_id, "actorId": actor,
                "actorName": nick, "snippet": snippet, "count": count, "read": False}

    expect(True, "bob tells alice he replied to her post",
           commit(b, create(f"users/{alice}/activity/r_r1", note("reply", bob, "Brave Fox 42", "t2", "r1"))))
    expect(False, "bob claims mod's reply as his",
           commit(b, create(f"users/{alice}/activity/r_r2", note("reply", bob, "Brave Fox 42", "t2", "r2"))))
    expect(False, "note signed with someone else's nickname",
           commit(b, create(f"users/{alice}/activity/r_r1x", note("reply", bob, "Calm Panda 11", "t2", "r1"))))
    expect(False, "note to yourself",
           commit(a, create(f"users/{alice}/activity/r_r3", note("reply", alice, "Quiet Owl 27", "t2", "r3"))))
    expect(True, "mod tells bob he replied to his reply",
           commit(m, create(f"users/{bob}/activity/r_r2", note("replyToReply", mod, "Calm Panda 11", "t2", "r2"))))
    expect(False, "mod tells alice he replied to her reply (he didn't)",
           commit(m, create(f"users/{alice}/activity/r_r2", note("replyToReply", mod, "Calm Panda 11", "t2", "r2"))))
    expect(False, "bob reads alice's inbox", read(b, f"users/{alice}/activity/r_r1"))
    expect(True, "alice reads her inbox", read(a, f"users/{alice}/activity/r_r1"))
    expect(True, "alice marks a note read", commit(a, update(f"users/{alice}/activity/r_r1", {"read": True})))
    expect(False, "alice rewrites a note", commit(a, update(f"users/{alice}/activity/r_r1", {"snippet": "edited"})))
    expect(True, "bob likes alice's post", commit(b, update("posts/t2", {"likedBy": [bob]})))
    expect(True, "bob tells alice (1 like)",
           commit(b, put(f"users/{alice}/activity/l_t2", note("like", bob, "Brave Fox 42", "t2", None))))
    expect(False, "bob says 5 people liked it",
           commit(b, put(f"users/{alice}/activity/l_t2", note("like", bob, "Brave Fox 42", "t2", None, count=5))))
    expect(False, "mod sends a like note without liking",
           commit(m, put(f"users/{alice}/activity/l_t2", note("like", mod, "Calm Panda 11", "t2", None))))
    expect(True, "alice asks", commit(a, create("posts/q2", post(alice, "Quiet Owl 27", topic="ask", text="best cafe?"))))
    assert commit(b, create("posts/q2/replies/a1", reply(bob, "Brave Fox 42", "KICT cafe")),
                  update("posts/q2", {}, increment={"replyCount": 1})) == 200
    expect(False, "best-answer note before it was picked",
           commit(a, create(f"users/{bob}/activity/b_q2", note("best", alice, "Quiet Owl 27", "q2", "a1"))))
    assert commit(a, update("posts/q2", {"bestReplyId": "a1"})) == 200
    expect(True, "alice tells bob his answer was picked",
           commit(a, create(f"users/{bob}/activity/b_q2", note("best", alice, "Quiet Owl 27", "q2", "a1"))))
    expect(False, "mod sends a best-answer note on alice's question",
           commit(m, put(f"users/{bob}/activity/b_q2", note("best", mod, "Calm Panda 11", "q2", "a1"))))

    print("Deleting")
    expect(False, "bob deletes alice's post", commit(b, delete("posts/q1")))
    expect(True, "alice deletes her own post", commit(a, delete("posts/q1")))
    expect(True, "moderator deletes any post", commit(m, delete("posts/photo1")))

    print(f"\n{passed} passed, {len(failed)} failed")
    if failed:
        for label in failed:
            print("  -", label)
        sys.exit(1)


if __name__ == "__main__":
    main()
