-- Team 13 | Run as a script in a fresh session with no pending changes.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

-- Accept one pending request, then try deleting it.
SAVEPOINT before_acceptance;

UPDATE friendship
SET status = 'Accepted', accepted_date = LOCALTIMESTAMP
WHERE sender_id = 21 AND receiver_id = 23 AND status = 'Pending';

SELECT sender_id, receiver_id, status FROM friendship
WHERE sender_id = 21 AND receiver_id = 23;

SAVEPOINT before_delete;

DELETE FROM friendship
WHERE sender_id = 21 AND receiver_id = 23 AND status = 'Accepted';

SELECT COUNT(*) AS after_delete FROM friendship
WHERE sender_id = 21 AND receiver_id = 23;

-- Recover the accepted request, then undo the acceptance too.
ROLLBACK TO before_delete;
SELECT status AS recovered_status FROM friendship
WHERE sender_id = 21 AND receiver_id = 23;

ROLLBACK TO before_acceptance;
SELECT status AS original_status FROM friendship
WHERE sender_id = 21 AND receiver_id = 23;

-- Create and withdraw a test request in one committed transaction.
-- The negative ID avoids using the normal positive sequence.
INSERT INTO friendship (friendship_id, sender_id, receiver_id, status)
VALUES (-1304, 1, 25, 'Pending');

SELECT friendship_id, status FROM friendship WHERE friendship_id = -1304;

DELETE FROM friendship
WHERE friendship_id = -1304 AND sender_id = 1 AND receiver_id = 25;
COMMIT;

-- A full rollback cancels a proposed edit to a review.
UPDATE review SET comment_text = 'Temporary edit', updated_at = LOCALTIMESTAMP
WHERE player_id = 1 AND game_id IN (SELECT game_id FROM game WHERE title = 'Shadow Valley');
ROLLBACK;

SELECT SUBSTR(comment_text, 1, 60) AS restored_comment FROM review
WHERE player_id = 1 AND game_id IN (SELECT game_id FROM game WHERE title = 'Shadow Valley');
