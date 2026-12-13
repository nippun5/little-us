-- Read-only setup checks. Run AFTER together_fund.sql in Supabase SQL Editor.
-- Does not create fake users, spend hearts, or modify any existing data.
do $$
declare v_count integer; v_rls integer;
begin
  select count(*) into v_count from pg_proc p
    join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname in (
      'together_get','together_propose','together_decide','together_cancel',
      'together_contribute','together_vote','together_finish',
      'together_send_gift','together_open_gift');
  if v_count <> 9 then raise exception 'Missing Together Fund RPC(s): % found', v_count; end if;

  select count(*) into v_rls from pg_class c
    join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relname in (
      'together_projects','together_ledger','together_gifts') and c.relrowsecurity;
  if v_rls <> 3 then raise exception 'RLS disabled on a Together Fund table'; end if;

  if has_table_privilege('authenticated','public.together_projects','SELECT')
    or has_table_privilege('authenticated','public.together_projects','INSERT')
    or has_table_privilege('authenticated','public.together_gifts','SELECT')
    or has_table_privilege('authenticated','public.together_ledger','SELECT') then
    raise exception 'Direct table permissions must be revoked';
  end if;
  raise notice 'Together Fund: 9 RPCs, 3 RLS tables and table privileges checked.';
end $$;
