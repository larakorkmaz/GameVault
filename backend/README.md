# GameVault backend

See the [Mac installation guide](../README.md). Windows launchers remain available for an existing Windows installation with a configured application credential.

## Friends and profile

Open the avatar menu and choose My profile. Lara is the local display name for alexgamer. Search by Oracle username in Friends. To try two players, use separate browser profiles and issue a separate code per player. Refresh Friends to see the other player's actions. Rejecting permanently closes that pair under the existing unique index. Canceling or removing deletes the relationship and permits a new request. Normal actions commit. The automated tests roll back.

The session determines the actor. The target comes from username search or a friendship ID. PR_SEND_FRIEND_REQUEST relies on the unique pair index for races. PR_MANAGE_FRIENDSHIP checks the participant and current state inside each write. The shared application account is trusted, so its credential must stay on the server. Artwork is original to this demo. Genre filters use local editorial labels.


From this directory in PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\Activate.ps1
python app.py
```

Before starting on a new machine, set GAMEVAULT_PASSWORD in the process environment from a secure local source. GAMEVAULT_DSN defaults to localhost:1521/FREEPDB1. The account is fixed in db.py. See .env.example for the variable names. An untracked .env is supported for local development only. Never submit a credential, code, wallet file, .env or virtual environment. On this PC start.ps1 handles the credential without printing it. The driver runs in thin mode.

Waitress listens only on 127.0.0.1:5077. Stop a foreground server with Ctrl+C. Do not run two copies on the same port.

## Design and authorization

- **demo.py** is a trusted local operator tool. A random code maps to one username in the operating system user's private demo directory. Only its SHA-256 digest is used as a filename. The entry is removed on use. Access to the local OS account is the trust boundary. Anyone able to run the tool as that user can impersonate a demo player. This system does not validate placeholder password hashes and is unsuitable for public authentication.
- **app.py** keeps identity, player ID and CSRF token in memory. The browser gets an opaque HttpOnly, SameSite=Strict cookie for one hour. Sign-out destroys the session. Restarting the server signs everyone out. The app checks same-origin JSON requests, rejects unexpected fields and derives the player ID from the session. Only game IDs, methods, amounts, ratings and comments come from the UI. Use a single local server process.
- **db.py** uses a small connection pool as GAMEVAULT_APP. The six allowed views are V_GAME_STORE, V_PLAYER_LIBRARY, V_ORDER_HISTORY, V_GAME_REVIEWS, V_FRIENDSHIPS and V_PLAYER_WALLET. The last view lets Flask resolve a username and read its current balance. It exposes no password field. The web client never receives the other players' balances. Reviews and store titles are public.
- **Writes** call PR_PURCHASE_GAME, PR_TOP_UP_WALLET, PR_SUBMIT_REVIEW, PR_SEND_FRIEND_REQUEST and PR_MANAGE_FRIENDSHIP with bound arguments. A successful request commits once. An exception rolls back and displays a business message without a database stack. A free order uses the procedure's required method argument but the zero-price path creates no payment. Server-side Oracle checks remain authoritative.
- **templates/index.html** and **static/** contain the responsive HTML, CSS, original artwork and vanilla JavaScript. There is no frontend build step or external asset service.
