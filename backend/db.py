"""Only the role's views and definer-rights procedures are used."""

import os
from pathlib import Path

import oracledb
from dotenv import load_dotenv

load_dotenv(Path(__file__).with_name(".env"))


def pool():
    password = os.getenv("GAMEVAULT_PASSWORD")
    if not password:
        raise RuntimeError("Set GAMEVAULT_PASSWORD or use start.ps1.")
    return oracledb.create_pool(
        user="GAMEVAULT_APP",
        password=password,
        dsn=os.getenv("GAMEVAULT_DSN", "localhost:1521/FREEPDB1"),
        min=1,
        max=5,
        increment=1,
        getmode=oracledb.POOL_GETMODE_TIMEDWAIT,
        wait_timeout=5000,
        timeout=120,
    )


def rows(conn, sql, **params):
    with conn.cursor() as cur:
        cur.execute(sql, params)
        keys = [column.name.lower() for column in cur.description]
        return [dict(zip(keys, row)) for row in cur]


def player(conn, username):
    matches = rows(
        conn,
        """
        SELECT player_id, username FROM gamevault.v_player_wallet
        WHERE username = :username""",
        username=username,
    )
    return matches[0] if len(matches) == 1 else None


def balance(conn, pid):
    result = rows(
        conn,
        "SELECT wallet_balance FROM gamevault.v_player_wallet WHERE player_id=:pid",
        pid=pid,
    )
    return result[0]["wallet_balance"]


def catalog(conn):
    return rows(
        conn,
        """
        SELECT g.game_id, g.title, g.description, g.price, g.publisher_name,
               TO_CHAR(g.release_date, 'DD Mon YYYY', 'NLS_DATE_LANGUAGE=English') released,
               COUNT(r.review_id) review_count,
               COUNT(CASE WHEN r.rating='P' THEN 1 END) positives
        FROM gamevault.v_game_store g
        LEFT JOIN gamevault.v_game_reviews r ON r.game_id=g.game_id
        GROUP BY g.game_id, g.title, g.description, g.price, g.publisher_name, g.release_date
        ORDER BY g.title""",
    )


def library(conn, pid):
    return [
        r["game_id"]
        for r in rows(
            conn,
            """
        SELECT game_id FROM gamevault.v_player_library
        WHERE player_id=:pid ORDER BY title""",
            pid=pid,
        )
    ]


def history(conn, pid):
    return rows(
        conn,
        """
        SELECT order_id, TO_CHAR(order_date,'YYYY-MM-DD HH24:MI') ordered,
               total_amount, order_status
        FROM gamevault.v_order_history
        WHERE player_id=:pid ORDER BY order_date DESC, order_id DESC""",
        pid=pid,
    )


def reviews(conn, gid, pid):
    return rows(
        conn,
        """
        SELECT username, rating, comment_text,
               CASE WHEN player_id=:pid THEN 1 ELSE 0 END mine,
               TO_CHAR(NVL(updated_at,created_at),'YYYY-MM-DD') posted,
               CASE WHEN updated_at IS NULL THEN 0 ELSE 1 END edited
        FROM gamevault.v_game_reviews WHERE game_id=:gid
        ORDER BY mine DESC, NVL(updated_at,created_at) DESC, review_id""",
        gid=gid,
        pid=pid,
    )


def friends(conn, pid, search):
    # Show only the signed-in player's relationships. Never return wallet fields.
    return rows(
        conn,
        """
        SELECT p.username, f.friendship_id, f.status,
               CASE WHEN f.sender_id=:pid THEN 1 ELSE 0 END outgoing,
               TO_CHAR(NVL(f.accepted_date,f.request_date),'DD Mon YYYY') since
        FROM gamevault.v_player_wallet p
        LEFT JOIN gamevault.v_friendships f
          ON (f.sender_id=:pid AND f.receiver_id=p.player_id)
          OR (f.receiver_id=:pid AND f.sender_id=p.player_id)
        WHERE p.player_id<>:pid
          AND ((:term IS NULL AND f.status IN ('Pending','Accepted'))
           OR INSTR(LOWER(p.username),LOWER(:term))>0)
        ORDER BY LOWER(p.username)
""",
        pid=pid,
        term=search,
    )
