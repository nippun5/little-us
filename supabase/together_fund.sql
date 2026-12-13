-- Little Us: Our Together Fund v1 — additive migration; DO NOT rerun schema.sql.
-- Shared fictional hearts only. No payments. Execute in a test project first.
-- The functions below intentionally do not publish private rows through table APIs.

create table if not exists public.together_projects (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes(id) on delete cascade,
  proposed_by uuid not null references auth.users(id),
  approved_by uuid references auth.users(id),
  template_id text not null check (template_id in
    ('movie_kit','cooking_kit','weekend_kit','dream_trip','future_home','shared_hobby','pet_day','wish')),
  title text not null check (char_length(title) between 3 and 60),
  price integer not null check (price between 1 and 400),
  funded integer not null default 0 check (funded >= 0 and funded <= price),
  status text not null default 'proposed' check (status in
    ('proposed','funding','unlocked','completed','declined','cancelled')),
  a_vote jsonb, b_vote jsonb,
  a_done boolean not null default false,
  b_done boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  completed_at timestamptz
);

-- Keep the decision flow focused: one unfinished goal per couple.
create unique index if not exists together_one_open_project
  on public.together_projects(home_id)
  where status in ('proposed','funding','unlocked');
create index if not exists together_projects_home_time
  on public.together_projects(home_id, created_at desc);

create table if not exists public.together_ledger (
  id bigint generated always as identity primary key,
  home_id uuid not null references public.homes(id) on delete cascade,
  actor_id uuid not null references auth.users(id),
  project_id uuid references public.together_projects(id) on delete cascade,
  kind text not null check (kind in ('contribution','gift')),
  label text not null check (char_length(label) between 1 and 80),
  amount integer not null check (amount > 0 and amount <= 400),
  created_at timestamptz not null default now()
);
create index if not exists together_ledger_home_time
  on public.together_ledger(home_id, created_at desc);

create table if not exists public.together_gifts (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes(id) on delete cascade,
  sender_id uuid not null references auth.users(id),
  recipient_id uuid not null references auth.users(id),
  gift_kind text not null check (gift_kind in ('hug','sparkle','bouquet')),
  opened_at timestamptz,
  created_at timestamptz not null default now(),
  check(sender_id <> recipient_id)
);
create index if not exists together_gifts_recipient_time
  on public.together_gifts(recipient_id, created_at desc);

alter table public.together_projects enable row level security;
alter table public.together_ledger enable row level security;
alter table public.together_gifts enable row level security;
revoke all on public.together_projects, public.together_ledger, public.together_gifts
  from anon, authenticated;
-- No RLS policies. Only narrow security-definer RPCs read/write these tables.

create or replace function public.together_get()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  h public.homes;
  projects jsonb;
  gifts jsonb;
  history jsonb;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into h from public.homes
    where a = auth.uid() or b = auth.uid();
  if not found then raise exception 'No home found'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', p.id, 'template', p.template_id, 'title', p.title,
    'price', p.price, 'funded', p.funded, 'status', p.status,
    'proposed_by_me', p.proposed_by = auth.uid(),
    'approved_by_me', p.approved_by = auth.uid(),
    'created_at', p.created_at,
    'my_vote', case when h.a = auth.uid() then p.a_vote else p.b_vote end,
    'partner_voted', case when h.a = auth.uid() then p.b_vote is not null else p.a_vote is not null end,
    'partner_vote', case when p.a_vote is not null and p.b_vote is not null
      then case when h.a = auth.uid() then p.b_vote else p.a_vote end else null end,
    'my_done', case when h.a = auth.uid() then p.a_done else p.b_done end,
    'partner_done', case when h.a = auth.uid() then p.b_done else p.a_done end,
    'me_contributed', coalesce((select sum(l.amount)::int
       from public.together_ledger l
       where l.project_id=p.id and l.actor_id=auth.uid() and l.kind='contribution'),0),
    'partner_contributed', coalesce((select sum(l.amount)::int
       from public.together_ledger l
       where l.project_id=p.id and l.actor_id<>auth.uid() and l.kind='contribution'),0)
  ) order by p.created_at desc), '[]'::jsonb)
  into projects from (
    select * from public.together_projects where home_id=h.id
    order by created_at desc limit 70
  ) p;

  -- A surprise's contents are revealed to its recipient only after opening.
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', g.id, 'kind', case when g.sender_id=auth.uid() or g.opened_at is not null
      then g.gift_kind else null end,
    'mine', g.sender_id=auth.uid(),
    'opened', g.opened_at is not null,
    'created_at', g.created_at
  ) order by g.created_at desc), '[]'::jsonb)
  into gifts from (
    select * from public.together_gifts where home_id=h.id
    order by created_at desc limit 60
  ) g;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', l.id, 'kind', l.kind, 'label', l.label,
    'amount', l.amount, 'mine', l.actor_id=auth.uid(),
    'created_at', l.created_at
  ) order by l.created_at desc), '[]'::jsonb)
  into history from (
    select * from public.together_ledger where home_id=h.id
    order by created_at desc limit 100
  ) l;

  return jsonb_build_object('projects',projects,'gifts',gifts,'ledger',history,'coins',h.coins);
end $$;

create or replace function public.together_propose(
  p_template text, p_title text default null, p_target integer default null
) returns uuid language plpgsql security definer set search_path = '' as $$
declare h public.homes; cost integer; name text; new_id uuid;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
  if not found or h.b is null then raise exception 'Pair with your partner first'; end if;
  if exists (select 1 from public.together_projects
             where home_id=h.id and status in ('proposed','funding','unlocked')) then
    raise exception 'Finish or cancel your current project first';
  end if;

  cost := case p_template
    when 'movie_kit' then 180 when 'cooking_kit' then 160
    when 'weekend_kit' then 140 when 'dream_trip' then 300
    when 'future_home' then 350 when 'shared_hobby' then 220
    when 'pet_day' then 90
    when 'wish' then case when p_target in (150,250,400) then p_target end
    else null end;
  name := case p_template
    when 'movie_kit' then 'Our Movie Night'
    when 'cooking_kit' then 'Cook Together'
    when 'weekend_kit' then 'Our Little Date'
    when 'dream_trip' then 'Our Dream Trip'
    when 'future_home' then 'One Day, Our Home'
    when 'shared_hobby' then 'Try Something New'
    when 'pet_day' then 'A Special Pet Day'
    when 'wish' then btrim(coalesce(p_title,'')) else null end;
  if cost is null or name is null or char_length(name) not between 3 and 60 then
    raise exception 'Choose a valid project and heart target';
  end if;
  insert into public.together_projects(home_id, proposed_by,template_id,title,price)
    values (h.id,auth.uid(),p_template,name,cost) returning id into new_id;
  return new_id;
end $$;

create or replace function public.together_decide(p_id uuid, p_approve boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare h public.homes; p public.together_projects;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
  if not found or h.b is null then raise exception 'Pair first'; end if;
  select * into p from public.together_projects where id=p_id and home_id=h.id for update;
  if not found or p.status<>'proposed' then raise exception 'Proposal no longer available'; end if;
  if p.proposed_by=auth.uid() then raise exception 'Your partner must decide'; end if;
  update public.together_projects set
    status=case when p_approve is true then 'funding' else 'declined' end,
    approved_by=case when p_approve is true then auth.uid() else null end,
    updated_at=now() where id=p.id;
end $$;

create or replace function public.together_cancel(p_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare h public.homes; p public.together_projects;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
  if not found then raise exception 'No home found'; end if;
  select * into p from public.together_projects where id=p_id and home_id=h.id for update;
  if not found then raise exception 'Project not found'; end if;
  if p.funded <> 0 or p.status not in ('proposed','funding') then
    raise exception 'Projects with contributed hearts cannot be cancelled';
  end if;
  update public.together_projects set status='cancelled',updated_at=now() where id=p.id;
end $$;

create or replace function public.together_contribute(p_id uuid, p_amount integer)
returns void language plpgsql security definer set search_path = '' as $$
declare h public.homes; p public.together_projects;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
  if not found or h.b is null then raise exception 'Pair first'; end if;
  select * into p from public.together_projects where id=p_id and home_id=h.id for update;
  if not found or p.status<>'funding' or p.approved_by is null then
    raise exception 'This project needs approval or is already funded';
  end if;
  if p_amount is null or p_amount<1 or p_amount > (p.price-p.funded) then
    raise exception 'Choose a contribution up to the remaining amount';
  end if;
  if h.coins < p_amount then raise exception 'Not enough shared hearts'; end if;
  update public.homes set coins=coins-p_amount where id=h.id;
  update public.together_projects set funded=funded+p_amount,
    status=case when funded+p_amount=price then 'unlocked' else 'funding' end,
    updated_at=now() where id=p.id;
  insert into public.together_ledger(home_id,actor_id,project_id,kind,label,amount)
    values(h.id,auth.uid(),p.id,'contribution',p.title,p_amount);
end $$;

create or replace function public.together_vote(p_id uuid, p_choices jsonb)
returns void language plpgsql security definer set search_path = '' as $$
declare h public.homes; p public.together_projects; expected text[];
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
  if not found or h.b is null then raise exception 'Pair first'; end if;
  select * into p from public.together_projects where id=p_id and home_id=h.id for update;
  if not found or p.status<>'unlocked' or p.template_id not in
      ('movie_kit','cooking_kit','weekend_kit') then raise exception 'This date kit is not available'; end if;
  if jsonb_typeof(p_choices) is distinct from 'object' or
     (select count(*) from jsonb_object_keys(p_choices)) <> 3 then
    raise exception 'Complete all three date choices';
  end if;
  if p.template_id='movie_kit' then
    if (((p_choices->>'genre')=any(array['Comedy','Romance','Mystery'])
      and (p_choices->>'snack')=any(array['Popcorn','Pizza','Fruit'])
      and (p_choices->>'time')=any(array['Tonight','Weekend','Someday']))) is distinct from true then
      raise exception 'Invalid movie date choices'; end if;
  elsif p.template_id='cooking_kit' then
    if (((p_choices->>'cuisine')=any(array['Italian','Asian','Comfort'])
      and (p_choices->>'dish')=any(array['Pasta','Noodles','Tacos'])
      and (p_choices->>'mood')=any(array['Teamwork','Surprise','Challenge']))) is distinct from true then
      raise exception 'Invalid cooking date choices'; end if;
  else
    if (((p_choices->>'spot')=any(array['Park','Cafe','Home'])
      and (p_choices->>'activity')=any(array['Walk','Game','Movie'])
      and (p_choices->>'vibe')=any(array['Relaxed','Adventurous','Romantic']))) is distinct from true then
      raise exception 'Invalid little date choices'; end if;
  end if;
  if h.a=auth.uid() then
    if p.a_vote is not null then raise exception 'You already submitted your plan'; end if;
    update public.together_projects set a_vote=p_choices,
      status=case when b_vote is not null then 'completed' else status end,
      completed_at=case when b_vote is not null then now() else completed_at end,
      updated_at=now() where id=p.id;
  else
    if p.b_vote is not null then raise exception 'You already submitted your plan'; end if;
    update public.together_projects set b_vote=p_choices,
      status=case when a_vote is not null then 'completed' else status end,
      completed_at=case when a_vote is not null then now() else completed_at end,
      updated_at=now() where id=p.id;
  end if;
end $$;

create or replace function public.together_finish(p_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare h public.homes; p public.together_projects;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
  if not found or h.b is null then raise exception 'Pair first'; end if;
  select * into p from public.together_projects where id=p_id and home_id=h.id for update;
  if not found or p.status<>'unlocked' or p.template_id in
      ('movie_kit','cooking_kit','weekend_kit') then
    raise exception 'Only funded wishlist goals can be marked complete'; end if;
  update public.together_projects set
    a_done=case when h.a=auth.uid() then true else a_done end,
    b_done=case when h.b=auth.uid() then true else b_done end,
    status=case when (a_done or h.a=auth.uid()) and (b_done or h.b=auth.uid())
      then 'completed' else status end,
    completed_at=case when (a_done or h.a=auth.uid()) and (b_done or h.b=auth.uid())
      then now() else completed_at end,
    updated_at=now() where id=p.id;
end $$;

create or replace function public.together_send_gift(p_kind text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare h public.homes; cost integer; title text; target uuid; new_id uuid;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  select * into h from public.homes where a=auth.uid() or b=auth.uid() for update;
  if not found or h.b is null then raise exception 'Pair first'; end if;
  cost:=case p_kind when 'hug' then 15 when 'sparkle' then 30 when 'bouquet' then 50 end;
  title:=case p_kind when 'hug' then 'Virtual hug'
    when 'sparkle' then 'Pocket of starlight' when 'bouquet' then 'Flower bouquet' end;
  if cost is null then raise exception 'Unknown gift'; end if;
  if h.coins<cost then raise exception 'Not enough shared hearts'; end if;
  if (select count(*) from public.together_gifts
      where home_id=h.id and sender_id=auth.uid()
      and created_at>now()-interval '24 hours')>=5 then
    raise exception 'You have sent five little surprises today';
  end if;
  target:=case when h.a=auth.uid() then h.b else h.a end;
  update public.homes set coins=coins-cost where id=h.id;
  insert into public.together_gifts(home_id,sender_id,recipient_id,gift_kind)
    values(h.id,auth.uid(),target,p_kind) returning id into new_id;
  -- The label is deliberately generic so a surprise isn't revealed in history.
  insert into public.together_ledger(home_id,actor_id,kind,label,amount)
    values(h.id,auth.uid(),'gift','A little surprise',cost);
  return new_id;
end $$;

create or replace function public.together_open_gift(p_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  update public.together_gifts set opened_at=now()
   where id=p_id and recipient_id=auth.uid() and opened_at is null
   and exists(select 1 from public.homes h where h.id=home_id
     and (h.a=auth.uid() or h.b=auth.uid()));
  if not found then raise exception 'Gift not available or already opened'; end if;
end $$;

revoke execute on function public.together_get() from public,anon;
revoke execute on function public.together_propose(text,text,integer) from public,anon;
revoke execute on function public.together_decide(uuid,boolean) from public,anon;
revoke execute on function public.together_cancel(uuid) from public,anon;
revoke execute on function public.together_contribute(uuid,integer) from public,anon;
revoke execute on function public.together_vote(uuid,jsonb) from public,anon;
revoke execute on function public.together_finish(uuid) from public,anon;
revoke execute on function public.together_send_gift(text) from public,anon;
revoke execute on function public.together_open_gift(uuid) from public,anon;

grant execute on function public.together_get() to authenticated;
grant execute on function public.together_propose(text,text,integer) to authenticated;
grant execute on function public.together_decide(uuid,boolean) to authenticated;
grant execute on function public.together_cancel(uuid) to authenticated;
grant execute on function public.together_contribute(uuid,integer) to authenticated;
grant execute on function public.together_vote(uuid,jsonb) to authenticated;
grant execute on function public.together_finish(uuid) to authenticated;
grant execute on function public.together_send_gift(text) to authenticated;
grant execute on function public.together_open_gift(uuid) to authenticated;
