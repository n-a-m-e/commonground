"""Disposable VM-only Matrix API assertions; not the CommonGround policy gateway."""
import json
import sys
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import quote
from urllib.request import Request, urlopen

BASE = "http://127.0.0.1:8008"
PREFIX = "/_matrix/client/v3"
STATE = Path("/tmp/commonground-matrix-test.json")


def request(method, path, body=None, token=None, expected=200):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    req = Request(BASE + path, data=None if body is None else json.dumps(body).encode(),
                  headers=headers, method=method)
    try:
        with urlopen(req, timeout=30) as response:
            status, data = response.status, json.load(response)
    except HTTPError as response:
        status, data = response.code, json.load(response)
    assert status == expected, (method, path, status, expected)
    return data


def login(name):
    return request("POST", PREFIX + "/login", {
        "type": "m.login.password",
        "identifier": {"type": "m.id.user", "user": name},
        "password": f"fixture-{name}-password",
    })["access_token"]


def verify(room, event, bob):
    history = request("GET", PREFIX + "/rooms/" + quote(room, safe="") +
                      "/messages?dir=b&limit=20", token=bob)
    assert any(item["event_id"] == event and
               item["content"].get("body") == "fictional integration message"
               for item in history["chunk"]), "Persisted message missing"


if sys.argv[1] == "create":
    assert request("GET", PREFIX + "/account/whoami", expected=401)["errcode"] == "M_MISSING_TOKEN"
    request("POST", PREFIX + "/register", {
        "username": "unapproved", "password": "fictional-password"
    }, expected=403)
    alice, bob = login("alice"), login("bob")
    room = request("POST", PREFIX + "/createRoom", {
        "preset": "private_chat", "visibility": "private",
        "invite": ["@bob:commonground.test"],
        "creation_content": {"m.federate": False},
    }, alice)["room_id"]
    escaped = quote(room, safe="")
    request("POST", PREFIX + "/join/" + escaped, {}, bob)
    event = request("PUT", PREFIX + "/rooms/" + escaped +
                    "/send/m.room.message/fixture-1",
                    {"msgtype": "m.text", "body": "fictional integration message"},
                    alice)["event_id"]
    verify(room, event, bob)
    STATE.write_text(json.dumps({"room": room, "event": event}))
elif sys.argv[1] == "verify":
    state = json.loads(STATE.read_text())
    verify(state["room"], state["event"], login("bob"))
else:
    raise SystemExit("unknown test phase")
