-- Q01. Which active games cost between 10 and 25, and who publishes them?
SELECT g.title || ' by ' || p.publisher_name AS listing, g.price
FROM game g JOIN publisher p ON p.user_id = g.publisher_id
WHERE g.is_active = 'Y' AND g.price BETWEEN 10 AND 25
ORDER BY g.price, g.title;

-- Q02. Which publishers offer active action or adventure games?
SELECT DISTINCT p.publisher_name
FROM publisher p JOIN game g ON p.user_id = g.publisher_id
JOIN game_category gc ON gc.game_id = g.game_id
JOIN category c ON c.category_id = gc.category_id
WHERE c.category_name IN ('Action', 'Adventure') AND g.is_active = 'Y'
ORDER BY p.publisher_name;

-- Q03. Which active titles match a search for the word Island?
SELECT title, price, TO_CHAR(release_date, 'YYYY-MM-DD') AS released
FROM game
WHERE UPPER(title) LIKE '%ISLAND%' AND is_active = 'Y'
ORDER BY title;

-- Q04. Who added funds successfully and what is their current balance?
SELECT u.username, SUM(p.amount) AS credited, a.wallet_balance
FROM payment p JOIN player a ON a.user_id = p.player_id
JOIN usr u ON u.user_id = a.user_id
WHERE p.order_id IS NULL AND p.payment_status = 'Completed'
GROUP BY u.username, a.wallet_balance
ORDER BY credited DESC, u.username;

-- Q05. Who are the five highest spending players on completed orders?
SELECT u.username, SUM(o.total_amount) AS spent
FROM orders o JOIN usr u ON u.user_id = o.player_id
WHERE o.order_status = 'Completed'
GROUP BY u.username
ORDER BY spent DESC, u.username
FETCH FIRST 5 ROWS ONLY;

-- Q06. Which games have been acquired more than once?
SELECT g.title, COUNT(DISTINCT o.player_id) AS owners, SUM(i.unit_price) AS revenue
FROM game g JOIN order_item i ON g.game_id = i.game_id
JOIN orders o ON o.order_id = i.order_id
WHERE o.order_status = 'Completed'
GROUP BY g.title
HAVING COUNT(DISTINCT o.player_id) > 1
ORDER BY owners DESC, g.title;

-- Q07. Which active games have no reviews yet?
SELECT g.title, g.price
FROM game g LEFT JOIN review r ON r.game_id = g.game_id
WHERE r.review_id IS NULL AND g.is_active = 'Y'
ORDER BY g.title;

-- Q08. Which players are friends, and who initiated each request?
SELECT a.username AS sender, b.username AS receiver,
       TO_CHAR(f.accepted_date, 'YYYY-MM-DD HH24:MI') AS accepted
FROM usr a JOIN friendship f ON f.sender_id = a.user_id
JOIN usr b ON b.user_id = f.receiver_id
WHERE f.status = 'Accepted'
ORDER BY sender, receiver;

-- Q09. How many active games fall into each price band?
WITH bands AS (
    SELECT 'Free' AS tier, 0 AS low_price, 0.01 AS high_price FROM dual
    UNION ALL SELECT 'Budget', 0.01, 20 FROM dual
    UNION ALL SELECT 'Standard', 20, 40 FROM dual
    UNION ALL SELECT 'Premium', 40, 100000000 FROM dual
)
SELECT b.tier, COUNT(g.game_id) AS games
FROM bands b LEFT JOIN game g
  ON g.price >= b.low_price AND g.price < b.high_price AND g.is_active = 'Y'
GROUP BY b.tier, b.low_price
ORDER BY b.low_price;

-- Q10. Which active games cost more than the average active game?
SELECT title, price
FROM game
WHERE is_active = 'Y'
  AND price > (SELECT AVG(price) FROM game WHERE is_active = 'Y')
ORDER BY price DESC, title;

-- Q11. What can alexgamer play now, including any free acquisitions?
SELECT g.title, i.unit_price AS paid
FROM usr u JOIN orders o ON o.player_id = u.user_id
JOIN order_item i ON i.order_id = o.order_id
JOIN game g ON g.game_id = i.game_id
WHERE u.username = 'alexgamer' AND o.order_status = 'Completed' AND g.is_active = 'Y'
  AND (o.total_amount = 0 OR EXISTS (
      SELECT 1 FROM payment p WHERE p.order_id = o.order_id
        AND p.payment_status = 'Completed' AND p.amount = o.total_amount))
ORDER BY g.title;

-- Q12. How much money is associated with each order payment outcome?
SELECT o.order_status, p.payment_status, COUNT(*) AS attempts, SUM(p.amount) AS amount
FROM orders o JOIN payment p ON p.order_id = o.order_id
GROUP BY o.order_status, p.payment_status
ORDER BY o.order_status;

-- Q13. Which games have received negative feedback?
SELECT g.title, u.username, SUBSTR(r.comment_text, 1, 70) AS feedback
FROM review r JOIN game g ON g.game_id = r.game_id
JOIN usr u ON u.user_id = r.player_id
WHERE r.rating = 'N'
ORDER BY g.title;

-- Q14. Which active games have dropped by at least 10 from their highest price?
SELECT g.title, MAX(h.price) AS peak, g.price AS current_price, MAX(h.price) - g.price AS saving
FROM game g JOIN price_history h ON h.game_id = g.game_id
WHERE g.is_active = 'Y'
GROUP BY g.title, g.price
HAVING MAX(h.price) - g.price >= 10
ORDER BY saving DESC, g.title;

-- Q15. Which completed orders contained multiple games and how do their totals compare?
SELECT o.order_id, COUNT(*) AS games, SUM(i.unit_price) AS item_total, o.total_amount
FROM orders o JOIN order_item i ON i.order_id = o.order_id
WHERE o.order_status = 'Completed'
GROUP BY o.order_id, o.total_amount
HAVING COUNT(*) > 1
ORDER BY o.order_id;
