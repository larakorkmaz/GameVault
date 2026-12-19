# GameVault — Installation and troubleshooting

A local game store for the Database Design and Management course. Flask serves the interface on the Mac. Oracle Database Free runs in Docker. The app uses python-oracledb in thin mode, so the Mac needs neither Oracle Instant Client nor SQL Developer to run the demo.

This repository rebuilds the **original 327-row course dataset**. It includes the Phase 7B friendship system and Lara's profile. It contains no live Windows export, saved logins, local purchases or personal credentials.

## 1. Prepare the MacBook

- Install [Docker Desktop for Mac](https://docs.docker.com/desktop/setup/install/mac-install/) for the correct processor and open it. Allow at least 4 GB of Docker memory and plan for 15 GB of free disk space.
- Install [Python 3.13](https://www.python.org/downloads/macos/) and Git. Run `xcode-select --install` if macOS requests developer tools for Git. The scripts require Python 3.11 or later and Bash.
- Use a GitHub account with access to this private repository. For HTTPS authentication, sign in through your Git credential manager or run `gh auth login` and `gh auth setup-git` if GitHub CLI is installed. Never put a token in a clone URL.
- Check the architecture with `uname -m`. Apple Silicon reports `arm64` and Intel reports `x86_64`. The [gvenzl/oracle-free image](https://github.com/gvenzl/oci-oracle-free#oracle-database-free-on-apple-macbooks-with-arm-m-chips) supports native ARM from Oracle Free 23.5 onwards. The installer uses the multi-architecture `23-slim` tag. Leave Docker's platform override unset so Docker chooses the native image. No Rosetta or x86 emulation is required.

## 2. First installation

Use Terminal. The first run needs internet for Git, Python packages and the Oracle image. Do this before presentation day.

```bash
mkdir -p ~/Projects
cd ~/Projects
git clone https://github.com/larakorkmaz/GameVault.git
cd GameVault
python3 --version
docker info
./setup.sh
```

If the selected Python is too old, use `PYTHON=python3.13 ./setup.sh`. A ZIP download may need `chmod +x setup.sh start.sh demo.sh test.sh`.

The installer builds a local virtual environment, pulls Oracle Free, creates the **gamevault-oracle** container and mounts the **gamevault-data** named volume at `/opt/oracle/oradata`. Port 1521 is published on loopback only. Startup can take several minutes. Use a second terminal for `docker logs --tail 30 gamevault-oracle`. Keep logs private.

The Python helper generates distinct random credentials in the private folder `~/Library/Application Support/GameVault/`. Keep this directory outside Git. It uses the container's OS-authenticated SYSDBA session only for provisioning inside FREEPDB1. GAMEVAULT owns the course objects. GAMEVAULT_APP receives CREATE SESSION and GAMEVAULT_APP_ROLE with six view reads and five procedure executions. The browser never receives database credentials. The Flask launcher reads only the application password. No .env file is required.

The installer refuses to reuse an existing configuration, container or volume. It creates the accounts, installs 01–06 as the owner and runs 07 separately as owner and application user. It checks 117 owner cases, 20 role cases, the additional friendship operation test, each sample table count, an empty audit table and object validity. Wait for the success message before starting the web server.

## 3. Start and sign in

Run these from the cloned directory. Open Docker Desktop first.

```bash
./start.sh
```

Keep that Terminal open. Visit [GameVault](http://127.0.0.1:5077). In a second Terminal run

```bash
cd ~/Projects/GameVault
./demo.sh
```

Copy the single-use code into **Sign in** within five minutes. The default is **Lara** (Oracle username `alexgamer`). This is the Mac equivalent of DemoCode.cmd. A fresh code is required after sign-out or a server restart. Anyone with the same local OS account can issue a demo code. The seed password fields contain placeholders.

For a second player, run `./demo.sh gamer10` and sign in using a separate browser profile. Search for the actual username in Friends. Refresh the page in the other session to see requests. A rejected pair stays closed under the existing unique index. Canceling a pending request allows a new one. Payments are simulated. Normal purchases, top-ups, reviews and friendships commit to the **Mac volume**.

## 4. Rehearse and stop

Check the original fixtures **before** making manual purchases or changing friendships. For optional browser tests install Google Chrome and run

```bash
.venv/bin/python -m pip install -r backend/requirements-test.txt
./test.sh
```

This reruns SQL verification and the restricted API and Chrome tests. The test harness uses a temporary local port, rolls back its transaction and compares the six views in a fresh session. Sequence values can advance. Screenshots and results are written under ignored `backend/evidence/`. Avoid simultaneous manual writes. Later committed demo changes can invalidate fixture counts without indicating a software defect.

For the presentation, browse the store, open the profile, show the library and orders, then demonstrate a free game, review and friend request. After setup the server and artwork work locally. Rehearse offline once with Docker Desktop already installed.

Stop Flask with **Control+C**. Then run

```bash
docker stop -t 120 gamevault-oracle
```

The volume keeps the data. Next time open Docker Desktop and run `./start.sh` only. No install scripts run at startup.

## 5. Database and project layout

| Path | Purpose |
| --- | --- |
| model/GameVault.dmd | Open in Oracle SQL Developer Data Modeler with its GameVault directory and glossary alongside. This is the Milestone 3 design. Later enforcement and audit additions are in SQL. |
| sql/01_ddl.sql | Twelve original tables, constraints, sequences and initial triggers |
| sql/02_data.sql | Original course fixtures |
| sql/03_dml_tcl.sql | Transaction examples on the original schema |
| sql/04_queries.sql | Fifteen business queries |
| sql/05_programming.sql | All six views, procedures, audit, history, friendship and rule-enforcement triggers |
| sql/06_security.sql | Administrator setup for manual installation and owner grants; automated setup uses only the owner-grants section |
| sql/07_tests.sql | Owner and restricted regression checks plus the friendship test |
| scripts/oracle.py | Docker lifecycle, administrator provisioning, ordered SQL execution and validation |
| backend/ | Flask source, local artwork, CSS, HTML, JavaScript, tests and Windows launchers |
| docs/Fix_register.md | Original rule decisions and Phase 6B test context |
| model/data_dictionary.md | Column and relationship reference for the final schema |
| report.pdf | Final Milestones 1–5 report |

Run the SQL in numeric order on **empty** project accounts only. For automated installation, the administrator must provision the role and accounts first; the setup helper handles this automatically. For manual installation, provision the owner GAMEVAULT before 01, run 01–05 as GAMEVAULT, then start 06 as an administrator in FREEPDB1. Its PASSWORD command prompts for the application password and the CONNECT command prompts for the owner's password. Run 07 separately as GAMEVAULT and GAMEVAULT_APP. Do not run the manual security block after automated setup. The original data loads before the later transaction guards because it already contains completed orders and accepted friendships. Avoid regenerating 01 from the model over an installed database.

## Troubleshooting

- **Docker unavailable** — launch Docker Desktop and wait for `docker info` to work. Check `docker ps -a` and `docker exec gamevault-oracle healthcheck.sh`.
- **Port conflict** — inspect `lsof -nP -iTCP:1521 -sTCP:LISTEN` and repeat for 5077. Close only a known conflicting service.
- **Startup timed out** — if the container is healthy and provisioning has not begun, run `.venv/bin/python scripts/oracle.py resume`. The installer refuses existing project users. After a partial SQL installation, retain the volume and diagnose the failing script. Use a separate fresh Docker environment for another clean build. Do not rerun the seed on populated tables.
- **Missing virtual environment** — recreate it with `python3 -m venv .venv` and `.venv/bin/python -m pip install -r backend/requirements.txt`. This does not touch Oracle.
- **Check reachability** — `curl -fsS http://127.0.0.1:5077/api/state` should return the public catalog. A fresh install has 23 active games. Use 127.0.0.1 consistently in the browser.
- **No local credentials** — the configuration directory belongs to this Mac installation. A Git clone alone cannot open another installation's volume. Do not copy Windows credential XML or share secret files.
