-- GameVault | Team 13 | Security
-- Manual installation: run as an administrator connected to FREEPDB1 after 01–05.
-- GAMEVAULT must already exist and own the schema. Use SQL*Plus (not an SQL worksheet).
-- ./setup.sh provisions both accounts and the role automatically; do NOT rerun this
-- entire file after automated setup. The helper runs only the owner grants below.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET ECHO OFF
SET VERIFY OFF
CREATE ROLE gamevault_app_role;
CREATE USER gamevault_app NO AUTHENTICATION;
PASSWORD gamevault_app
GRANT CREATE SESSION TO gamevault_app;
GRANT gamevault_app_role TO gamevault_app;

CONNECT GAMEVAULT@localhost:1521/FREEPDB1
-- BEGIN OWNER GRANTS
-- 10_owner_grants
-- Connect as GAMEVAULT in FREEPDB1 after the administrator setup.
GRANT SELECT ON v_game_store TO gamevault_app_role;
GRANT SELECT ON v_player_library TO gamevault_app_role;
GRANT SELECT ON v_order_history TO gamevault_app_role;
GRANT SELECT ON v_game_reviews TO gamevault_app_role;

GRANT EXECUTE ON pr_purchase_game TO gamevault_app_role;
GRANT EXECUTE ON pr_top_up_wallet TO gamevault_app_role;
GRANT EXECUTE ON pr_submit_review TO gamevault_app_role;

-- 10b_friend_grants
GRANT SELECT ON v_friendships TO gamevault_app_role;
GRANT EXECUTE ON pr_send_friend_request TO gamevault_app_role;
GRANT EXECUTE ON pr_manage_friendship TO gamevault_app_role;
GRANT SELECT ON v_player_wallet TO gamevault_app_role;
