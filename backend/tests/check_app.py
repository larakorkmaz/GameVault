"""Run from backend with the test dependencies. Only GAMEVAULT_APP is used."""

import hashlib
import json
import sys
import threading
from pathlib import Path

from playwright.sync_api import sync_playwright
from werkzeug.serving import make_server

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import app
import db
import demo

OUT = ROOT / "evidence"
OUT.mkdir(exist_ok=True)
log = []


def check(label, passed):
    assert passed, label
    log.append("PASS  " + label)
    print(log[-1], flush=True)


def snapshot(conn):
    data = {}
    for view in (
        "game_store",
        "player_library",
        "order_history",
        "game_reviews",
        "player_wallet",
        "friendships",
    ):
        rows = db.rows(conn, "SELECT * FROM gamevault.v_" + view)
        data[view] = sorted(
            json.dumps(row, sort_keys=True, default=str) for row in rows
        )
    digest = hashlib.sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()
    log.append(
        "Restricted view row counts: " + str({k: len(v) for k, v in data.items()})
    )
    log.append("SHA-256: " + digest)
    return digest


def api_tests(web, conn):
    a, b = web.test_client(), web.test_client()
    headers = {"X-GameVault": "1"}
    check("Guest cannot open orders", a.get("/api/orders").status_code == 401)
    check(
        "Guest cannot purchase",
        a.post("/api/games/3/purchase", json={"method": "Card"}).status_code == 401,
    )
    code = demo.issue("alexgamer")
    check(
        "One-time local login",
        a.post("/api/login", json={"code": code}, headers=headers).status_code == 200,
    )
    check(
        "Code replay denied",
        b.post("/api/login", json={"code": code}, headers=headers).status_code == 401,
    )
    check(
        "Second demo session",
        b.post(
            "/api/login", json={"code": demo.issue("gamer10")}, headers=headers
        ).status_code
        == 200,
    )
    sa, sb = a.get("/api/state").json, b.get("/api/state").json
    check(
        "Different wallet and library per session",
        sa["balance"] == db.balance(conn, 1)
        and sorted(sa["owned"]) == sorted(db.library(conn, 1))
        and sb["balance"] == 0
        and 1 in sa["owned"]
        and 1 not in sb["owned"],
    )
    check(
        "Order histories isolated",
        {r["order_id"] for r in a.get("/api/orders").json}
        == {o["order_id"] for o in db.history(conn, 1)}
        and {r["order_id"] for r in b.get("/api/orders").json} == {11},
    )
    check(
        "Cannot request another player's orders",
        b.get("/api/orders?player_id=1").status_code == 403,
    )

    def post(url, body):
        return b.post(
            "/api/" + url, json=body, headers={**headers, "X-CSRF": sb["csrf"]}
        )

    check(
        "Missing CSRF token rejected",
        b.post("/api/top-up", json={"amount": "1"}, headers=headers).status_code == 403,
    )
    check(
        "Browser player override rejected",
        post("top-up", {"amount": "10", "player_id": 1}).status_code == 400,
    )
    check(
        "Review author override rejected",
        post(
            "games/1/review", {"player_id": 1, "rating": "P", "comment": "x"}
        ).status_code
        == 400,
    )
    check(
        "Nonowner cannot review",
        post("games/1/review", {"rating": "P", "comment": "x"}).json["code"]
        == "ORA-20012",
    )
    check(
        "Invalid rating rejected",
        post("games/16/review", {"rating": "Y", "comment": "x"}).status_code == 400,
    )
    check(
        "Duplicate purchase rejected",
        post("games/16/purchase", {"method": "Card"}).json["code"] == "ORA-20005",
    )
    check(
        "Invalid top-up rejected", post("top-up", {"amount": "-5"}).status_code == 400
    )
    check(
        "Zero top-up rejected in Oracle",
        post("top-up", {"amount": "0"}).json["code"] == "ORA-20007",
    )
    check(
        "Sign-out revokes session",
        post("logout", {}).status_code == 200
        and b.get("/api/orders").status_code == 401,
    )


def browser_tests(web):
    # A single-threaded local test server serializes access to the rollback fixture.
    server = make_server("127.0.0.1", 0, web)
    worker = threading.Thread(target=server.serve_forever, daemon=True)
    worker.start()
    try:
        with sync_playwright() as pw:
            browser = pw.chromium.launch(channel="chrome", headless=True)
            page = browser.new_page(viewport={"width": 1440, "height": 990})
            page.set_default_timeout(5000)
            errors = []
            page.on("pageerror", lambda exc: errors.append(str(exc)))
            page.goto(f"http://127.0.0.1:{server.server_port}")

            def button(s):
                page.get_by_role("button", name=s, exact=True).click()

            def visible(s):
                page.get_by_text(s, exact=True).first.wait_for(state="visible")

            def shot(name):
                page.wait_for_timeout(350)
                page.screenshot(path=OUT / (name + ".png"))

            def open_title(title):
                page.locator("nav").get_by_text("Store").click()
                page.locator(".card").filter(has_text=title).first.click()
                page.locator(".details").wait_for()

            def confirm():
                page.locator("dialog [type=submit]").click()

            def closed():
                page.locator("dialog").wait_for(state="hidden")

            def notify_done():
                page.locator("#toast").wait_for(state="hidden", timeout=7000)

            button("Sign in")
            page.locator("input[name=code]").fill(demo.issue("gamer10"))
            confirm()
            visible("gamer10")
            notify_done()
            check("23 active cards render", page.locator(".card").count() == 23)
            shot("01_store")
            page.locator(".categories").get_by_text("Racing", exact=True).click()
            check("Genre navigation", page.locator(".card").count() == 2)
            page.locator(".categories").get_by_text("All", exact=True).click()
            page.get_by_role("searchbox").fill("speed")
            check("Search narrows catalog", page.locator(".card").count() == 1)
            page.get_by_role("searchbox").fill("")
            button("Next game")
            visible("Shadow Valley")
            button("Previous game")
            open_title("Speed Legends")
            shot("02_details")
            button("Buy for $19.99")
            page.locator("dialog label").filter(has_text="Wallet").click()
            confirm()
            visible("Insufficient wallet balance.")
            shot("03_oracle_error")
            check(
                "Oracle wallet rejection appears in browser",
                page.locator(".error").inner_text() == "Insufficient wallet balance.",
            )
            button("Close")
            page.locator(".wallet").click()
            button("$25")
            shot("04_top_up")
            confirm()
            visible("$25.00")
            button("Buy for $19.99")
            page.locator("dialog label").filter(has_text="Wallet").click()
            confirm()
            visible("$5.01")
            visible("Write a review")
            check(
                "Wallet top-up and paid checkout",
                page.locator(".wallet").inner_text().strip() == "$5.01",
            )
            button("Write a review")
            page.locator("textarea").fill("Loved the night circuits.")
            confirm()
            visible("Loved the night circuits.")
            button("Edit review")
            page.locator("dialog label").filter(has_text="No").click()
            page.locator("textarea").fill("The final lap needs more checkpoints.")
            confirm()
            visible("The final lap needs more checkpoints.")
            check(
                "Review inserted and edited",
                page.locator(".review")
                .filter(has_text="The final lap needs more checkpoints.")
                .locator(".negative")
                .count()
                == 1,
            )
            notify_done()
            shot("05_review")
            open_title("Battle Arena")
            button("Get for free")
            confirm()
            visible("Write a review")
            check(
                "Free acquisition did not debit wallet",
                page.locator(".wallet").inner_text().strip() == "$5.01",
            )
            open_title("Farm Life")
            button("Buy for $14.99")
            confirm()
            visible("Write a review")
            page.locator("nav").get_by_text("Library").click()
            page.locator(".card").first.wait_for()
            check(
                "Card purchase and library additions",
                page.locator(".card").count() == 4
                and page.locator(".wallet").inner_text().strip() == "$5.01",
            )
            notify_done()
            shot("06_library")
            page.locator("nav").get_by_text("Orders").click()
            page.locator("tbody").wait_for()
            check(
                "History includes all three new orders",
                page.locator("tbody tr").count() == 4,
            )
            shot("07_orders")
            page.set_viewport_size({"width": 390, "height": 844})
            page.locator("nav").get_by_text("Store").click()
            page.locator(".hero").wait_for()
            check(
                "Phone layout fits viewport",
                page.evaluate("document.documentElement.scrollWidth <= innerWidth"),
            )
            shot("08_mobile")
            check("No uncaught browser errors", not errors)
            page.set_viewport_size({"width": 1440, "height": 990})
            page.reload()
            page.locator(".profile").click()
            button("Sign out")
            button("Sign in")
            page.locator("input[name=code]").fill(demo.issue("alexgamer"))
            confirm()
            visible("Lara")
            notify_done()
            shot("10_lara_store")
            page.locator(".profile").click()
            page.get_by_text("My profile", exact=True).click()
            page.locator(".bio").wait_for()
            shot("11_profile")
            page.locator("nav a[href='#friends']").click()
            page.get_by_role("searchbox").fill("gamer10")
            button("Add friend")
            page.locator("[data-friend=cancel]").first.wait_for()
            notify_done()
            shot("12_friends")
            page.locator(".person[data-name=gamer10] button").click()
            page.locator(".person[data-name=gamer10]").wait_for(state="hidden")
            page.locator(".person[data-name=gamer11] [data-friend=accept]").click()
            page.locator(".person[data-name=gamer11] [data-friend=remove]").wait_for()
            check("Friends UI send, cancel and accept", not errors)
            page.set_viewport_size({"width": 390, "height": 844})
            check(
                "Mobile friends layout",
                page.evaluate("document.documentElement.scrollWidth<=innerWidth"),
            )
            notify_done()
            shot("13_mobile_friends")
            browser.close()
    finally:
        server.shutdown()
        server.server_close()
        worker.join()


if __name__ == "__main__":
    pool = db.pool()
    with pool.acquire() as conn:
        log.append(str(db.rows(conn, "SELECT USER AS app_user FROM dual")))
        grants = db.rows(
            conn,
            """SELECT table_name, privilege FROM role_tab_privs
            WHERE role='GAMEVAULT_APP_ROLE' AND owner='GAMEVAULT' ORDER BY table_name""",
        )
        log.extend(str(r) for r in grants)
        expected = {
            "V_GAME_STORE",
            "V_GAME_REVIEWS",
            "V_PLAYER_WALLET",
            "V_FRIENDSHIPS",
            "V_PLAYER_LIBRARY",
            "V_ORDER_HISTORY",
        }
        procs = {
            "PR_SEND_FRIEND_REQUEST",
            "PR_MANAGE_FRIENDSHIP",
            "PR_PURCHASE_GAME",
            "PR_TOP_UP_WALLET",
            "PR_SUBMIT_REVIEW",
        }
        check(
            "Six approved views and five procedures only",
            {(r["table_name"], r["privilege"]) for r in grants}
            == {(v, "SELECT") for v in expected} | {(p, "EXECUTE") for p in procs},
        )
        before = snapshot(conn)
        try:
            web = app.create_app(test_connection=conn)
            api_tests(web, conn)
            from social import social_tests

            social_tests(web, check)
            browser_tests(web)
            log.append("Before rollback: " + str(db.history(conn, 11)))
        finally:
            conn.rollback()
            log.append("Oracle ROLLBACK issued.")
    pool.close()
    second = db.pool()
    with second.acquire() as other:
        check(
            "Fresh Oracle session matches original visible rows",
            snapshot(other) == before,
        )
    second.close()
    (OUT / "oracle_tests.txt").write_text("\n".join(log) + "\n", encoding="utf8")
