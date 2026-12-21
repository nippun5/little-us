-- Word Bridge dictionary update: don't offer retired puzzle pairs.
-- Matches your existing wb_create signature; only adds candidate.enabled.
create or replace function public.wb_create(p_mode text,p_budget integer)
returns uuid language plpgsql security definer set search_path = '' as $wb$
declare h public.homes; p public.wb_puzzles; old_id uuid; new_id uuid;
begin
 if auth.uid() is null then raise exception 'Sign in first'; end if;
 if p_mode is null or p_mode not in ('easy','medium','hard','mixed') then
   raise exception 'Choose Easy, Medium, Hard or Mixed'; end if;
 if p_budget is null or p_budget not in (30,45,60,90) then
   raise exception 'Choose a valid heart budget'; end if;
 select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
 if not found or h.b is null then raise exception 'Pair with your partner first'; end if;
 select id into old_id from public.wb_games
   where home_id=h.id and status in ('proposed','active') limit 1;
 if old_id is not null then return old_id; end if;
 if h.coins<3 then raise exception 'Earn at least 3 shared hearts first'; end if;
 select * into p from public.wb_puzzles candidate
 where candidate.enabled and (p_mode='mixed' or candidate.difficulty=p_mode)
 order by case when exists (select 1 from public.wb_games played
   where played.home_id=h.id and played.puzzle_id=candidate.id) then 1 else 0 end,
 random() limit 1;
 if not found then raise exception 'Word bank not installed. Import puzzle SQL first'; end if;
 insert into public.wb_games(home_id,puzzle_id,proposed_by,requested_mode,
  ready_a,ready_b,current_word,turn_user,budget,seen_a,seen_b)
 values(h.id,p.id,auth.uid(),p_mode,
  h.a=auth.uid(),h.b=auth.uid(),p.start_word,auth.uid(),p_budget,
  case when h.a=auth.uid() then clock_timestamp() end,
  case when h.b=auth.uid() then clock_timestamp() end)
 returning id into new_id;
 return new_id;
end $wb$;
revoke all on function public.wb_create(text,integer) from public,anon,authenticated;
grant execute on function public.wb_create(text,integer) to authenticated;
