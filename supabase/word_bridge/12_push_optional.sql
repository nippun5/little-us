-- OPTIONAL: Run only if you already installed public.push_outbox and dispatch-push.
-- Add Word Bridge invitation, turn and completion notifications.
-- Also update the deployed Edge Function's logic.mjs; see README.
-- This file NEVER contains webhook, Firebase or service-role secrets.

do $wb$
begin
 if to_regclass('public.push_outbox') is null then
   raise exception 'Install existing Little Us push_notifications.sql first, or skip this optional file';
 end if;
 alter table public.push_outbox drop constraint if exists push_outbox_kind_check;
 alter table public.push_outbox add constraint push_outbox_kind_check check (
  kind in ('fridge_note','same_thought','doodle_started','doodle_finished',
           'word_bridge_invite','word_bridge_turn','word_bridge_finished'));
end $wb$;

create or replace function public.wb_notify_partner()
returns trigger language plpgsql security definer set search_path = '' as $wb$
declare h public.homes; recipient uuid; notify_kind text; source uuid; last_actor uuid;
begin
 select * into h from public.homes where id=new.home_id;
 if not found or h.b is null then return new; end if;
 if tg_op='INSERT' then
   notify_kind:='word_bridge_invite';
   recipient:=case when new.proposed_by=h.a then h.b else h.a end;
   source:=new.id;
 elsif tg_op='UPDATE' and new.moves_count>old.moves_count then
   if new.status='finished' then
     notify_kind:='word_bridge_finished';
     select actor_id into last_actor from public.wb_moves
      where game_id=new.id and move_number=new.moves_count;
     recipient:=case when last_actor=h.a then h.b else h.a end;
   elsif new.status='active' then
     notify_kind:='word_bridge_turn';
     recipient:=new.turn_user;
   else return new;
   end if;
   source:=md5(new.id::text || ':' || new.moves_count::text)::uuid;
 else return new;
 end if;
 if recipient is not null then
   insert into public.push_outbox(home_id,recipient_id,kind,source_id)
   values(new.home_id,recipient,notify_kind,source)
   on conflict do nothing;
 end if;
 return new;
end $wb$;
revoke all on function public.wb_notify_partner() from public,anon,authenticated;
drop trigger if exists word_bridge_notify_partner on public.wb_games;
create trigger word_bridge_notify_partner after insert or update of moves_count
 on public.wb_games for each row execute function public.wb_notify_partner();
