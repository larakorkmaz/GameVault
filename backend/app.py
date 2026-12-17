"""GameVault local demo. Run python app.py or use start.ps1 on Windows."""

import re
import secrets
import time
from decimal import Decimal
from threading import Lock

import oracledb
from flask import Flask, jsonify, make_response, render_template, request

import db
from demo import consume


class Problem(Exception):
    def __init__(self, message, status=400):
        self.message = message
        self.status = status


def create_app(test_connection=None):
    app = Flask(__name__)
    app.config.update(
        MAX_CONTENT_LENGTH=16384, TRUSTED_HOSTS=["localhost", "127.0.0.1"]
    )
    pool = None if test_connection is not None else db.pool()
    sessions = {}
    lock = Lock()

    @app.after_request
    def protect(response):
        response.headers["Content-Security-Policy"] = (
            "default-src 'self'; object-src 'none'; frame-ancestors 'none'; "
            "base-uri 'none'; form-action 'self'"
        )
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["Referrer-Policy"] = "no-referrer"
        if request.path.startswith("/api/"):
            response.headers["Cache-Control"] = "no-store"
        return response

    @app.errorhandler(Problem)
    def problem(error):
        return jsonify(error=error.message), error.status

    @app.errorhandler(oracledb.Error)
    def oracle_error(exc):
        error = exc.args[0]
        if 20000 <= error.code <= 20999:
            # Show the business error, never the Oracle stack or connection details.
            message = error.message.splitlines()[0].split(": ", 1)[-1]
            return jsonify(error=message, code=f"ORA-{error.code}"), 409
        return (
            jsonify(error="Oracle could not complete this request. Please try again."),
            503,
        )

    def current():
        sid = request.cookies.get("gv_session", "")
        with lock:
            for key in list(sessions):
                if sessions[key]["until"] <= time.monotonic():
                    del sessions[key]
            return sessions.get(sid)

    def payload(fields):
        if request.headers.get("X-GameVault") != "1" or not request.is_json:
            raise Problem("Use the local GameVault page.", 403)
        if request.origin and request.origin != request.host_url.rstrip("/"):
            raise Problem("This request came from another site.", 403)
        data = request.get_json(silent=True)
        if not isinstance(data, dict) or set(data) != set(fields):
            raise Problem("Unexpected request fields.", 400)
        return data

    def require_user():
        user = current()
        if not user:
            raise Problem("Sign in with a fresh local demo code.", 401)
        if request.method == "POST" and request.headers.get("X-CSRF") != user["csrf"]:
            raise Problem("Refresh the page before continuing.", 403)
        return user

    def database(action, write=False):
        # Tests share one isolated, uncommitted connection. No HTTP option enables this.
        if test_connection is not None:
            return action(test_connection)
        with pool.acquire() as conn:
            try:
                result = action(conn)
                if write:
                    conn.commit()
                return result
            except Exception:
                conn.rollback()
                raise

    @app.get("/")
    def home():
        return render_template("index.html")

    @app.post("/api/login")
    def login():
        code = payload(["code"])["code"]
        name = consume(code.strip()) if isinstance(code, str) else None
        account = database(lambda c: db.player(c, name)) if name else None
        if not account:
            raise Problem(
                "Invalid or expired code. Generate a new code on this computer.", 401
            )
        sid = secrets.token_urlsafe(32)
        with lock:
            sessions.pop(request.cookies.get("gv_session"), None)
            sessions[sid] = dict(
                account, csrf=secrets.token_urlsafe(24), until=time.monotonic() + 3600
            )
        response = make_response(jsonify(ok=True))
        response.set_cookie(
            "gv_session", sid, httponly=True, samesite="Strict", max_age=3600
        )
        return response

    @app.post("/api/logout")
    def logout():
        require_user()
        payload([])
        with lock:
            sessions.pop(request.cookies.get("gv_session"), None)
        response = make_response(jsonify(ok=True))
        response.delete_cookie("gv_session")
        return response

    @app.get("/api/state")
    def state():
        user = current()

        def load(conn):
            data = dict(games=db.catalog(conn), owned=[], username=None)
            if user:
                pid = user["player_id"]
                data.update(
                    username=user["username"],
                    csrf=user["csrf"],
                    balance=db.balance(conn, pid),
                    owned=db.library(conn, pid),
                )
            return data

        return jsonify(database(load))

    @app.get("/api/orders")
    def orders():
        pid = require_user()["player_id"]
        if request.args:
            raise Problem("Order history uses the signed-in account only.", 403)
        return jsonify(database(lambda c: db.history(c, pid)))

    @app.get("/api/games/<int:gid>/reviews")
    def reviews(gid):
        user = current()
        return jsonify(
            database(lambda c: db.reviews(c, gid, user["player_id"] if user else None))
        )

    def execute(proc, args):
        def call(conn):
            with conn.cursor() as cur:
                cur.callproc("GAMEVAULT." + proc, args)

        database(call, write=True)
        return jsonify(ok=True)

    @app.post("/api/games/<int:gid>/purchase")
    def purchase(gid):
        pid = require_user()["player_id"]
        method = payload(["method"])["method"]
        if method not in ("Card", "Wallet"):
            raise Problem("Choose Card or Wallet.")
        return execute("PR_PURCHASE_GAME", [pid, gid, method])

    @app.post("/api/top-up")
    def top_up():
        pid = require_user()["player_id"]
        value = payload(["amount"])["amount"]
        if not isinstance(value, str) or not re.fullmatch(
            r"[0-9]{1,8}(?:\.[0-9]{1,2})?", value
        ):
            raise Problem("Enter a positive amount with up to two decimal places.")
        return execute("PR_TOP_UP_WALLET", [pid, Decimal(value)])

    @app.post("/api/games/<int:gid>/review")
    def review(gid):
        pid = require_user()["player_id"]
        data = payload(["rating", "comment"])
        comment = data["comment"]
        if data["rating"] not in ("P", "N") or not isinstance(comment, str):
            raise Problem("Choose a rating and enter your comments.")
        if not comment.strip() or len(comment.encode("utf8")) > 2000:
            raise Problem("Enter a review between 1 and 2,000 bytes.")
        return execute("PR_SUBMIT_REVIEW", [pid, gid, data["rating"], comment.strip()])

    @app.get("/api/friends")
    def friends():
        pid = require_user()["player_id"]
        term = request.args.get("q", "").strip()
        return jsonify(database(lambda conn: db.friends(conn, pid, term)))

    @app.post("/api/friends")
    def send_request():
        pid = require_user()["player_id"]
        target = payload(["username"])["username"]
        if not isinstance(target, str) or not target.strip() or len(target) > 100:
            raise Problem("Enter a valid username.")
        return execute("PR_SEND_FRIEND_REQUEST", [pid, target.strip()])

    @app.post("/api/friends/<int:fid>")
    def manage_friend(fid):
        pid = require_user()["player_id"]
        action = payload(["action"])["action"]
        if action not in ("accept", "reject", "cancel", "remove") or fid > 10**18:
            raise Problem("Invalid friendship action.")
        return execute("PR_MANAGE_FRIENDSHIP", [pid, fid, action])

    return app


if __name__ == "__main__":
    from waitress import serve

    print("GameVault: http://127.0.0.1:5077", flush=True)
    serve(create_app(), host="127.0.0.1", port=5077, threads=4)
