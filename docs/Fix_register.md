# GameVault | Phase 6B | Review of the 20 failed cases

The references use Team 13's Milestone 3 business rules, with the Milestone 4 consistency checks for totals, unordered friendship pairs and dates. Every case below failed in Phase 6 and passed on the original, unchanged rerun against the upgraded schema. Numbers are Oracle error codes unless a count is specified.

| Case | Rule | Original problem and decision | Live result |
|---|---|---|---|
| A15 | BR5 | Deleting the last link left a categoryless game. Lock the parent and count links after the entire DELETE, including multi-row deletes. Add a replacement before removing the original. | 20101 |
| B04 | BR7 | An empty header could start completed. Permit pending assembly but require items when posting. | 20110 |
| B09 | BR7 | A header total could diverge from its items. Check edits against the sum and freeze the quoted total once an attempt exists. Order 5 already had an attempt. | 20121 |
| B12 | BR12 | The original FKNTM_ORDERS protected the buyer ID but an item could move between orders. Make the item parent immutable. | 20105 |
| C17 | BR8 | Adding an item to a completed order could give the same game twice. Freeze final items. A separate checkout check groups by player and game after locking the buyer, including newly assembled duplicate orders. | 20106 |
| C18 | BR10 | Rewriting a Card attempt as a successful Wallet debit bypassed funding. Freeze method and amount. A fresh direct Wallet attempt must pass the atomic balance check too. | 20116 |
| D12 | BR19 | A failed payment could be deleted. Preserve attempts and allow only Pending outcomes to be resolved. | 20115 |
| D13 | BR9 | A second successful charge was possible. A conditional unique index permits only one successful payment per order without limiting retries or independent top-ups. | 00001 |
| D14 | BR13 | A free order could be charged. Reject payment rows on zero-total orders. | 20117 |
| E01 | BR19 | A cancelled order could be completed despite failed payment. Freeze final orders. A pending paid order separately requires exactly one full success. | 20108 |
| E04 | BR19 | A posted amount could be reduced. Preserve terminal payment rows, and compare new charges to the locked order total. | 20116 |
| E06 | BR19 | A wallet could be credited by hand. Compare its value to successful top-ups minus successful Wallet purchases. | 20114 |
| E07 | BR13 | A paid item could be appended to a closed free order. Freeze final orders, verify catalog prices when adding items and repeat that check at completion. | 20106 |
| E08 | BR13 | A forged zero order incorrectly unlocked a title. The library requires the item sum to equal the header, and a free item must have zero price and no payment. | 0 entries |
| E09 | BR15 | The same invalid ownership allowed reviews. Reuse the corrected library in the existing procedure and ownership trigger. | 20021 |
| G06 | BR18 | The existing directional unique constraint missed reversed pairs. Index the lower and higher IDs together, preserving the actual sender. | 00001 |
| G08 | BR18 | A row could start accepted. Require Pending on insertion, then accept or reject an existing request. A supplemental test uses valid dates to isolate this check. | 20102 |
| G09 | BR18 | Acceptance could lack a date. An accepted row requires a timestamp. | 02290 |
| G10 | BR18 | Acceptance could precede the request. Require acceptance at or after the request. The default now uses LOCALTIMESTAMP, matching immediate acceptance on this Oracle installation. | 02290 |
| G11 | BR18 | Pending rows could have acceptance dates. Require NULL for both Pending and Rejected. | 02290 |

## Controls and boundaries

**Database.** [Enforcement SQL](sql/06b_rules.sql) adds seven triggers, two unique indexes, one friendship check and a request-time default. The existing nontransferable foreign keys, ID triggers, review trigger and both price triggers remain. Order validation reads items, games and payments. The duplicate scan reads ORDERS only after the statement. Category deletion and payment posting collect affected IDs in compound triggers, so a row trigger never queries its mutating table. The simulation records superseded pending payment attempts as Failed because the schema has no separate void status. Pending orders can be cancelled. Final orders and posted payments are historical.

**Procedures.** [Purchase, top-up and review](sql/06a_procedures.sql) retain their parameters, player locks, input checks and error handling. For a paid checkout, create a pending header, add items, set the exact total before any attempts and post a full successful payment. Posting completes the order automatically. Free checkout instead updates the header to Completed without a payment. Successful payments adjust the wallet in the same transaction, summed per player for batches. The procedures no longer apply a second debit or credit. No internal commits. A stale price requires refreshing the cart or starting a new one after an attempt.

**Limits.** A pending cart may be empty or have an interim total. A new game can exist before its first category is assigned. The deletion guard prevents losing the last link but cannot require that first link at transaction commit. The library uses historical item prices, not today's catalog price. The ledger assumes a zero opening balance and no refund subsystem. Card approval is simulated. A trusted owner can post a successful top-up or act for a player. DDL privileges can disable enforcement or truncate tables. Ordinary application users have no such rights. Who is entitled to accept a request, authenticate a player or authorize funding is an application responsibility. The duplicate check scans completed purchases, suitable for this course dataset. Concurrent multi-order workflows should lock consistently and retry deadlocks. No backend or new security privileges were added.
