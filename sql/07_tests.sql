-- GameVault | Team 13 | Milestone 5 | Business rule tests
-- Run twice with F5 in fresh sessions on the 327-row sample:
--   1. GAMEVAULT (A-I)    2. GAMEVAULT_APP (J-K).
-- Each group starts from the original data. No DDL or commits.
-- REJECT means an invalid state should be blocked by a business rule.
-- DENY means the application account must lack permission.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SET SQLBLANKLINES ON
DECLARE
    started TIMESTAMP WITH TIME ZONE := SYSTIMESTAMP;
    passed NUMBER := 0;
    failed NUMBER := 0;
    display_group VARCHAR2(1) := NULL; -- optional output filter, e.g. 'G'

    -- Dynamic SQL lets the restricted account run only its own tests.
    -- All statements are fixed below. No user input is executed.
    PROCEDURE test(id VARCHAR2, rule_id VARCHAR2, scenario VARCHAR2,
                   expected VARCHAR2, stmt VARCHAR2) IS
        value_found NUMBER;
        result_text VARCHAR2(40) := 'OK';
        outcome VARCHAR2(4) := 'FAIL';
        err NUMBER := 0;
    BEGIN
        BEGIN
            IF stmt LIKE 'select%' THEN
                IF INSTR(stmt, ':started') > 0 THEN
                    EXECUTE IMMEDIATE stmt INTO value_found USING started;
                ELSE
                    EXECUTE IMMEDIATE stmt INTO value_found;
                END IF;
                result_text := TO_CHAR(value_found, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,''');
            ELSE
                EXECUTE IMMEDIATE stmt;
                IF stmt NOT LIKE 'begin%' AND SQL%ROWCOUNT = 0 THEN
                    result_text := '0 rows';
                END IF;
            END IF;
        EXCEPTION WHEN OTHERS THEN
            err := SQLCODE;
            result_text := 'ORA-' || LPAD(ABS(err), 5, '0');
        END;

        IF (err = 0 AND result_text = expected)
           OR (err <> 0 AND expected = TO_CHAR(err))
           OR (expected = 'DENY' AND err IN (-942,-1031,-2289))
           OR (expected = 'REJECT' AND
               (err IN (-1,-2290,-2291,-2292) OR err BETWEEN -20999 AND -20000)) THEN
            outcome := 'PASS';
        END IF;

        IF display_group IS NULL OR SUBSTR(id,1,1) = display_group THEN
            IF outcome = 'PASS' THEN passed := passed + 1;
            ELSE failed := failed + 1;
            END IF;
            DBMS_OUTPUT.PUT_LINE(id || ' | ' || RPAD(rule_id,5) || ' | ' ||
                RPAD(scenario,38) || ' | ' || RPAD(expected,8) || ' | ' ||
                RPAD(result_text,10) || ' | ' || outcome);
        END IF;
    END;
BEGIN
    SAVEPOINT gv6_start;
    IF USER NOT IN ('GAMEVAULT','GAMEVAULT_APP')
       OR SYS_CONTEXT('USERENV','CURRENT_SCHEMA') <> USER THEN
        RAISE_APPLICATION_ERROR(-20999,'Use GAMEVAULT or GAMEVAULT_APP.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Session: ' || USER || ' / Schema: ' ||
                         SYS_CONTEXT('USERENV','CURRENT_SCHEMA'));
    DBMS_OUTPUT.PUT_LINE('ID  | Rule  | Scenario                               | Expected | Actual     | Result');
    IF USER = 'GAMEVAULT' THEN
        -- A | Keys and accounts
        ROLLBACK TO gv6_start;
        test('A01', 'PK', 'Existing user key', '1',
            q'~select count(*) from usr where user_id=1~');
        test('A02', 'PK', 'Duplicate user ID', '-1',
            q'~insert into usr(user_id,username,email,password_hash) values(1,'phase6','p6@example.test','x')~');
        test('A03', 'BR1', 'Unique email and username', 'OK',
            q'~insert into usr(user_id,username,email,password_hash) values(-601,'phase6','p6@example.test','x')~');
        test('A04', 'BR1', 'Duplicate email', '-1',
            q'~update usr set email='alex@example.com' where user_id=-601~');
        test('A05', 'BR2', 'Duplicate username', '-1',
            q'~update usr set username='alexgamer' where user_id=-601~');
        test('A06', 'BR3', 'Add player profile', 'OK',
            q'~insert into player(user_id,wallet_balance) values(-601,0)~');
        test('A07', 'BR3', 'Same account can publish', 'OK',
            q'~insert into publisher(user_id,publisher_name) values(-601,'Phase Six')~');
        test('A08', 'FK', 'Profile without user', '-2291',
            q'~insert into player(user_id,wallet_balance) values(-602,0)~');
        test('A09', 'BR4', 'Game with publisher', '1',
            q'~select count(*) from game g join publisher p on p.user_id=g.publisher_id where g.game_id=1~');
        test('A10', 'BR4', 'Unknown publisher', '-2291',
            q'~update game set publisher_id=-602 where game_id=1~');
        test('A11', 'BR4', 'Missing publisher', '-1407',
            q'~update game set publisher_id=null where game_id=1~');
        test('A12', 'BR5', 'Multiple categories', '2',
            q'~select count(*) from game_category where game_id=1~');
        test('A13', 'PK', 'Repeated category link', '-1',
            q'~insert into game_category values(1,1)~');
        test('A14', 'FK', 'Unknown category', '-2291',
            q'~insert into game_category(game_id,category_id) values(1,-602)~');
        test('A15', 'BR5', 'Remove last category', 'REJECT',
            q'~delete from game_category where game_id=2~');
        -- B | Order integrity
        ROLLBACK TO gv6_start;
        test('B01', 'BR7', 'Multi-item order', '2',
            q'~select count(*) from order_item where order_id=26~');
        test('B02', 'BR7', 'Unknown ordering player', '-2291',
            q'~insert into orders(player_id,total_amount,order_status) values(-602,10,'Pending')~');
        test('B03', 'BR7', 'Missing player', '-1400',
            q'~insert into orders(player_id,total_amount,order_status) values(null,10,'Pending')~');
        test('B04', 'BR7', 'Completed order without items', 'REJECT',
            q'~insert into orders(player_id,total_amount,order_status) values(11,0,'Completed')~');
        test('B05', 'BR7', 'Repeat game in one order', '-1',
            q'~insert into order_item(order_id,game_id,unit_price) values(1,1,29.99)~');
        test('B06', 'BR7', 'Invalid order status', '-2290',
            q'~update orders set order_status='Paid' where order_id=5~');
        test('B07', 'BR7', 'Negative order total', '-2290',
            q'~update orders set total_amount=-1 where order_id=5~');
        test('B08', 'BR7', 'Negative item price', '-2290',
            q'~update order_item set unit_price=-1 where order_id=5~');
        test('B09', 'BR7', 'Total differs from item sum', 'REJECT',
            q'~update orders set total_amount=1 where order_id=5~');
        test('B10', 'BR12', 'Change status only', 'OK',
            q'~update orders set order_status='Cancelled' where order_id=5~');
        test('B11', 'BR12', 'Transfer order to player 2', '-20225',
            q'~update orders set player_id=2 where order_id=1~');
        test('B12', 'BR12', 'Move item to another buyer', 'REJECT',
            q'~update order_item set order_id=2 where order_id=1~');
        -- C | Purchases and wallet
        ROLLBACK TO gv6_start;
        test('C01', 'BR10', 'Insufficient funds', '-20006',
            q'~begin pr_purchase_game(11,2,'Wallet'); end;~');
        test('C02', 'BR10', 'Negative balance', '-2290',
            q'~update player set wallet_balance=-1 where user_id=11~');
        test('C03', 'BR19', 'Zero top-up', '-20007',
            q'~begin pr_top_up_wallet(11,0); end;~');
        test('C04', 'BR19', 'Credit by card', 'OK',
            q'~begin pr_top_up_wallet(11,25); end;~');
        test('C05', 'BR19', 'Only player linked on top-up', '1',
            q'~select count(*) from payment where player_id=11 and order_id is null
               and payment_status='Completed'
               and amount=25~');
        test('C06', 'BR10', 'Available credit', '25',
            q'~select wallet_balance from player where user_id=11~');
        test('C07', 'BR9', 'Wallet purchase', 'OK',
            q'~begin pr_purchase_game(11,2,'Wallet'); end;~');
        test('C08', 'BR10', 'Debit exactly once', '5.01',
            q'~select wallet_balance from player where user_id=11~');
        test('C09', 'BR8', 'Buy owned game again', '-20005',
            q'~begin pr_purchase_game(11,2,'Card'); end;~');
        test('C10', 'BR9', 'Unsupported method', '-20001',
            q'~begin pr_purchase_game(11,3,'Cash'); end;~');
        test('C11', 'BR9', 'Simulated card purchase', 'OK',
            q'~begin pr_purchase_game(11,3,'Card'); end;~');
        test('C12', 'BR9', 'Two paid library additions', '2',
            q'~select count(*) from v_player_library where player_id=11 and game_id in(2,3)~');
        test('C13', 'BR13', 'Free game purchase', 'OK',
            q'~begin pr_purchase_game(11,4,'Wallet'); end;~');
        test('C14', 'BR13', 'Zero order without payment', '1',
            q'~select count(*) from orders o join order_item i on i.order_id=o.order_id
               where o.player_id=11
               and i.game_id=4
               and o.total_amount=0
               and i.unit_price=0
               and o.order_status='Completed'
               and not exists(select 1
               from payment p
               where p.order_id=o.order_id)~');
        test('C15', 'BR13', 'Card and free leave funds intact', '5.01',
            q'~select wallet_balance from player where user_id=11~');
        test('C16', 'BR15', 'Review free game', 'OK',
            q'~begin pr_submit_review(11,4,'P','Free test'); end;~');
        test('C17', 'BR8', 'Owner inserts duplicate acquisition', 'REJECT',
            q'~insert into order_item(order_id,game_id,unit_price) select order_id,2,19.99
               from orders
               where player_id=11
               and total_amount=14.99~');
        test('C18', 'BR10', 'Unfunded direct wallet payment', 'REJECT',
            q'~update payment set payment_method='Wallet',payment_status='Completed' where order_id=12~');
        -- D | Payments and exclusive arc
        ROLLBACK TO gv6_start;
        test('D01', 'BR19', 'Order only, failed attempt', 'OK',
            q'~insert into payment(order_id,amount,payment_method,payment_status) values(5,24.99,'Card','Failed')~');
        test('D02', 'BR19', 'Retry keeps two attempts', '2',
            q'~select count(*) from payment where order_id=5~');
        test('D03', 'BR19', 'Both parents supplied', '-2290',
            q'~insert into payment(order_id,player_id,amount,payment_method,payment_status) values(5,5,1,'Card','Pending')~');
        test('D04', 'BR19', 'Neither parent supplied', '-2290',
            q'~insert into payment(amount,payment_method,payment_status) values(1,'Card','Pending')~');
        test('D05', 'BR19', 'Invalid payment status', '-2290',
            q'~update payment set payment_status='Refunded' where order_id=1~');
        test('D06', 'BR19', 'Negative payment', '-2290',
            q'~update payment set amount=-1 where order_id=1~');
        test('D07', 'BR9', 'Invalid method in table', '-2290',
            q'~update payment set payment_method='Cash' where order_id=1~');
        test('D08', 'BR19', 'Failed top-up', 'OK',
            q'~insert into payment(player_id,amount,payment_method,payment_status) values(11,15,'Card','Failed')~');
        test('D09', 'BR19', 'Failed credit leaves wallet empty', '0',
            q'~select wallet_balance from player where user_id=11~');
        test('D10', 'BR11', 'Pending order hidden', '0',
            q'~select count(*) from v_player_library where player_id=5 and game_id=5~');
        test('D11', 'BR11', 'Failed order hidden', '0',
            q'~select count(*) from v_player_library where player_id=6
               and game_id=(select game_id
               from order_item
               where order_id=6)~');
        test('D12', 'BR19', 'Delete retained failed attempt', 'REJECT',
            q'~delete from payment where order_id=6 and payment_status='Failed'~');
        test('D13', 'BR9', 'Second successful payment', 'REJECT',
            q'~insert into payment(order_id,amount,payment_method,payment_status) values(1,29.99,'Wallet','Completed')~');
        test('D14', 'BR13', 'Charge for a free order', 'REJECT',
            q'~insert into payment(order_id,amount,payment_method,payment_status) values(4,1,'Card','Completed')~');
        -- E | Payment and ownership consistency
        ROLLBACK TO gv6_start;
        test('E01', 'BR19', 'Complete with failed payment', 'REJECT',
            q'~update orders set order_status='Completed' where order_id=6~');
        test('E02', 'BR11', 'Failed still grants no access', '0',
            q'~select count(*) from v_player_library where player_id=6
               and game_id=(select game_id
               from order_item
               where order_id=6)~');
        test('E03', 'BR15', 'Failed payment review', '-20021',
            q'~insert into review(player_id,game_id,rating,comment_text)
               values(6,(select game_id
               from order_item
               where order_id=6),'P','Test')~');
        test('E04', 'BR19', 'Underpay an existing order', 'REJECT',
            q'~update payment set amount=1 where order_id=1~');
        -- E04 must reject the edit. Confirm the full payment AND ownership survived.
        -- Test the actual underpaid state separately in clean_only_malformed.sql.
        test('E05', 'BR11', 'Full payment and access preserved', '1',
            q'~select count(*) from v_player_library l
               join payment p on p.order_id=1
               where l.player_id=1 and l.game_id=1
               and p.amount=29.99 and p.payment_status='Completed'~');
        test('E06', 'BR19', 'Credit without top-up', 'REJECT',
            q'~update player set wallet_balance=10 where user_id=11~');
        test('E07', 'BR13', 'Paid item in zero order', 'REJECT',
            q'~insert into order_item(order_id,game_id,unit_price) values(4,3,14.99)~');
        test('E08', 'BR13', 'Paid item must stay locked', '0',
            q'~select count(*) from v_player_library where player_id=4 and game_id=3~');
        test('E09', 'BR15', 'Review paid item on zero order', 'REJECT',
            q'~insert into review(player_id,game_id,rating,comment_text) values(4,3,'P','Test')~');
        -- F | Reviews and store availability
        ROLLBACK TO gv6_start;
        test('F01', 'BR9', 'Buy review fixture', 'OK',
            q'~begin pr_purchase_game(1,3,'Card'); end;~');
        test('F02', 'BR15', 'Owner creates review', 'OK',
            q'~begin pr_submit_review(1,3,'P','First'); end;~');
        test('F03', 'BR16', 'Owner edits review', 'OK',
            q'~begin pr_submit_review(1,3,'N','Edited'); end;~');
        test('F04', 'BR16', 'Single updated review', '1',
            q'~select count(*) from review where player_id=1 and game_id=3
               and rating='N'
               and updated_at>=created_at
               and comment_text='Edited'~');
        test('F05', 'BR16', 'Duplicate direct review', '-1',
            q'~insert into review(player_id,game_id,rating,comment_text) values(1,3,'P','Second')~');
        test('F06', 'BR17', 'Invalid rating in table', '-2290',
            q'~update review set rating='X' where player_id=1 and game_id=3~');
        test('F07', 'BR17', 'Invalid rating in procedure', '-20009',
            q'~begin pr_submit_review(1,3,'X','Test'); end;~');
        test('F08', 'BR15', 'Nonowner via procedure', '-20012',
            q'~begin pr_submit_review(1,2,'P','Test'); end;~');
        test('F09', 'BR15', 'Nonowner direct insert', '-20021',
            q'~insert into review(player_id,game_id,rating,comment_text) values(1,2,'P','Test')~');
        test('F10', 'BR15', 'Change to unowned game', '-20021',
            q'~update review set game_id=2 where player_id=1 and game_id=3~');
        test('F11', 'BR14', 'Invalid active flag', '-2290',
            q'~update game set is_active='X' where game_id=1~');
        test('F12', 'BR14', 'Retire active game', 'OK',
            q'~update game set is_active='N' where game_id=1~');
        test('F13', 'BR14', 'Retired game absent from store', '0',
            q'~select count(*) from v_game_store where game_id=1~');
        test('F14', 'BR14', 'Retired game absent from library', '0',
            q'~select count(*) from v_player_library where game_id=1~');
        test('F15', 'BR14', 'Order history retained', '1',
            q'~select count(*) from v_order_history where order_id=1 and player_id=1~');
        test('F16', 'BR14', 'Buy retired title', '-20004',
            q'~begin pr_purchase_game(11,1,'Card'); end;~');
        test('F17', 'BR15', 'Edit after retirement', '-20021',
            q'~update review set comment_text='Test' where player_id=1 and game_id=1~');
        -- G | Friendships
        ROLLBACK TO gv6_start;
        test('G01', 'BR18', 'Send pending request', 'OK',
            q'~insert into friendship(sender_id,receiver_id,status) values(1,25,'Pending')~');
        test('G02', 'BR18', 'Accept pending request', 'OK',
            q'~update friendship set status='Accepted',accepted_date=localtimestamp where sender_id=1 and receiver_id=25~');
        test('G03', 'BR18', 'Reject a pending request', 'OK',
            q'~update friendship set status='Rejected' where sender_id=21 and receiver_id=23~');
        test('G04', 'BR18', 'Self friendship', '-2290',
            q'~insert into friendship(sender_id,receiver_id,status) values(1,1,'Pending')~');
        test('G05', 'BR18', 'Duplicate request', '-1',
            q'~insert into friendship(sender_id,receiver_id,status) values(1,25,'Pending')~');
        test('G06', 'BR18', 'Reverse duplicate', 'REJECT',
            q'~insert into friendship(sender_id,receiver_id,status) values(25,1,'Pending')~');
        test('G07', 'BR18', 'Unknown friendship status', '-2290',
            q'~update friendship set status='Other' where sender_id=1 and receiver_id=25~');
        test('G08', 'BR18', 'Accepted without request step', 'REJECT',
            q'~insert into friendship(sender_id,receiver_id,status,accepted_date) values(5,25,'Accepted',localtimestamp)~');
        test('G09', 'BR18', 'Accepted without date', 'REJECT',
            q'~update friendship set accepted_date=null where sender_id=1 and receiver_id=25~');
        test('G10', 'BR18', 'Acceptance before request', 'REJECT',
            q'~update friendship set accepted_date=request_date-1 where sender_id=1 and receiver_id=25~');
        test('G11', 'BR18', 'Pending with acceptance date', 'REJECT',
            q'~update friendship set accepted_date=localtimestamp where sender_id=18 and receiver_id=24~');
        -- H | Price history and audit
        ROLLBACK TO gv6_start;
        test('H01', 'BR6', 'Negative game price', '-2290',
            q'~update game set price=-1 where game_id=1~');
        test('H02', 'BR6', 'Missing game price', '-1407',
            q'~update game set price=null where game_id=1~');
        test('H03', 'BR20', 'Unchanged price', 'OK',
            q'~update game set price=price where game_id=1~');
        test('H04', 'BR20', 'No extra history', '47',
            q'~select count(*) from price_history~');
        test('H05', 'Audit', 'No extra audit', '0',
            q'~select count(*) from game_price_audit~');
        test('H06', 'BR6', 'Make game free', 'OK',
            q'~update game set price=0 where game_id=1~');
        test('H07', 'BR6', 'Return to paid price', 'OK',
            q'~update game set price=24.99 where game_id=1~');
        test('H08', 'BR20', 'Two timed history rows', '2',
            q'~select count(*) from price_history where game_id=1
               and price in(0,24.99)
               and valid_from between :started
               and localtimestamp~');
        test('H09', 'Audit', 'Old and new prices, user and time', '2',
            q'~select count(*) from game_price_audit where game_id=1
               and ((old_price=29.99
               and new_price=0) or (old_price=0
               and new_price=24.99))
               and database_username=sys_context('USERENV','SESSION_USER')
               and changed_at between :started
               and systimestamp~');
        test('H10', 'BR20', 'Negative history price', '-2290',
            q'~update price_history set price=-1 where game_id=1~');
        test('H11', 'BR20', 'History for extra edit', 'OK',
            q'~update game set price=price+1 where game_id in (1,2)~');
        test('H12', 'BR20', 'Two more history rows', '51',
            q'~select count(*) from price_history~');
        test('H13', 'Audit', 'Two more audit rows', '4',
            q'~select count(*) from game_price_audit~');
        -- I | Rollback and original data
        ROLLBACK TO gv6_start;
        test('I01', 'BR20', 'Restored game price', '29.99',
            q'~select price from game where game_id=1~');
        test('I02', 'BR20', 'Restored history', '47',
            q'~select count(*) from price_history~');
        test('I03', 'Audit', 'Restored audit', '0',
            q'~select count(*) from game_price_audit~');
        test('I04', 'BR19', 'Wallet restored', '0',
            q'~select wallet_balance from player where user_id=11~');
        test('I05', 'BR7', 'Original orders', '30',
            q'~select count(*) from orders~');
        test('I06', 'BR16', 'Original reviews', '20',
            q'~select count(*) from review~');
        test('I07', 'BR18', 'Original friendships', '20',
            q'~select count(*) from friendship~');
        test('I08', 'BR19', 'Original payments', '36',
            q'~select count(*) from payment~');
    ELSE
        -- J | Restricted application
        ROLLBACK TO gv6_start;
        test('J01', 'Role', 'Role enabled', '1',
            q'~select count(*) from session_roles where role='GAMEVAULT_APP_ROLE'~');
        test('J02', 'Role', 'No elevated system privileges', '0',
            q'~select count(*) from session_privs where privilege <> 'CREATE SESSION'~');
        test('J03', 'Role', 'Eleven role grants', '11',
            q'~select count(*) from role_tab_privs where role='GAMEVAULT_APP_ROLE' and owner='GAMEVAULT'~');
        test('J04', 'Role', 'No direct owner object grants', '0',
            q'~select count(*) from user_tab_privs_recd where owner='GAMEVAULT'~');
        test('J05', 'Role', 'Read store', '23',
            q'~select count(*) from gamevault.v_game_store~');
        test('J06', 'Role', 'Read library', '25',
            q'~select count(*) from gamevault.v_player_library~');
        test('J07', 'Role', 'Read order history', '30',
            q'~select count(*) from gamevault.v_order_history~');
        test('J08', 'Role', 'Read reviews', '20',
            q'~select count(*) from gamevault.v_game_reviews~');
        test('J09', 'Role', 'Execute top-up', 'OK',
            q'~begin gamevault.pr_top_up_wallet(11,25); end;~');
        test('J10', 'Role', 'Execute purchase', 'OK',
            q'~begin gamevault.pr_purchase_game(11,2,'Wallet'); end;~');
        test('J11', 'Role', 'Execute review', 'OK',
            q'~begin gamevault.pr_submit_review(11,2,'P','Phase 6'); end;~');
        test('J12', 'Role', 'Review visible', '1',
            q'~select count(*) from gamevault.v_game_reviews where player_id=11 and game_id=2~');
        -- K | Restricted denials
        ROLLBACK TO gv6_start;
        test('K01', 'Role', 'Rollback removed purchase', '0',
            q'~select count(*) from gamevault.v_player_library where player_id=11 and game_id=2~');
        test('K02', 'Role', 'Base SELECT', 'DENY',
            q'~select count(*) from gamevault.game~');
        test('K03', 'Role', 'Base INSERT', 'DENY',
            q'~insert into gamevault.game(title) select 'Test' from dual where 1=0~');
        test('K04', 'Role', 'Base UPDATE', 'DENY',
            q'~update gamevault.game set title=title where 1=0~');
        test('K05', 'Role', 'Base DELETE', 'DENY',
            q'~delete from gamevault.game where 1=0~');
        test('K06', 'Role', 'Audit read', 'DENY',
            q'~select count(*) from gamevault.game_price_audit~');
        test('K07', 'Role', 'Sequence access', 'DENY',
            q'~select gamevault.game_seq.nextval from dual~');
        test('K08', 'Role', 'No DDL privilege', '0',
            q'~select count(*) from session_privs where privilege like 'CREATE %' and privilege <> 'CREATE SESSION'~');

    END IF;
    ROLLBACK TO gv6_start;
    DBMS_OUTPUT.PUT_LINE('PASS: ' || passed || '   FAIL: ' || failed || '   Changes rolled back.');
EXCEPTION WHEN OTHERS THEN
    ROLLBACK TO gv6_start;
    RAISE;
END;
/
SET DEFINE ON

-- Additional Phase 7B restricted session checks
DECLARE
    v_id NUMBER;
    v_count NUMBER;
BEGIN
    IF USER <> 'GAMEVAULT_APP' THEN RETURN; END IF;
    gamevault.pr_send_friend_request(1, 'gamer10');
    SELECT friendship_id INTO v_id FROM gamevault.v_friendships
    WHERE sender_id=1 AND receiver_id=11 AND status='Pending';
    BEGIN
        gamevault.pr_manage_friendship(1, v_id, 'accept');
        RAISE_APPLICATION_ERROR(-20991,'Sender accepted their own request.');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE != -20205 THEN RAISE; END IF;
    END;
    gamevault.pr_manage_friendship(11, v_id, 'accept');
    SELECT COUNT(*) INTO v_count FROM gamevault.v_friendships
    WHERE friendship_id=v_id AND status='Accepted' AND accepted_date >= request_date;
    IF v_count != 1 THEN RAISE_APPLICATION_ERROR(-20992,'Acceptance failed.'); END IF;
    gamevault.pr_manage_friendship(1, v_id, 'remove');
    SELECT COUNT(*) INTO v_count FROM gamevault.v_friendships WHERE friendship_id=v_id;
    IF v_count != 0 THEN RAISE_APPLICATION_ERROR(-20993,'Removal failed.'); END IF;
    DBMS_OUTPUT.PUT_LINE('PASS request, sender denial, acceptance timestamp and removal');
END;
/
ROLLBACK;
