-- 07_budget_request.sql: propose higher limit, without charging hearts.
create or replace function public.wb_request_budget(p_game uuid,p_new_budget integer)
returns void language plpgsql security definer set search_path = '' as $wb$
declare h public.homes; g public.wb_games;
begin
 if auth.uid() is null then raise exception 'Sign in first'; end if;
 select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
 if not found or h.b is null then raise exception 'Pair first'; end if;
 select * into g from public.wb_games where id=p_game and home_id=h.id for update;
 if not found or g.status<>'active' then raise exception 'No active game'; end if;
 if p_new_budget is null or p_new_budget>300 or p_new_budget<=g.budget
 or p_new_budget%3<>0 then raise exception 'Choose a higher budget (maximum 300 hearts)'; end if;
 if g.requested_budget is not null then
   raise exception 'A budget extension is already awaiting approval'; end if;
 update public.wb_games set requested_budget=p_new_budget,
   budget_requested_by=auth.uid(),updated_at=clock_timestamp() where id=g.id;
end $wb$;
revoke all on function public.wb_request_budget(uuid,integer) from public,anon,authenticated;
grant execute on function public.wb_request_budget(uuid,integer) to authenticated;
