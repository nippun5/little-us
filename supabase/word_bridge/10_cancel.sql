-- 10_cancel.sql: Either partner can end; spent hearts are NOT refunded.
create or replace function public.wb_cancel(p_game uuid)
returns void language plpgsql security definer set search_path = '' as $wb$
declare h public.homes;
begin
 if auth.uid() is null then raise exception 'Sign in first'; end if;
 select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
 if not found then raise exception 'No home found'; end if;
 update public.wb_games set status='cancelled',turn_user=null,
  requested_budget=null,budget_requested_by=null,updated_at=clock_timestamp()
 where id=p_game and home_id=h.id and status in ('proposed','active');
 if not found then raise exception 'Game has already ended'; end if;
end $wb$;
revoke all on function public.wb_cancel(uuid) from public,anon,authenticated;
grant execute on function public.wb_cancel(uuid) to authenticated;
