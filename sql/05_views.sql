-- GameVault | Team 13 | Milestone 5, Phase 1
-- Run as GAMEVAULT. These views read the existing Milestone 3 tables.

-- 1. Show only games currently available in the store.
CREATE OR REPLACE VIEW v_game_store AS
SELECT g.game_id, g.title, g.description, g.price, g.release_date,
       g.publisher_id, p.publisher_name,
       p.description AS publisher_description, p.website
FROM game g
JOIN publisher p ON p.user_id = g.publisher_id
WHERE g.is_active = 'Y';

-- 2. A free order needs no payment. For paid orders, check for a
-- successful payment of the full amount without counting retries twice.
CREATE OR REPLACE VIEW v_player_library AS
SELECT DISTINCT o.player_id, u.username, g.game_id, g.title
FROM orders o
JOIN usr u ON u.user_id = o.player_id
JOIN order_item i ON i.order_id = o.order_id
JOIN game g ON g.game_id = i.game_id
WHERE o.order_status = 'Completed'
  AND g.is_active = 'Y'
  AND o.total_amount = (SELECT SUM(x.unit_price) FROM order_item x
                        WHERE x.order_id = o.order_id)
  AND ((o.total_amount = 0 AND i.unit_price = 0 AND NOT EXISTS (
          SELECT 1 FROM payment p WHERE p.order_id = o.order_id))
       OR (o.total_amount > 0 AND EXISTS (
      SELECT 1
      FROM payment p
      WHERE p.order_id = o.order_id
        AND p.payment_status = 'Completed'
        AND p.amount = o.total_amount
  )));

-- 3. Keep one row per order, including pending and cancelled orders.
CREATE OR REPLACE VIEW v_order_history AS
SELECT o.order_id, o.player_id, u.username, o.order_date,
       o.total_amount, o.order_status
FROM orders o
JOIN usr u ON u.user_id = o.player_id;

-- 4. Keep the original P/N rating, comment and review dates.
CREATE OR REPLACE VIEW v_game_reviews AS
SELECT r.review_id, r.game_id, g.title, r.player_id, u.username,
       r.rating, r.comment_text, r.created_at, r.updated_at
FROM review r
JOIN game g ON g.game_id = r.game_id
JOIN usr u ON u.user_id = r.player_id;

CREATE VIEW v_player_wallet AS
SELECT p.user_id AS player_id, u.username, p.wallet_balance
FROM player p JOIN usr u ON u.user_id = p.user_id;
