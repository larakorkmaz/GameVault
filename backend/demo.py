"""Only the trusted local OS user can issue GameVault demo sign-in codes."""

import hashlib
import os
import secrets
import sys
import time
from pathlib import Path

CODE_DIR = Path(os.getenv("LOCALAPPDATA", Path.home())) / "GameVault" / "demo-codes"


def issue(username):
    CODE_DIR.mkdir(mode=0o700, parents=True, exist_ok=True)
    code = secrets.token_urlsafe(24)
    path = CODE_DIR / hashlib.sha256(code.encode()).hexdigest()
    path.write_text(username, encoding="utf8")
    return code


def consume(code):
    path = CODE_DIR / hashlib.sha256(code.encode()).hexdigest()
    try:
        age = time.time() - path.stat().st_mtime
        name = path.read_text(encoding="utf8")
        path.unlink()  # Only the request that removes the file can sign in.
        return name if 0 <= age <= 300 else None
    except OSError:
        return None


if __name__ == "__main__":
    username = sys.argv[1] if len(sys.argv) > 1 else "alexgamer"
    print(f"Local demo for {username}. Paste this one-use code within five minutes:")
    print(issue(username))
