-- GameVault | Team 13 | Database programming
-- Run as GAMEVAULT after 01–04 on a fresh schema.
SET SQLBLANKLINES ON
SET DEFINE OFF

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


-- 06a_procedures
-- Team 13 | GameVault | Milestone 5 Phase 6B | Procedures
-- Run as GAMEVAULT with the rule guards below before taking orders. The caller ends each transaction.
-- Reserve the three gv_*_start savepoint names for these procedures.

CREATE OR REPLACE PROCEDURE pr_purchase_game (
    p_player_id      IN player.user_id%TYPE,
    p_game_id        IN game.game_id%TYPE,
    p_payment_method IN payment.payment_method%TYPE
) AS
    v_balance player.wallet_balance%TYPE;
    v_price   game.price%TYPE;
    v_active  game.is_active%TYPE;
    v_order   orders.order_id%TYPE;
    v_owned   NUMBER;
BEGIN
    SAVEPOINT gv_buy_start;

    IF p_payment_method IS NULL OR p_payment_method NOT IN ('Card', 'Wallet') THEN
        RAISE_APPLICATION_ERROR(-20001, 'Use Card or Wallet as the payment method.');
    END IF;

    -- All routines lock the player first. Check ownership after obtaining the lock.
    BEGIN
        SELECT wallet_balance INTO v_balance
        FROM player WHERE user_id = p_player_id FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20002, 'Player does not exist.');
    END;

    BEGIN
        SELECT price, is_active INTO v_price, v_active
        FROM game WHERE game_id = p_game_id FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20003, 'Game does not exist.');
    END;

    IF v_active <> 'Y' THEN
        RAISE_APPLICATION_ERROR(-20004, 'This game is inactive.');
    END IF;

    SELECT COUNT(*) INTO v_owned FROM v_player_library
    WHERE player_id = p_player_id AND game_id = p_game_id;

    IF v_owned > 0 THEN
        RAISE_APPLICATION_ERROR(-20005, 'Player already owns this game.');
    END IF;

    IF p_payment_method = 'Wallet' AND v_balance < v_price THEN
        RAISE_APPLICATION_ERROR(-20006, 'Insufficient wallet balance.');
    END IF;

    INSERT INTO orders (player_id, total_amount, order_status)
    VALUES (p_player_id, v_price, 'Pending')
    RETURNING order_id INTO v_order;

    INSERT INTO order_item (order_id, game_id, unit_price)
    VALUES (v_order, p_game_id, v_price);

    -- Free games need no payment. Card approval is simulated locally.
    IF v_price > 0 THEN
        INSERT INTO payment (order_id, amount, payment_method, payment_status)
        VALUES (v_order, v_price, p_payment_method, 'Completed');

    ELSE
        -- Paid orders are posted by the payment trigger, free orders here.
        UPDATE orders SET order_status = 'Completed' WHERE order_id = v_order;
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO gv_buy_start;
        RAISE;
END pr_purchase_game;
/

CREATE OR REPLACE PROCEDURE pr_top_up_wallet (
    p_player_id IN player.user_id%TYPE,
    p_amount    IN payment.amount%TYPE
) AS
    v_balance player.wallet_balance%TYPE;
BEGIN
    SAVEPOINT gv_topup_start;

    IF p_amount IS NULL OR p_amount <= 0 OR p_amount <> ROUND(p_amount, 2) THEN
        RAISE_APPLICATION_ERROR(-20007, 'Enter a positive amount with at most two decimal places.');
    END IF;

    BEGIN
        SELECT wallet_balance INTO v_balance
        FROM player WHERE user_id = p_player_id FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20002, 'Player does not exist.');
    END;

    IF p_amount > 99999999.99 - v_balance THEN
        RAISE_APPLICATION_ERROR(-20008, 'Top-up exceeds the wallet balance limit.');
    END IF;

    -- A top-up references the player only. Order_ID stays NULL.
    INSERT INTO payment (player_id, amount, payment_method, payment_status)
    VALUES (p_player_id, p_amount, 'Card', 'Completed');

    -- The successful payment posts the credit in this transaction.
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO gv_topup_start;
        RAISE;
END pr_top_up_wallet;
/

CREATE OR REPLACE PROCEDURE pr_submit_review (
    p_player_id    IN player.user_id%TYPE,
    p_game_id      IN game.game_id%TYPE,
    p_rating       IN review.rating%TYPE,
    p_comment_text IN review.comment_text%TYPE
) AS
    v_player player.user_id%TYPE;
    v_game   game.game_id%TYPE;
    v_owned  NUMBER;
BEGIN
    SAVEPOINT gv_review_start;

    IF p_rating IS NULL OR p_rating NOT IN ('P', 'N') THEN
        RAISE_APPLICATION_ERROR(-20009, 'Rating must be P or N.');
    END IF;

    IF TRIM(p_comment_text) IS NULL OR LENGTHB(p_comment_text) > 2000 THEN
        RAISE_APPLICATION_ERROR(-20010, 'Enter a review comment of up to 2000 bytes.');
    END IF;

    BEGIN
        SELECT user_id INTO v_player FROM player
        WHERE user_id = p_player_id FOR UPDATE;
        SELECT game_id INTO v_game FROM game
        WHERE game_id = p_game_id AND is_active = 'Y' FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20011, 'A valid player and an active game are required.');
    END;

    SELECT COUNT(*) INTO v_owned FROM v_player_library
    WHERE player_id = p_player_id AND game_id = p_game_id;

    IF v_owned = 0 THEN
        RAISE_APPLICATION_ERROR(-20012, 'Player must own the game before reviewing it.');
    END IF;

    UPDATE review
    SET rating = p_rating, comment_text = p_comment_text, updated_at = LOCALTIMESTAMP
    WHERE player_id = p_player_id AND game_id = p_game_id;

    IF SQL%ROWCOUNT = 0 THEN
        INSERT INTO review (player_id, game_id, rating, comment_text, created_at)
        VALUES (p_player_id, p_game_id, p_rating, p_comment_text, LOCALTIMESTAMP);
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO gv_review_start;
        RAISE;
END pr_submit_review;
/

-- 06c_review_history
-- GameVault | Team 13 | Milestone 5 Phase 3
-- Run as GAMEVAULT after the Phase 1 views.
-- FKNTM_ORDERS already prevents transfers. Leave it unchanged.

-- The library includes active games from completed orders with a
-- successful full payment or a zero total. It does not query REVIEW.
CREATE OR REPLACE TRIGGER trg_review_ownership
BEFORE INSERT OR UPDATE ON review
FOR EACH ROW
DECLARE
    v_owned NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_owned
    FROM v_player_library
    WHERE player_id = :NEW.player_id
      AND game_id = :NEW.game_id;

    IF v_owned = 0 THEN
        RAISE_APPLICATION_ERROR(-20021,
            'A review requires an active game owned by this player.');
    END IF;
END;
/

-- Both prices are NOT NULL. PRICE_HISTORY_BI supplies the history ID.
CREATE OR REPLACE TRIGGER trg_game_price_history
AFTER UPDATE OF price ON game
FOR EACH ROW
WHEN (OLD.price <> NEW.price)
BEGIN
    INSERT INTO price_history (game_id, price, valid_from)
    VALUES (:NEW.game_id, :NEW.price, LOCALTIMESTAMP);
END;
/

-- 06d_audit
-- GameVault | Team 13 | Milestone 5 Phase 4
-- Install once as GAMEVAULT in a fresh session after Phase 3.

CREATE TABLE game_price_audit (
    audit_id          INTEGER NOT NULL,
    game_id           INTEGER NOT NULL,
    old_price         NUMBER(10,2) NOT NULL,
    new_price         NUMBER(10,2) NOT NULL,
    database_username VARCHAR2(128 BYTE) NOT NULL,
    changed_at        TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT game_price_audit_pk PRIMARY KEY (audit_id),
    CONSTRAINT game_price_audit_game_fk FOREIGN KEY (game_id)
        REFERENCES game (game_id)
);

CREATE SEQUENCE game_price_audit_seq
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- GAME.PRICE is NOT NULL. The history trigger runs independently.
CREATE OR REPLACE TRIGGER trg_game_price_audit
AFTER UPDATE OF price ON game
FOR EACH ROW
WHEN (OLD.price <> NEW.price)
BEGIN
    INSERT INTO game_price_audit
        (audit_id, game_id, old_price, new_price, database_username, changed_at)
    VALUES
        (game_price_audit_seq.NEXTVAL, :NEW.game_id, :OLD.price, :NEW.price,
         SYS_CONTEXT('USERENV', 'SESSION_USER'), SYSTIMESTAMP);
END;
/

-- 06b_rules
-- Team 13 | Phase 6B | Install once after loading the original sample.
-- Existing FKNTM_ORDERS and FKNTM_GAME_CATEGORY remain in place.

-- BR5. Serialize competing removals on the game. Count after the delete.
CREATE OR REPLACE TRIGGER trg_category_required
FOR DELETE ON game_category
COMPOUND TRIGGER
    TYPE id_list IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    games id_list;
    BEFORE EACH ROW IS
        id NUMBER;
    BEGIN
        SELECT game_id INTO id FROM game WHERE game_id = :OLD.game_id FOR UPDATE;
        games(games.COUNT + 1) := id;
    END BEFORE EACH ROW;
    AFTER STATEMENT IS
        n NUMBER;
    BEGIN
        FOR i IN 1 .. games.COUNT LOOP
            SELECT COUNT(*) INTO n FROM game_category WHERE game_id = games(i);
            IF n = 0 THEN
                RAISE_APPLICATION_ERROR(-20101, 'Add another category before removing the last one.');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END;
/

-- Use the same local clock for request defaults and immediate acceptance.
ALTER TABLE friendship MODIFY (request_date DEFAULT LOCALTIMESTAMP);

-- BR18. A pair is unique regardless of who sent the first request.
CREATE UNIQUE INDEX friendship_pair_un ON friendship
    (LEAST(sender_id, receiver_id), GREATEST(sender_id, receiver_id));

ALTER TABLE friendship ADD CONSTRAINT friendship_dates_chk CHECK (
    (status = 'Accepted' AND accepted_date IS NOT NULL AND accepted_date >= request_date)
    OR (status <> 'Accepted' AND accepted_date IS NULL)
);

CREATE OR REPLACE TRIGGER trg_friendship_request
AFTER INSERT OR UPDATE ON friendship
FOR EACH ROW
BEGIN
    IF INSERTING AND :NEW.status <> 'Pending' THEN
        RAISE_APPLICATION_ERROR(-20102, 'A friendship must start with a pending request.');
    ELSIF UPDATING THEN
        IF :OLD.sender_id <> :NEW.sender_id OR :OLD.receiver_id <> :NEW.receiver_id
           OR :OLD.request_date <> :NEW.request_date THEN
            RAISE_APPLICATION_ERROR(-20103, 'Request participants and time cannot change.');
        END IF;
        IF :OLD.status <> 'Pending' AND
           (:OLD.status <> :NEW.status OR :NEW.accepted_date <> :OLD.accepted_date) THEN
            RAISE_APPLICATION_ERROR(-20104, 'An answered request cannot be rewritten.');
        END IF;
    END IF;
END;
/

-- BR7, BR12, BR13. Build items only on pending orders.
CREATE OR REPLACE TRIGGER trg_order_item_guard
AFTER INSERT OR UPDATE OR DELETE ON order_item
FOR EACH ROW
DECLARE
    state orders.order_status%TYPE;
    price_now game.price%TYPE;
    active game.is_active%TYPE;
BEGIN
    IF UPDATING AND :OLD.order_id <> :NEW.order_id THEN
        RAISE_APPLICATION_ERROR(-20105, 'An item cannot move to another order.');
    END IF;
    SELECT order_status INTO state FROM orders
    WHERE order_id = NVL(:NEW.order_id, :OLD.order_id) FOR UPDATE;
    IF state <> 'Pending' THEN
        RAISE_APPLICATION_ERROR(-20106, 'Only pending orders can be edited.');
    END IF;
    IF NOT DELETING THEN
        SELECT price, is_active INTO price_now, active FROM game
        WHERE game_id = :NEW.game_id FOR UPDATE;
        IF active <> 'Y' OR price_now <> :NEW.unit_price THEN
            RAISE_APPLICATION_ERROR(-20107, 'Use an active game at its listed price.');
        END IF;
    END IF;
END;
/

-- BR7-13. Pending headers may precede the items. Finalize only a full order.
CREATE OR REPLACE TRIGGER trg_order_guard
AFTER INSERT OR UPDATE OR DELETE ON orders
FOR EACH ROW
DECLARE
    n NUMBER;
    item_total NUMBER;
    paid NUMBER;
    buyer NUMBER;
BEGIN
    IF NOT INSERTING AND :OLD.order_status <> 'Pending' THEN
        -- A caller may confirm a status already posted by the payment trigger.
        IF UPDATING AND :NEW.order_status = :OLD.order_status
           AND :NEW.order_id = :OLD.order_id AND :NEW.total_amount = :OLD.total_amount
           AND :NEW.order_date = :OLD.order_date THEN RETURN; END IF;
        RAISE_APPLICATION_ERROR(-20108, 'Finalized order history cannot be changed.');
    END IF;
    IF DELETING THEN RETURN; END IF;
    IF UPDATING AND :OLD.order_id <> :NEW.order_id THEN
        RAISE_APPLICATION_ERROR(-20109, 'Order ID cannot change.');
    END IF;

    IF UPDATING AND :OLD.total_amount <> :NEW.total_amount THEN
        SELECT COUNT(*) INTO n FROM payment WHERE order_id = :NEW.order_id;
        IF n > 0 THEN
            RAISE_APPLICATION_ERROR(-20121, 'Cannot change the total after a payment attempt.');
        END IF;
    END IF;

    IF :NEW.order_status = 'Completed' OR UPDATING('TOTAL_AMOUNT') THEN
        SELECT COUNT(*), NVL(SUM(unit_price),0) INTO n, item_total
        FROM order_item WHERE order_id = :NEW.order_id;
        IF (n = 0 AND :NEW.order_status = 'Completed')
           OR (n > 0 AND item_total <> :NEW.total_amount) THEN
            RAISE_APPLICATION_ERROR(-20110, 'Order needs items matching the total.');
        END IF;
    END IF;

    IF :NEW.order_status = 'Completed' THEN
        SELECT user_id INTO buyer FROM player WHERE user_id = :NEW.player_id FOR UPDATE;
        FOR g IN (SELECT g.is_active, g.price, i.unit_price
                  FROM order_item i JOIN game g ON g.game_id = i.game_id
                  WHERE i.order_id = :NEW.order_id FOR UPDATE OF g.price) LOOP
            IF g.is_active <> 'Y' OR g.price <> g.unit_price THEN
                RAISE_APPLICATION_ERROR(-20111, 'Inactive game or stale price. Refresh the order.');
            END IF;
        END LOOP;
        SELECT COUNT(*), COUNT(CASE WHEN payment_status = 'Completed'
               AND amount = :NEW.total_amount THEN 1 END) INTO n, paid
        FROM payment WHERE order_id = :NEW.order_id;
        IF (:NEW.total_amount = 0 AND n <> 0)
           OR (:NEW.total_amount > 0 AND paid <> 1) THEN
            RAISE_APPLICATION_ERROR(-20112, 'Paid orders need one full payment. Free orders need none.');
        END IF;
    END IF;
END;
/

-- The player lock above serializes completions. Read ORDERS only after the statement.
CREATE OR REPLACE TRIGGER trg_one_owner_copy
AFTER UPDATE OF order_status ON orders
DECLARE
    duplicates NUMBER;
BEGIN
    SELECT COUNT(*) INTO duplicates FROM (
        SELECT o.player_id, i.game_id
        FROM orders o JOIN order_item i ON i.order_id = o.order_id
        WHERE o.order_status = 'Completed'
        GROUP BY o.player_id, i.game_id HAVING COUNT(*) > 1
    );
    IF duplicates > 0 THEN
        RAISE_APPLICATION_ERROR(-20113, 'Player already owns a game in this order.');
    END IF;
    -- The simulation has no separate void status. Retain superseded attempts as Failed.
    UPDATE payment SET payment_status = 'Failed'
    WHERE payment_status = 'Pending' AND order_id IN
          (SELECT order_id FROM orders WHERE order_status IN ('Completed','Cancelled'));
END;
/

-- Only one successful charge per order. Multiple attempts remain possible.
CREATE UNIQUE INDEX payment_success_un ON payment
    (CASE WHEN payment_status = 'Completed' THEN order_id END);

-- BR10, BR19. A wallet must always match posted credits minus wallet purchases.
CREATE OR REPLACE TRIGGER trg_wallet_guard
AFTER INSERT OR UPDATE OF wallet_balance, user_id ON player
FOR EACH ROW
DECLARE
    credits NUMBER;
    debits NUMBER;
BEGIN
    SELECT NVL(SUM(amount),0) INTO credits FROM payment
    WHERE player_id = :NEW.user_id AND payment_status = 'Completed';
    SELECT NVL(SUM(p.amount),0) INTO debits
    FROM payment p JOIN orders o ON o.order_id = p.order_id
    WHERE o.player_id = :NEW.user_id AND p.payment_method = 'Wallet'
      AND p.payment_status = 'Completed';
    IF :NEW.wallet_balance <> credits - debits THEN
        RAISE_APPLICATION_ERROR(-20114, 'Wallet balance must match posted payments.');
    END IF;
END;
/

-- BR9-11, BR13, BR19. Record attempts first. Post successful payments only
-- after PAYMENT is safe to read. A failure rolls back the entire statement.
CREATE OR REPLACE TRIGGER trg_payment_post
FOR INSERT OR UPDATE OR DELETE ON payment
COMPOUND TRIGGER
    TYPE id_list IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    posted id_list;

    AFTER EACH ROW IS
        total orders.total_amount%TYPE;
        state orders.order_status%TYPE;
    BEGIN
        IF DELETING THEN
            RAISE_APPLICATION_ERROR(-20115, 'Payment attempts must be retained.');
        END IF;
        IF UPDATING AND (:OLD.payment_status <> 'Pending'
           OR :OLD.payment_id <> :NEW.payment_id
           OR (:OLD.player_id <> :NEW.player_id OR (:OLD.player_id IS NULL AND :NEW.player_id IS NOT NULL))
           OR (:OLD.order_id <> :NEW.order_id OR (:OLD.order_id IS NULL AND :NEW.order_id IS NOT NULL))
           OR :OLD.amount <> :NEW.amount OR :OLD.payment_method <> :NEW.payment_method) THEN
            RAISE_APPLICATION_ERROR(-20116, 'Only the outcome of a pending attempt can change.');
        END IF;
        IF :NEW.order_id IS NOT NULL THEN
            SELECT total_amount, order_status INTO total, state FROM orders
            WHERE order_id = :NEW.order_id FOR UPDATE;
            IF total = 0 OR total <> :NEW.amount OR
               (state <> 'Pending' AND :NEW.payment_status <> 'Failed') THEN
                RAISE_APPLICATION_ERROR(-20117, 'Charge must match an open paid order.');
            END IF;
        ELSIF :NEW.payment_method <> 'Card' OR :NEW.amount <= 0 THEN
            RAISE_APPLICATION_ERROR(-20118, 'A top-up requires a positive card amount.');
        END IF;
        IF :NEW.payment_status = 'Completed' THEN
            posted(posted.COUNT + 1) := :NEW.payment_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        p payment%ROWTYPE;
        buyer NUMBER;
        TYPE changes IS TABLE OF NUMBER INDEX BY VARCHAR2(50);
        delta changes;
        k VARCHAR2(50);
        PROCEDURE add_change(pid NUMBER, amount NUMBER) IS
            key_id VARCHAR2(50) := TO_CHAR(pid);
        BEGIN
            IF NOT delta.EXISTS(key_id) THEN delta(key_id) := 0; END IF;
            delta(key_id) := delta(key_id) + amount;
        END;
    BEGIN
        FOR i IN 1 .. posted.COUNT LOOP
            SELECT * INTO p FROM payment WHERE payment_id = posted(i);
            IF p.order_id IS NOT NULL THEN
                UPDATE orders SET order_status = 'Completed'
                WHERE order_id = p.order_id AND order_status = 'Pending'
                RETURNING player_id INTO buyer;
                IF SQL%ROWCOUNT <> 1 THEN
                    RAISE_APPLICATION_ERROR(-20119, 'Order is no longer pending.');
                END IF;
                IF p.payment_method = 'Wallet' THEN
                    add_change(buyer, -p.amount);
                END IF;
            ELSE
                add_change(p.player_id, p.amount);
            END IF;
        END LOOP;

        -- Aggregate first so a batch of payments sees one final balance per player.
        k := delta.FIRST;
        WHILE k IS NOT NULL LOOP
            UPDATE player SET wallet_balance = wallet_balance + delta(k)
            WHERE user_id = TO_NUMBER(k) AND wallet_balance + delta(k) >= 0;
            IF SQL%ROWCOUNT <> 1 THEN
                RAISE_APPLICATION_ERROR(-20120, 'Insufficient wallet balance.');
            END IF;
            k := delta.NEXT(k);
        END LOOP;
    END AFTER STATEMENT;
END;
/

-- 06e_friends
-- GAMEVAULT owner. The application supplies the actor from its server session.
CREATE VIEW v_friendships AS
SELECT friendship_id, sender_id, receiver_id, status, request_date, accepted_date
FROM friendship;

CREATE PROCEDURE pr_send_friend_request(p_actor NUMBER, p_username VARCHAR2)
AUTHID DEFINER AS
    v_target NUMBER;
BEGIN
    SELECT player_id INTO v_target FROM v_player_wallet WHERE username = p_username;
    IF p_actor = v_target THEN
        RAISE_APPLICATION_ERROR(-20201, 'You cannot add yourself.');
    END IF;
    -- The unique pair index also protects simultaneous reverse requests.
    INSERT INTO friendship(sender_id, receiver_id) VALUES(p_actor, v_target);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20202, 'Player not found.');
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20203, 'A friendship or previous request already exists.');
END;
/

CREATE PROCEDURE pr_manage_friendship(p_actor NUMBER, p_id NUMBER, p_action VARCHAR2)
AUTHID DEFINER AS
BEGIN
    -- Check participant and state in the same statement that changes the row.
    IF p_action IN ('accept','reject') THEN
        UPDATE friendship
        SET status = CASE WHEN p_action = 'accept' THEN 'Accepted' ELSE 'Rejected' END,
            accepted_date = CASE WHEN p_action = 'accept' THEN LOCALTIMESTAMP END
        WHERE friendship_id = p_id AND receiver_id = p_actor AND status = 'Pending';
    ELSIF p_action = 'cancel' THEN
        DELETE FROM friendship
        WHERE friendship_id = p_id AND sender_id = p_actor AND status = 'Pending';
    ELSIF p_action = 'remove' THEN
        DELETE FROM friendship
        WHERE friendship_id = p_id AND p_actor IN (sender_id, receiver_id)
          AND status = 'Accepted';
    ELSE
        RAISE_APPLICATION_ERROR(-20204, 'Unknown friendship action.');
    END IF;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20205, 'Action unavailable for your account or request state.');
    END IF;
END;
/
