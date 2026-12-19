"""Dedicated Mac presentation database. No Windows host database connections."""

import os
import re
import secrets
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = Path.home() / "Library/Application Support/GameVault"
NAME = "gamevault-oracle"
VOLUME = "gamevault-data"
IMAGE = "gvenzl/oracle-free:23-slim"
FILES = sorted((ROOT / "sql").glob("*.sql"))
COUNTS = dict(
    usr=30,
    player=25,
    publisher=10,
    category=10,
    game=25,
    game_category=40,
    orders=30,
    order_item=34,
    payment=36,
    review=20,
    friendship=20,
    price_history=47,
    game_price_audit=0,
)


def docker(*args, check=True, data=None):
    return subprocess.run(
        ["docker", *args],
        check=check,
        text=True,
        input=data,
        stdout=subprocess.PIPE,
        encoding="utf-8",
        errors="replace",
    )


def ready():
    for _ in range(180):
        if docker("exec", NAME, "healthcheck.sh", check=False).returncode == 0:
            return
        time.sleep(5)
    raise SystemExit("Oracle is still starting. Check Docker and the container logs.")


def secret(name):
    return (CONFIG / name).read_text().strip()


def sql(user, script):
    login = (
        "/ as sysdba"
        if user == "sys"
        else f'{user}/"{secret(user)}"@//localhost:1521/FREEPDB1'
    )
    session = f"""whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set echo off
set define off
set verify off
set sqlblanklines on
set linesize 250
connect {login}
"""
    if user == "sys":
        session += "alter session set container=FREEPDB1;\n"
    result = docker(
        "exec",
        "-i",
        "-e",
        "NLS_LANG=AMERICAN_AMERICA.AL32UTF8",
        NAME,
        "sqlplus",
        "-s",
        "-L",
        "/nolog",
        check=False,
        data=session + script + "\nexit success rollback\n",
    )
    # Do not echo database creation statements or passwords.
    errors = re.findall(r"^\s*((?:SP2|ORA|PLS)-\d+)", result.stdout, re.M)
    if result.returncode or errors:
        raise SystemExit(f"SQL failed for {user}: {errors or result.returncode}")
    return result.stdout


def create():
    docker("info")
    if (
        CONFIG.exists()
        or NAME in docker("ps", "-a", "--format", "{{.Names}}").stdout.split()
        or VOLUME in docker("volume", "ls", "-q").stdout.split()
    ):
        raise SystemExit(
            "Existing GameVault setup detected. Use ./start.sh or see README."
        )
    docker("pull", IMAGE)
    CONFIG.mkdir(parents=True, mode=0o700)
    for name in ("admin", "gamevault", "gamevault_app"):
        (CONFIG / name).write_text("Gv9" + secrets.token_hex(12))
    docker("volume", "create", VOLUME)
    docker(
        "create",
        "--name",
        NAME,
        "-p",
        "127.0.0.1:1521:1521",
        "-v",
        VOLUME + ":/opt/oracle/oradata",
        "-e",
        "ORACLE_PASSWORD_FILE=/tmp/gv-admin",
        IMAGE,
    )
    # The image runs as oracle. The source directory remains private to the Mac user.
    admin = CONFIG / "admin"
    admin.chmod(0o444)
    try:
        docker("cp", str(admin), NAME + ":/tmp/gv-admin")
    finally:
        admin.chmod(0o600)
    docker("start", NAME)
    print("Waiting for Oracle Free...", flush=True)
    ready()
    install()


def install():
    if (CONFIG / "installed").exists():
        raise SystemExit("Already installed.")
    sql(
        "sys",
        f"""
    DECLARE n NUMBER;
    BEGIN
      SELECT COUNT(*) INTO n FROM dba_users WHERE username IN ('GAMEVAULT','GAMEVAULT_APP');
      IF n > 0 THEN RAISE_APPLICATION_ERROR(-20980,'Existing schema'); END IF;
    END;
/
    CREATE ROLE gamevault_app_role;
    CREATE USER gamevault IDENTIFIED BY "{secret('gamevault')}" DEFAULT TABLESPACE users QUOTA 100M ON users;
    GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
          CREATE PROCEDURE, CREATE TRIGGER TO gamevault;
    CREATE USER gamevault_app IDENTIFIED BY "{secret('gamevault_app')}";
    GRANT CREATE SESSION TO gamevault_app;
    GRANT gamevault_app_role TO gamevault_app;
    """,
    )
    for path in FILES[:6]:
        print("Installing", path.name, flush=True)
        script = path.read_text(encoding="utf-8-sig")
        if path.name == "06_security.sql":
            # The administrator block is already handled above. Preserve the
            # original owner-only execution order for the automated install.
            _, marker, script = script.partition("-- BEGIN OWNER GRANTS")
            if not marker:
                raise SystemExit("Missing owner-grants section in 06_security.sql.")
        sql("gamevault", script)
    verify()
    (CONFIG / "installed").touch()


def verify():
    tests = FILES[6].read_text(encoding="utf-8-sig")
    for user, total in (("gamevault", 117), ("gamevault_app", 20)):
        output = sql(user, tests)
        if not re.search(rf"PASS: +{total} +FAIL: +0\b", output):
            print(output)
            raise SystemExit("Unexpected business test result.")
        if user == "gamevault_app" and "PASS request," not in output:
            raise SystemExit("Friendship check missing.")
        print(user, total, "checks passed")
    checks = {"SELECT COUNT(*) FROM " + table: n for table, n in COUNTS.items()}
    checks["SELECT COUNT(*) FROM user_objects WHERE status <> 'VALID'"] = 0
    checks["SELECT COUNT(*) FROM user_views"] = 6
    checks["SELECT COUNT(*) FROM user_objects WHERE object_type='PROCEDURE'"] = 5
    block = "DECLARE n NUMBER; BEGIN\n"
    for query, expected in checks.items():
        block += query.replace(" FROM ", " INTO n FROM ", 1) + ";\n"
        block += f"IF n <> {expected} THEN RAISE_APPLICATION_ERROR(-20981,'Unexpected count'); END IF;\n"
    sql("gamevault", block + "END;\n/")
    print(
        "Verified 327 sample rows, empty audit, valid objects and friendship operations."
    )


if __name__ == "__main__":
    os.umask(0o077)
    if [p.name[:2] for p in FILES] != [f"{i:02}" for i in range(1, 8)]:
        raise SystemExit("Expected scripts 01 through 07.")
    mode = sys.argv[1]
    if mode == "create":
        create()
    elif mode == "start":
        if not (CONFIG / "installed").exists():
            raise SystemExit("Run ./setup.sh first. For incomplete setup see README.")
        docker("start", NAME)
        ready()
    elif mode == "verify":
        verify()
    elif mode == "resume":
        ready()
        install()
    else:
        raise SystemExit("Use create, start, resume or verify.")
