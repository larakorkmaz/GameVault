# GameVault data dictionary

Team 13 · Final database schema

The saved Data Modeler project and its diagrams represent the original 12-table logical/relational design. This dictionary also includes the audit table and enforcement changes installed by `sql/05_programming.sql`. Types and nullability follow `01_ddl.sql` and `05_programming.sql`. PK = primary key; FK = foreign key. Sequence/trigger-generated IDs have no column default.

## USR

Registered account; common identity for both overlapping subtypes.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `User_ID` | `INTEGER` | `No` | — | `PK` |
| `Username` | `VARCHAR2(50)` | `No` | — | — |
| `Email` | `VARCHAR2(255)` | `No` | — | — |
| `Password_Hash` | `VARCHAR2(255)` | `No` | — | — |
| `Created_At` | `TIMESTAMP` | `No` | `SYSTIMESTAMP` | — |

Alternate unique keys: Username, Email. Password_Hash in course fixtures is placeholder data; demo authentication is separate.

## PLAYER

Player profile; shared identity and wallet balance.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `User_ID` | `INTEGER` | `No` | — | `PK; FK → USR.User_ID` |
| `Wallet_Balance` | `NUMBER(10,2)` | `No` | `0` | — |

Wallet_Balance cannot be negative; wallet balance changes must follow the payment ledger.

## PUBLISHER

Publisher profile; shared identity and company details.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `User_ID` | `INTEGER` | `No` | — | `PK; FK → USR.User_ID` |
| `Publisher_Name` | `VARCHAR2(100)` | `No` | — | — |
| `Description` | `VARCHAR2(1000)` | `Yes` | — | — |
| `Website` | `VARCHAR2(255)` | `Yes` | — | — |

User_ID is both a PK and FK; the same USR may also be a PLAYER.

## GAME

Catalogue title, current price, publisher and availability.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Game_ID` | `INTEGER` | `No` | — | `PK` |
| `Title` | `VARCHAR2(150)` | `No` | — | — |
| `Description` | `VARCHAR2(4000)` | `No` | — | — |
| `Release_Date` | `DATE` | `No` | — | — |
| `Price` | `NUMBER(10,2)` | `No` | — | — |
| `Is_Active` | `CHAR(1)` | `No` | — | — |
| `Created_At` | `TIMESTAMP` | `No` | `SYSTIMESTAMP` | — |
| `Publisher_ID` | `INTEGER` | `No` | — | `FK → PUBLISHER.User_ID` |

Price ≥ 0; Is_Active in Y/N. Last category link cannot be deleted by normal DML. First link must still be assigned to a newly inserted game.

## CATEGORY

Reusable game genre.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Category_ID` | `INTEGER` | `No` | — | `PK` |
| `Category_Name` | `VARCHAR2(100)` | `No` | — | — |

Category_Name is unique.

## GAME_CATEGORY

Intersection between GAME and CATEGORY; each combination is unique.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Game_ID` | `INTEGER` | `No` | — | `PK; FK → GAME.Game_ID` |
| `Category_ID` | `INTEGER` | `No` | — | `PK; FK → CATEGORY.Category_ID` |

Composite PK (Game_ID, Category_ID). Identifying parent links are nontransferable.

## ORDERS

Purchase header; one player, total and workflow status.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Order_ID` | `INTEGER` | `No` | — | `PK` |
| `Order_Date` | `TIMESTAMP` | `No` | `SYSTIMESTAMP` | — |
| `Total_Amount` | `NUMBER(10,2)` | `No` | — | — |
| `Order_Status` | `VARCHAR2(20)` | `No` | `'Pending'` | — |
| `Player_ID` | `INTEGER` | `No` | — | `FK → PLAYER.User_ID` |

Statuses: Pending, Completed, Cancelled. Total ≥ 0. Buyer is nontransferable. A pending order may temporarily have no items; completion requires valid items and matching totals.

## ORDER_ITEM

Game and quoted purchase price on an order.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Item_ID` | `INTEGER` | `No` | — | `PK` |
| `Unit_Price` | `NUMBER(10,2)` | `No` | — | — |
| `Order_ID` | `INTEGER` | `No` | — | `PK; FK → ORDERS.Order_ID` |
| `Game_ID` | `INTEGER` | `No` | — | `FK → GAME.Game_ID` |

Composite PK (Item_ID, Order_ID); unique (Order_ID, Game_ID). Unit_Price ≥ 0; item movement and finalized changes are guarded.

## PAYMENT

Order payment attempts or player wallet top-ups; exactly one target per attempt.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Payment_ID` | `INTEGER` | `No` | — | `PK` |
| `Amount` | `NUMBER(10,2)` | `No` | — | — |
| `Payment_Date` | `TIMESTAMP` | `No` | `SYSTIMESTAMP` | — |
| `Payment_Method` | `VARCHAR2(20)` | `No` | — | — |
| `Payment_Status` | `VARCHAR2(20)` | `No` | `'Pending'` | — |
| `Order_ID` | `INTEGER` | `Yes` | — | `FK → ORDERS.Order_ID` |
| `Player_ID` | `INTEGER` | `Yes` | — | `FK → PLAYER.User_ID` |

Methods Card/Wallet; statuses Pending/Completed/Failed; Amount ≥ 0; XOR between Order_ID and Player_ID. At most one completed payment per order. Failed attempts are retained; free orders have no payment.

## REVIEW

One editable positive/negative review per player and game.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Review_ID` | `INTEGER` | `No` | — | `PK` |
| `Rating` | `CHAR(1)` | `No` | — | — |
| `Comment_Text` | `VARCHAR2(2000)` | `No` | — | — |
| `Created_At` | `TIMESTAMP` | `No` | `SYSTIMESTAMP` | — |
| `Updated_At` | `TIMESTAMP` | `Yes` | — | — |
| `Player_ID` | `INTEGER` | `No` | — | `FK → PLAYER.User_ID` |
| `Game_ID` | `INTEGER` | `No` | — | `FK → GAME.Game_ID` |

Unique (Player_ID, Game_ID). Rating P/N; ownership required for insertion/update.

## FRIENDSHIP

Directed friend request with sender, receiver, status and dates.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Friendship_ID` | `INTEGER` | `No` | — | `PK` |
| `Status` | `VARCHAR2(20)` | `No` | `'Pending'` | — |
| `Request_Date` | `TIMESTAMP` | `No` | `LOCALTIMESTAMP` | — |
| `Accepted_Date` | `TIMESTAMP` | `Yes` | — | — |
| `Sender_ID` | `INTEGER` | `No` | — | `FK → PLAYER.User_ID` |
| `Receiver_ID` | `INTEGER` | `No` | — | `FK → PLAYER.User_ID` |

Sender and receiver differ. Status Pending/Accepted/Rejected. Directional unique constraint and unordered pair unique index prevent duplicates. Accepted_Date follows status and Request_Date.

## PRICE_HISTORY

Recorded new game price and effective date.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `Price_History_ID` | `INTEGER` | `No` | — | `PK` |
| `Price` | `NUMBER(10,2)` | `No` | — | — |
| `Valid_From` | `TIMESTAMP` | `No` | `SYSTIMESTAMP` | — |
| `Game_ID` | `INTEGER` | `No` | — | `FK → GAME.Game_ID` |

Price ≥ 0. Automatically records new prices when GAME.Price changes.

## GAME_PRICE_AUDIT

Audit record for a price change; added in Milestone 5.

| Column | Oracle data type | Nullable | Default | Key/reference |
|---|---|---|---|---|
| `audit_id` | `INTEGER` | `No` | — | `PK` |
| `game_id` | `INTEGER` | `No` | — | `FK → GAME.Game_ID` |
| `old_price` | `NUMBER(10,2)` | `No` | — | — |
| `new_price` | `NUMBER(10,2)` | `No` | — | — |
| `database_username` | `VARCHAR2(128 BYTE)` | `No` | — | — |
| `changed_at` | `TIMESTAMP(6) WITH TIME ZONE` | `No` | — | — |

Audit ID from GAME_PRICE_AUDIT_SEQ; audit trigger records old/new prices, database session username and SYSTIMESTAMP. Not included in the original 12-table model.

## Database programming and access

- Views: V_GAME_STORE, V_PLAYER_LIBRARY, V_ORDER_HISTORY, V_GAME_REVIEWS, V_PLAYER_WALLET, V_FRIENDSHIPS.
- Procedures: PR_PURCHASE_GAME, PR_TOP_UP_WALLET, PR_SUBMIT_REVIEW, PR_SEND_FRIEND_REQUEST, PR_MANAGE_FRIENDSHIP.
- GAMEVAULT_APP_ROLE has SELECT on these six views and EXECUTE on these five procedures. GAMEVAULT_APP cannot directly read or modify owner tables.
- See `sql/05_programming.sql` for triggers, audit and indexes; `sql/06_security.sql` for permissions; `docs/Fix_register.md` for the procedural rule limits and decisions.
