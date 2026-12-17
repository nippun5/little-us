-- 09_heartbeat.sql: In-game presence only. Offline partners retain their turn.
create or replace function public.wb_heartbeat(p_game uuid)
returns void language plpgsql security definer set search_path = '' as $wb$
declare h public.homes;
begin
 if auth.uid() is null then return; end if;
 select * into h from public.homes where a=auth.uid() or b=auth.uid();
 if not found then return; end if;
 update public.wb_games set
  seen_a=case when h.a=auth.uid() then clock_timestamp() else seen_a end,
  seen_b=case when h.b=auth.uid() then clock_timestamp() else seen_b end
 where id=p_game and home_id=h.id and status in ('proposed','active')
 and ((h.a=auth.uid() and
       (seen_a is null or seen_a<clock_timestamp()-interval '7 seconds'))
   or (h.b=auth.uid() and
       (seen_b is null or seen_b<clock_timestamp()-interval '7 seconds')));
end $wb$;
revoke all on function public.wb_heartbeat(uuid) from public,anon,authenticated;
grant execute on function public.wb_heartbeat(uuid) to authenticated;
