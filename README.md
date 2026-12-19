# GameVault — Team 13

A digital game store built with Python, Flask and Oracle Database for Database Design and Management. Includes game purchases, wallet top-ups, reviews, a personal library and friendships. Card payments are simulated.

## Run on Mac

Install Docker Desktop, Git and Python 3.11+. Open Docker Desktop, then run:

```bash
git clone https://github.com/larakorkmaz/GameVault.git
cd GameVault
./setup.sh
./start.sh
```

Run setup **only once** on a fresh installation. Open http://127.0.0.1:5077. In another terminal inside GameVault run `./demo.sh` to generate Lara's one-time sign-in code.

For later sessions, just run `./start.sh`. See [installation and troubleshooting](docs/INSTALLATION.md) for details and [backend instructions](backend/README.md) for Windows.

## Project files

| Folder / file | Contents |
|---|---|
| [model/](model/) | Oracle Data Modeler project, [logical ERD](model/logical_erd.png), [relational model](model/relational_model.png), [data dictionary](model/data_dictionary.md) |
| [sql/](sql/) | Seven ordered scripts: schema, data, DML/TCL, queries, programming, security and tests |
| [backend/](backend/) | Flask source, UI, dependencies and README |
| [report.pdf](report.pdf) | Final Milestones 1–5 report |

The model shows the original 12 tables. The final SQL adds auditing and rule enforcement. The recorded final database has 13 tables, 6 views, 5 procedures and 21 triggers; 137 updated database tests passed. No credentials are included.

Run SQL on an empty schema only. The application uses GAMEVAULT_APP, not the owner account.
