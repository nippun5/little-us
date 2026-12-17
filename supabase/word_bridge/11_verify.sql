-- Read-only verification. Run after all other SQL files.
select
 (select count(*) from public.wb_words) as approved_words,
 (select count(*) from public.wb_puzzles where difficulty='easy') as easy_puzzles,
 (select count(*) from public.wb_puzzles where difficulty='medium') as medium_puzzles,
 (select count(*) from public.wb_puzzles where difficulty='hard') as hard_puzzles,
 (select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname in
    ('wb_get','wb_create','wb_accept','wb_move','wb_request_budget',
     'wb_accept_budget','wb_heartbeat','wb_cancel')) as installed_rpcs;
select tablename, rowsecurity from pg_tables where schemaname='public'
 and tablename in ('wb_words','wb_puzzles','wb_games','wb_moves') order by tablename;
