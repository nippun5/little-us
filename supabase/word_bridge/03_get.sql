-- 03_get.sql: Only returns the signed-in couple's state. No solution leaks.
create or replace function public.wb_get() returns jsonb
language plpgsql security definer set search_path = '' as $wb$
declare
 h public.homes;
 g public.wb_games;
 p public.wb_puzzles;
 moves_json jsonb;
begin
 if auth.uid() is null then raise exception 'Sign in first'; end if;
 select * into h from public.homes where a=auth.uid() or b=auth.uid();
 if not found or h.b is null then return null; end if;
 select * into g from public.wb_games where home_id=h.id
 order by case when status in ('proposed','active') then 0 else 1 end,
 created_at desc limit 1;
 if not found then return null; end if;
 select * into p from public.wb_puzzles where id=g.puzzle_id;
 select coalesce(jsonb_agg(jsonb_build_object(
   'number',m.move_number,'from',m.from_word,'to',m.to_word,
   'mine',m.actor_id=auth.uid(),'cost',m.heart_cost,
   'at',m.created_at) order by m.move_number),'[]'::jsonb)
 into moves_json from public.wb_moves m where m.game_id=g.id;
 return jsonb_build_object(
   'id',g.id,'start',p.start_word,'destination',p.end_word,
   'mode',g.requested_mode,'difficulty',p.difficulty,
   'minimum_moves',p.optimal_moves,
   'solution',case when g.status='finished' then to_jsonb(p.shortest_path) else null end,
   'status',g.status,'current_word',g.current_word,
   'is_proposer',g.proposed_by=auth.uid(),
   'my_ready',case when h.a=auth.uid() then g.ready_a else g.ready_b end,
   'partner_ready',case when h.a=auth.uid() then g.ready_b else g.ready_a end,
   'your_turn',g.turn_user=auth.uid(),
   'partner_online',coalesce(
     (case when h.a=auth.uid() then g.seen_b else g.seen_a end)
      > clock_timestamp()-interval '22 seconds',false),
   'moves_count',g.moves_count,'spent',g.spent,'budget',g.budget,
   'requested_budget',g.requested_budget,
   'budget_requested_by_me',g.budget_requested_by=auth.uid(),
   'coins',h.coins,'moves',moves_json,
   'created_at',g.created_at,'completed_at',g.completed_at);
end $wb$;
revoke all on function public.wb_get() from public,anon,authenticated;
grant execute on function public.wb_get() to authenticated;
