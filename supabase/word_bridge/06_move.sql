-- 06_move.sql: Every successful move and its 3-heart charge are atomic.
create or replace function public.wb_move(
 p_game uuid,p_word text,p_expected_move integer)
returns void language plpgsql security definer set search_path = '' as $wb$
declare h public.homes; g public.wb_games; next_word text; difference_count integer;
begin
 if auth.uid() is null then raise exception 'Sign in first'; end if;
 select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
 if not found or h.b is null then raise exception 'Pair first'; end if;
 select * into g from public.wb_games where id=p_game and home_id=h.id for update;
 if not found or g.status<>'active' then raise exception 'No active Word Bridge game'; end if;
 if g.turn_user is distinct from auth.uid() then raise exception 'Wait for your partner''s turn'; end if;
 if p_expected_move is distinct from g.moves_count then
   raise exception 'Your partner already moved. Refresh the game'; end if;
 if g.moves_count>=100 then raise exception 'Maximum number of moves reached'; end if;
 next_word:=lower(btrim(coalesce(p_word,'')));
 if next_word !~ '^[a-z]{3,5}$' or length(next_word)<>length(g.current_word) then
   raise exception 'Change exactly one letter, keeping the same word length'; end if;
 select sum(case when substr(g.current_word,pos,1)<>substr(next_word,pos,1)
    then 1 else 0 end) into difference_count
 from pg_catalog.generate_series(1,length(g.current_word)) as t(pos);
 if difference_count<>1 then raise exception 'Change exactly one letter'; end if;
 if not exists(select 1 from public.wb_words where word=next_word) then
   raise exception 'That word is not in our game dictionary'; end if;
 if next_word=(select p.start_word from public.wb_puzzles p where p.id=g.puzzle_id)
 or exists(select 1 from public.wb_moves m
            where m.game_id=g.id and m.to_word=next_word) then
   raise exception 'This word was already used; try a new word'; end if;
 if g.spent+3>g.budget then
   raise exception 'Budget reached. Both partners must approve an extension'; end if;
 if h.coins<3 then raise exception 'Not enough shared hearts for another move'; end if;
 update public.homes set coins=coins-3 where id=h.id and coins>=3;
 if not found then raise exception 'Not enough shared hearts'; end if;
 insert into public.wb_moves(game_id,move_number,actor_id,from_word,to_word)
 values(g.id,g.moves_count+1,auth.uid(),g.current_word,next_word);
 update public.wb_games set
   current_word=next_word,moves_count=moves_count+1,spent=spent+3,
   status=case when next_word=(select p.end_word from public.wb_puzzles p where p.id=g.puzzle_id)
     then 'finished' else 'active' end,
   completed_at=case when next_word=(select p.end_word from public.wb_puzzles p where p.id=g.puzzle_id)
     then clock_timestamp() else null end,
   turn_user=case when next_word=(select p.end_word from public.wb_puzzles p where p.id=g.puzzle_id)
     then null when auth.uid()=h.a then h.b else h.a end,
   updated_at=clock_timestamp() where id=g.id;
end $wb$;
revoke all on function public.wb_move(uuid,text,integer) from public,anon,authenticated;
grant execute on function public.wb_move(uuid,text,integer) to authenticated;
