import demo


def social_tests(web, check):
    headers = {"X-GameVault": "1"}

    def login(name):
        client = web.test_client()
        client.post("/api/login", json={"code": demo.issue(name)}, headers=headers)
        csrf = client.get("/api/state").json["csrf"]

        def post(data, fid=None):
            path = "/api/friends" + ("/" + str(fid) if fid else "")
            return client.post(path, json=data, headers={**headers, "X-CSRF": csrf})

        return client, post

    a, send = login("alexgamer")
    b, reply = login("gamer10")
    other, intrude = login("gamer11")
    check(
        "Guests denied friends",
        web.test_client().get("/api/friends").status_code == 401,
    )
    check(
        "Session actor cannot be overridden",
        send({"player_id": 11, "username": "gamer12"}).status_code == 400,
    )
    check(
        "Friend CSRF protection",
        a.post("/api/friends", json={}, headers=headers).status_code == 403,
    )
    check(
        "Cannot add self", send({"username": "alexgamer"}).json["code"] == "ORA-20201"
    )
    check(
        "Unknown player",
        send({"username": "absent-player"}).json["code"] == "ORA-20202",
    )
    target = {"username": "gamer10"}

    def find(client, name):
        return next(
            r
            for r in client.get("/api/friends?q=" + name).json
            if r["username"] == name
        )

    check(
        "Username search excludes funds",
        set(find(a, "gamer10"))
        == {"username", "friendship_id", "status", "outgoing", "since"},
    )
    check("Send", send(target).status_code == 200)
    fid = find(a, "gamer10")["friendship_id"]
    check(
        "Incoming and outgoing",
        find(a, "gamer10")["outgoing"] and not find(b, "alexgamer")["outgoing"],
    )
    check("Third player cannot see request", not find(other, "alexgamer")["status"])
    check("Duplicate", send(target).json["code"] == "ORA-20203")
    check(
        "Reverse duplicate",
        reply({"username": "alexgamer"}).json["code"] == "ORA-20203",
    )
    for action in ("accept", "reject", "cancel", "remove"):
        check(
            "Outsider denied " + action,
            intrude({"action": action}, fid).json["code"] == "ORA-20205",
        )
    for action in ("accept", "reject", "remove"):
        check(
            "Sender denied " + action, send({"action": action}, fid).status_code == 409
        )
    check("Receiver cannot cancel", reply({"action": "cancel"}, fid).status_code == 409)
    check(
        "Cancel",
        send({"action": "cancel"}, fid).status_code == 200
        and not find(a, "gamer10")["status"],
    )
    check("Send again", send(target).status_code == 200)
    fid = find(a, "gamer10")["friendship_id"]
    check(
        "Accept",
        reply({"action": "accept"}, fid).status_code == 200
        and find(a, "gamer10")["status"] == "Accepted",
    )
    check("Cannot reject accepted", reply({"action": "reject"}, fid).status_code == 409)
    check(
        "Outsider cannot remove", intrude({"action": "remove"}, fid).status_code == 409
    )
    check(
        "Remove",
        reply({"action": "remove"}, fid).status_code == 200
        and not find(a, "gamer10")["status"],
    )
    send({"username": "gamer12"})
    _, receiver = login("gamer12")
    fid = find(a, "gamer12")["friendship_id"]
    check(
        "Reject",
        receiver({"action": "reject"}, fid).status_code == 200
        and find(a, "gamer12")["status"] == "Rejected",
    )
    check(
        "Rejected pair remains closed", send({"username": "gamer12"}).status_code == 409
    )
    check(
        "Prepare incoming request",
        intrude({"username": "alexgamer"}).status_code == 200,
    )
