-- Run once on an empty schema after 01_ddl.sql.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
-- GameVault Database Project
-- Milestone 4: Sample Data
-- Team 13

-- 1. USR Table

INSERT INTO USR (Username, Email, Password_Hash, Created_At)
VALUES ('alexgamer', 'alex@example.com', 'demo_hash_01', LOCALTIMESTAMP - INTERVAL '7' DAY);

INSERT INTO USR (Username, Email, Password_Hash, Created_At)
SELECT
    'gamer' || LEVEL,
    'gamer' || LEVEL || '@example.com',
    'demo_hash_' || LEVEL, LOCALTIMESTAMP - INTERVAL '7' DAY
FROM DUAL
CONNECT BY LEVEL <= 29;

-- 2. PLAYER Table

INSERT INTO PLAYER (User_ID, Wallet_Balance)
SELECT User_ID, 0
FROM USR
WHERE Username <> 'gamer25'
AND Username NOT IN ('gamer26', 'gamer27', 'gamer28', 'gamer29');

-- 3. PUBLISHER Table

INSERT INTO PUBLISHER (User_ID, Publisher_Name)
SELECT User_ID, Username || ' Studios'
FROM USR
WHERE Username IN (
    'gamer20', 'gamer21', 'gamer22',
    'gamer23', 'gamer24', 'gamer25',
    'gamer26', 'gamer27', 'gamer28',
    'gamer29'
);



-- 4. CATEGORY Table

INSERT INTO CATEGORY (Category_Name) VALUES ('Action');
INSERT INTO CATEGORY (Category_Name) VALUES ('Adventure');
INSERT INTO CATEGORY (Category_Name) VALUES ('Simulation');
INSERT INTO CATEGORY (Category_Name) VALUES ('Strategy');
INSERT INTO CATEGORY (Category_Name) VALUES ('RPG');
INSERT INTO CATEGORY (Category_Name) VALUES ('Horror');
INSERT INTO CATEGORY (Category_Name) VALUES ('Sports');
INSERT INTO CATEGORY (Category_Name) VALUES ('Racing');
INSERT INTO CATEGORY (Category_Name) VALUES ('Puzzle');
INSERT INTO CATEGORY (Category_Name) VALUES ('Survival');

-- 5. GAME Table

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Shadow Valley', 'Open world adventure game', DATE '2024-03-15', 29.99, 'Y', 21);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Speed Legends', 'Competitive racing game', DATE '2025-06-10', 19.99, 'Y', 22);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Farm Life', 'Relaxing farming simulation', DATE '2023-08-20', 14.99, 'Y', 23);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Battle Arena', 'Free multiplayer action game', DATE '2025-01-12', 0, 'Y', 24);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Dark Echo', 'Psychological horror game', DATE '2024-10-31', 24.99, 'Y', 25);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Kingdom Wars', 'Medieval strategy game', DATE '2024-02-15', 39.99, 'Y', 26);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Ocean Explorer', 'Underwater exploration game', DATE '2025-04-12', 19.99, 'Y', 27);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Pixel World', 'Sandbox adventure game', DATE '2023-07-20', 9.99, 'Y', 28);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Football Stars', 'Football simulation game', DATE '2025-09-10', 49.99, 'Y', 29);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Lost Island', 'Island survival game', DATE '2024-05-18', 24.99, 'Y', 30);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Mystic Forest', 'Fantasy role playing game', DATE '2023-11-15', 34.99, 'Y', 21);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('City Builder', 'City management simulation', DATE '2024-08-22', 29.99, 'Y', 22);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Puzzle Master', 'Free puzzle game', DATE '2025-02-14', 0, 'Y', 23);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Night Escape', 'Horror escape room game', DATE '2024-12-05', 12.99, 'Y', 24);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Space Frontier', 'Space exploration game', DATE '2025-07-19', 59.99, 'Y', 25);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Dragon Questlands', 'Fantasy adventure RPG', DATE '2023-04-10', 44.99, 'Y', 26);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Street Racing', 'Urban racing game', DATE '2024-06-25', 15.99, 'Y', 27);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Zombie Survival', 'Multiplayer survival game', DATE '2025-10-20', 19.99, 'Y', 28);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Chess Online', 'Free strategy board game', DATE '2023-01-10', 0, 'Y', 29);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Coffee Shop', 'Coffee shop management game', DATE '2025-03-08', 14.99, 'Y', 30);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Frozen Lands', 'Winter survival adventure', DATE '2024-01-25', 29.99, 'Y', 21);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Basketball Heroes', 'Basketball sports game', DATE '2025-08-12', 39.99, 'Y', 22);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Ancient Secrets', 'Historical puzzle adventure', DATE '2023-09-15', 9.99, 'Y', 23);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Retro Fighters', 'Classic fighting game', DATE '2022-05-10', 4.99, 'N', 24);

INSERT INTO GAME (Title, Description, Release_Date, Price, Is_Active, Publisher_ID)
VALUES ('Desert Storm', 'Military action game', DATE '2022-11-18', 19.99, 'N', 25);

-- 6. GAME_CATEGORY Table

INSERT INTO GAME_CATEGORY (Game_ID, Category_ID)
SELECT G.Game_ID, C.Category_ID
FROM GAME G, CATEGORY C
WHERE
    (G.Title = 'Shadow Valley' AND C.Category_Name IN ('Action', 'Adventure'))
 OR (G.Title = 'Speed Legends' AND C.Category_Name = 'Racing')
 OR (G.Title = 'Farm Life' AND C.Category_Name = 'Simulation')
 OR (G.Title = 'Battle Arena' AND C.Category_Name IN ('Action', 'Strategy'))
 OR (G.Title = 'Dark Echo' AND C.Category_Name = 'Horror')
 OR (G.Title = 'Kingdom Wars' AND C.Category_Name IN ('Strategy', 'Action'))
 OR (G.Title = 'Ocean Explorer' AND C.Category_Name IN ('Adventure', 'Simulation'))
 OR (G.Title = 'Pixel World' AND C.Category_Name IN ('Adventure', 'Simulation'))
 OR (G.Title = 'Football Stars' AND C.Category_Name IN ('Sports', 'Simulation'))
 OR (G.Title = 'Lost Island' AND C.Category_Name IN ('Adventure', 'Survival'))
 OR (G.Title = 'Mystic Forest' AND C.Category_Name IN ('RPG', 'Adventure'))
 OR (G.Title = 'City Builder' AND C.Category_Name IN ('Simulation', 'Strategy'))
 OR (G.Title = 'Puzzle Master' AND C.Category_Name = 'Puzzle')
 OR (G.Title = 'Night Escape' AND C.Category_Name IN ('Horror', 'Puzzle'))
 OR (G.Title = 'Space Frontier' AND C.Category_Name IN ('Adventure', 'Simulation'))
 OR (G.Title = 'Dragon Questlands' AND C.Category_Name IN ('RPG', 'Adventure'))
 OR (G.Title = 'Street Racing' AND C.Category_Name = 'Racing')
 OR (G.Title = 'Zombie Survival' AND C.Category_Name IN ('Horror', 'Survival'))
 OR (G.Title = 'Chess Online' AND C.Category_Name = 'Strategy')
 OR (G.Title = 'Coffee Shop' AND C.Category_Name = 'Simulation')
 OR (G.Title = 'Frozen Lands' AND C.Category_Name IN ('Survival', 'Adventure'))
 OR (G.Title = 'Basketball Heroes' AND C.Category_Name = 'Sports')
 OR (G.Title = 'Ancient Secrets' AND C.Category_Name IN ('Puzzle', 'Adventure'))
 OR (G.Title = 'Retro Fighters' AND C.Category_Name = 'Action')
 OR (G.Title = 'Desert Storm' AND C.Category_Name = 'Action');

-- 7. ORDERS Table

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (29.99, 'Completed', 1);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (19.99, 'Completed', 2);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (14.99, 'Completed', 3);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (0, 'Completed', 4);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (24.99, 'Pending', 5);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (39.99, 'Cancelled', 6);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (19.99, 'Completed', 7);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (9.99, 'Completed', 8);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (49.99, 'Completed', 9);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (24.99, 'Completed', 10);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (34.99, 'Completed', 11);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (29.99, 'Pending', 12);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (0, 'Completed', 13);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (12.99, 'Completed', 14);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (59.99, 'Cancelled', 15);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (44.99, 'Completed', 16);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (15.99, 'Completed', 17);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (19.99, 'Completed', 18);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (0, 'Completed', 19);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (14.99, 'Completed', 20);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (29.99, 'Completed', 21);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (39.99, 'Pending', 22);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (9.99, 'Completed', 23);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (4.99, 'Completed', 24);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (19.99, 'Completed', 25);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (49.98, 'Completed', 1);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (39.98, 'Completed', 2);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (34.98, 'Completed', 3);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (54.98, 'Pending', 4);

INSERT INTO ORDERS (Total_Amount, Order_Status, Player_ID)
VALUES (0, 'Completed', 5);

-- 8. ORDER_ITEM Table

INSERT INTO ORDER_ITEM (Order_ID, Game_ID, Unit_Price)
SELECT O.Order_ID, G.Game_ID, G.Price
FROM ORDERS O, GAME G
WHERE
    (O.Order_ID = 1 AND G.Title = 'Shadow Valley')
 OR (O.Order_ID = 2 AND G.Title = 'Speed Legends')
 OR (O.Order_ID = 3 AND G.Title = 'Farm Life')
 OR (O.Order_ID = 4 AND G.Title = 'Battle Arena')
 OR (O.Order_ID = 5 AND G.Title = 'Dark Echo')
 OR (O.Order_ID = 6 AND G.Title = 'Kingdom Wars')
 OR (O.Order_ID = 7 AND G.Title = 'Ocean Explorer')
 OR (O.Order_ID = 8 AND G.Title = 'Pixel World')
 OR (O.Order_ID = 9 AND G.Title = 'Football Stars')
 OR (O.Order_ID = 10 AND G.Title = 'Lost Island')
 OR (O.Order_ID = 11 AND G.Title = 'Mystic Forest')
 OR (O.Order_ID = 12 AND G.Title = 'City Builder')
 OR (O.Order_ID = 13 AND G.Title = 'Puzzle Master')
 OR (O.Order_ID = 14 AND G.Title = 'Night Escape')
 OR (O.Order_ID = 15 AND G.Title = 'Space Frontier')
 OR (O.Order_ID = 16 AND G.Title = 'Dragon Questlands')
 OR (O.Order_ID = 17 AND G.Title = 'Street Racing')
 OR (O.Order_ID = 18 AND G.Title = 'Zombie Survival')
 OR (O.Order_ID = 19 AND G.Title = 'Chess Online')
 OR (O.Order_ID = 20 AND G.Title = 'Coffee Shop')
 OR (O.Order_ID = 21 AND G.Title = 'Frozen Lands')
 OR (O.Order_ID = 22 AND G.Title = 'Basketball Heroes')
 OR (O.Order_ID = 23 AND G.Title = 'Ancient Secrets')
 OR (O.Order_ID = 24 AND G.Title = 'Retro Fighters')
 OR (O.Order_ID = 25 AND G.Title = 'Desert Storm')
 OR (O.Order_ID = 26 AND G.Title IN ('City Builder', 'Ocean Explorer'))
 OR (O.Order_ID = 27 AND G.Title IN ('Ocean Explorer', 'Zombie Survival'))
 OR (O.Order_ID = 28 AND G.Title IN ('Coffee Shop', 'Zombie Survival'))
 OR (O.Order_ID = 29 AND G.Title IN ('Dragon Questlands', 'Pixel World'))
 OR (O.Order_ID = 30 AND G.Title = 'Puzzle Master');

-- 9. PAYMENT Table

INSERT INTO PAYMENT
    (Amount, Payment_Method, Payment_Status, Order_ID)
SELECT
    Total_Amount,
    'Card',
    CASE
        WHEN Order_Status = 'Completed' THEN 'Completed'
        WHEN Order_Status = 'Pending' THEN 'Pending'
        WHEN Order_Status = 'Cancelled' THEN 'Failed'
    END,
    Order_ID
FROM ORDERS
WHERE Total_Amount > 0;

-- Wallet top-ups

INSERT INTO PAYMENT
    (Amount, Payment_Method, Payment_Status, Player_ID)
SELECT 100, 'Card', 'Completed', User_ID
FROM PLAYER
WHERE User_ID BETWEEN 1 AND 10;

-- Update wallet balances

UPDATE PLAYER
SET Wallet_Balance = 100
WHERE User_ID BETWEEN 1 AND 10;

-- 10. Reviews from verified owners of active games
INSERT INTO review (player_id, game_id, rating, comment_text)
WITH owned AS (
    SELECT o.player_id, i.game_id, o.order_date
    FROM orders o JOIN order_item i ON i.order_id = o.order_id
    WHERE o.order_status = 'Completed'
      AND (o.total_amount = 0 OR EXISTS (
          SELECT 1 FROM payment p
          WHERE p.order_id = o.order_id AND p.payment_status = 'Completed'
            AND p.amount = o.total_amount))
), feedback AS (
    SELECT 1 AS player_id, 'Shadow Valley' AS title, 'P' AS rating,
           'The hidden paths make exploring worth the time.' AS note FROM dual
    UNION ALL
    SELECT 2 AS player_id, 'Speed Legends' AS title, 'P' AS rating,
           'Tight steering and a great time trial mode.' AS note FROM dual
    UNION ALL
    SELECT 3 AS player_id, 'Farm Life' AS title, 'N' AS rating,
           'The first harvest takes too long.' AS note FROM dual
    UNION ALL
    SELECT 4 AS player_id, 'Battle Arena' AS title, 'P' AS rating,
           'Short matches are perfect for a quick break.' AS note FROM dual
    UNION ALL
    SELECT 7 AS player_id, 'Ocean Explorer' AS title, 'P' AS rating,
           'Finding the reef caves was a highlight.' AS note FROM dual
    UNION ALL
    SELECT 8 AS player_id, 'Pixel World' AS title, 'N' AS rating,
           'The crafting menu is hard to navigate.' AS note FROM dual
    UNION ALL
    SELECT 9 AS player_id, 'Football Stars' AS title, 'P' AS rating,
           'Passing feels smooth even in crowded matches.' AS note FROM dual
    UNION ALL
    SELECT 10 AS player_id, 'Lost Island' AS title, 'P' AS rating,
           'Every trip for supplies feels risky.' AS note FROM dual
    UNION ALL
    SELECT 11 AS player_id, 'Mystic Forest' AS title, 'P' AS rating,
           'The side quests reward careful exploration.' AS note FROM dual
    UNION ALL
    SELECT 13 AS player_id, 'Puzzle Master' AS title, 'P' AS rating,
           'The hints help without giving away the solution.' AS note FROM dual
    UNION ALL
    SELECT 14 AS player_id, 'Night Escape' AS title, 'N' AS rating,
           'The sound cues are too easy to miss.' AS note FROM dual
    UNION ALL
    SELECT 16 AS player_id, 'Dragon Questlands' AS title, 'P' AS rating,
           'I like the variety of character builds.' AS note FROM dual
    UNION ALL
    SELECT 17 AS player_id, 'Street Racing' AS title, 'N' AS rating,
           'The opening tracks feel too similar.' AS note FROM dual
    UNION ALL
    SELECT 18 AS player_id, 'Zombie Survival' AS title, 'P' AS rating,
           'Limited supplies keep each round tense.' AS note FROM dual
    UNION ALL
    SELECT 19 AS player_id, 'Chess Online' AS title, 'P' AS rating,
           'The clock is easy to read in fast games.' AS note FROM dual
    UNION ALL
    SELECT 20 AS player_id, 'Coffee Shop' AS title, 'P' AS rating,
           'Planning the morning rush is surprisingly fun.' AS note FROM dual
    UNION ALL
    SELECT 21 AS player_id, 'Frozen Lands' AS title, 'P' AS rating,
           'The changing weather makes planning essential.' AS note FROM dual
    UNION ALL
    SELECT 23 AS player_id, 'Ancient Secrets' AS title, 'P' AS rating,
           'The clues fit the historical setting.' AS note FROM dual
    UNION ALL
    SELECT 1 AS player_id, 'Ocean Explorer' AS title, 'N' AS rating,
           'The early diving lessons feel repetitive.' AS note FROM dual
    UNION ALL
    SELECT 2 AS player_id, 'Zombie Survival' AS title, 'P' AS rating,
           'The first night is tough but fair.' AS note FROM dual
)
SELECT f.player_id, g.game_id, f.rating, f.note
FROM feedback f JOIN game g ON g.title = f.title
WHERE g.is_active = 'Y'
  AND EXISTS (SELECT 1 FROM owned a
              WHERE a.player_id = f.player_id AND a.game_id = g.game_id);

-- 11. One request per unordered pair. Only accepted requests have an answer date.
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (1, 2, 'Accepted', LOCALTIMESTAMP - INTERVAL '38' MINUTE, LOCALTIMESTAMP - INTERVAL '16' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (3, 1, 'Accepted', LOCALTIMESTAMP - INTERVAL '37' MINUTE, LOCALTIMESTAMP - INTERVAL '15' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (2, 7, 'Accepted', LOCALTIMESTAMP - INTERVAL '36' MINUTE, LOCALTIMESTAMP - INTERVAL '14' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (4, 8, 'Accepted', LOCALTIMESTAMP - INTERVAL '35' MINUTE, LOCALTIMESTAMP - INTERVAL '13' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (5, 10, 'Accepted', LOCALTIMESTAMP - INTERVAL '34' MINUTE, LOCALTIMESTAMP - INTERVAL '12' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (6, 12, 'Accepted', LOCALTIMESTAMP - INTERVAL '33' MINUTE, LOCALTIMESTAMP - INTERVAL '11' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (9, 1, 'Accepted', LOCALTIMESTAMP - INTERVAL '32' MINUTE, LOCALTIMESTAMP - INTERVAL '10' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (11, 13, 'Accepted', LOCALTIMESTAMP - INTERVAL '31' MINUTE, LOCALTIMESTAMP - INTERVAL '9' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (15, 19, 'Accepted', LOCALTIMESTAMP - INTERVAL '30' MINUTE, LOCALTIMESTAMP - INTERVAL '8' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (14, 16, 'Accepted', LOCALTIMESTAMP - INTERVAL '29' MINUTE, LOCALTIMESTAMP - INTERVAL '7' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (17, 22, 'Accepted', LOCALTIMESTAMP - INTERVAL '28' MINUTE, LOCALTIMESTAMP - INTERVAL '6' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (20, 25, 'Accepted', LOCALTIMESTAMP - INTERVAL '27' MINUTE, LOCALTIMESTAMP - INTERVAL '5' MINUTE);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (21, 23, 'Pending', LOCALTIMESTAMP - INTERVAL '26' MINUTE, NULL);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (18, 24, 'Pending', LOCALTIMESTAMP - INTERVAL '25' MINUTE, NULL);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (2, 4, 'Pending', LOCALTIMESTAMP - INTERVAL '24' MINUTE, NULL);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (7, 9, 'Pending', LOCALTIMESTAMP - INTERVAL '23' MINUTE, NULL);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (10, 11, 'Pending', LOCALTIMESTAMP - INTERVAL '22' MINUTE, NULL);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (16, 20, 'Rejected', LOCALTIMESTAMP - INTERVAL '21' MINUTE, NULL);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (23, 25, 'Rejected', LOCALTIMESTAMP - INTERVAL '20' MINUTE, NULL);
INSERT INTO friendship (sender_id, receiver_id, status, request_date, accepted_date)
VALUES (3, 8, 'Rejected', LOCALTIMESTAMP - INTERVAL '19' MINUTE, NULL);

-- 12. Launch prices and later price cuts. Free games stayed free.
INSERT INTO price_history (game_id, price, valid_from)
SELECT game_id, CASE WHEN price = 0 THEN 0
                     WHEN price < 20 THEN price + 5
                     ELSE price + 10 END, release_date
FROM game;

INSERT INTO price_history (game_id, price, valid_from)
SELECT game_id, price, ADD_MONTHS(release_date, CASE WHEN price < 20 THEN 6 ELSE 12 END)
FROM game
WHERE price > 0;


COMMIT;
