-- 05_accept.sql: Other partner accepts or declines the proposal.
create or replace function public.wb_accept(p_game uuid,p_accept boolean)
returns void language plpgsql security definer set search_path = '' as $wb$
declare h public.homes; g public.wb_games; new_a boolean; new_b boolean;
begin
 if auth.uid() is null then raise exception 'Sign in first'; end if;
 select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
 if not found or h.b is null then raise exception 'Pair first'; end if;
 select * into g from public.wb_games where id=p_game and home_id=h.id for update;
 if not found or g.status<>'proposed' then raise exception 'Proposal is no longer awaiting approval'; end if;
 if g.proposed_by=auth.uid() then raise exception 'Your partner must accept'; end if;
 if p_accept is distinct from true then
   update public.wb_games set status='cancelled',updated_at=clock_timestamp()
    where id=g.id;
   return;
 end if;
 new_a:=g.ready_a or h.a=auth.uid();
 new_b:=g.ready_b or h.b=auth.uid();
 update public.wb_games set ready_a=new_a,ready_b=new_b,
  status=case when new_a and new_b then 'active' else 'proposed' end,
  updated_at=clock_timestamp() where id=g.id;
end $wb$;
revoke all on function public.wb_accept(uuid,boolean) from public,anon,authenticated;
grant execute on function public.wb_accept(uuid,boolean) to authenticated;
