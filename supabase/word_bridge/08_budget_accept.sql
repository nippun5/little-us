-- 08_budget_accept.sql: Only the OTHER partner can approve extension.
create or replace function public.wb_accept_budget(p_game uuid,p_accept boolean)
returns void language plpgsql security definer set search_path = '' as $wb$
declare h public.homes; g public.wb_games;
begin
 if auth.uid() is null then raise exception 'Sign in first'; end if;
 select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
 if not found or h.b is null then raise exception 'Pair first'; end if;
 select * into g from public.wb_games where id=p_game and home_id=h.id for update;
 if not found or g.status<>'active' or g.requested_budget is null then
   raise exception 'No budget extension awaiting approval'; end if;
 if g.budget_requested_by=auth.uid() then
   raise exception 'Your partner must approve the new budget'; end if;
 update public.wb_games set
   budget=case when p_accept is true then requested_budget else budget end,
   requested_budget=null,budget_requested_by=null,updated_at=clock_timestamp()
   where id=g.id;
end $wb$;
revoke all on function public.wb_accept_budget(uuid,boolean) from public,anon,authenticated;
grant execute on function public.wb_accept_budget(uuid,boolean) to authenticated;
