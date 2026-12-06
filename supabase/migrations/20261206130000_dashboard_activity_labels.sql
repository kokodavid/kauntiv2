-- Dashboard: say exactly which action made someone "active", and give each
-- person an activity timeline. Adds a trailing `source` column to the shared
-- action feed (existing first three columns and callers are unchanged).

drop function if exists public.dashboard_metric_actions(uuid[], timestamptz);
create function public.dashboard_metric_actions(p_users uuid[], p_to timestamptz)
returns table (user_id uuid, at timestamptz, kind text, source text)
language sql stable security definer set search_path = ''
as $$
  select e.user_id, e.entered_at, 'travel', 'county_entry' from public.county_visit_events e
   where e.user_id = any(p_users) and e.source <> 'dev_seed' and e.entered_at < p_to
  union all
  select t.user_id, t.ended_at, 'travel', 'trip' from public.dashboard_metric_trips(p_users, p_to) t
  union all
  select p.owner_id, greatest(p.created_at, coalesce(p.updated_at, p.created_at)), 'other', 'plan'
    from public.trip_plans p where p.owner_id = any(p_users) and p.created_at < p_to
  union all
  select s.added_by, s.created_at, 'other', 'plan_stop' from public.trip_plan_stops s
   where s.added_by = any(p_users) and s.created_at < p_to
  union all
  select s.added_by, s.created_at, 'other', 'plan_place' from public.trip_plan_places s
   where s.added_by = any(p_users) and s.created_at < p_to
  union all
  select s.user_id, greatest(s.created_at, s.updated_at), 'other', 'saved_trip' from public.saved_trips s
   where s.user_id = any(p_users) and s.created_at < p_to
  union all
  select w.user_id, w.saved_at, 'other', 'saved_place' from public.wishlist_items w
   where w.user_id = any(p_users) and w.saved_at < p_to
  union all
  select s.user_id, s.created_at, 'other', 'photo' from public.place_photo_submissions s
   where s.user_id = any(p_users) and s.created_at < p_to
  union all
  select c.user_id, c.checked_in_at, 'other', 'check_in' from public.place_check_ins c
   where c.user_id = any(p_users) and c.checked_in_at < p_to
  union all
  select pub.owner_id, r.submitted_at, 'other', 'public_trip'
    from public.public_trip_revisions r
    join public.public_trip_publications pub on pub.id = r.publication_id
   where pub.owner_id = any(p_users) and r.submitted_at is not null and r.submitted_at < p_to
  union all
  select s.user_id, s.created_at, 'other', 'place_suggestion' from public.place_suggestions s
   where s.user_id = any(p_users) and s.created_at < p_to;
$$;

drop function if exists public.dashboard_metric_states(uuid[]);
create function public.dashboard_metric_states(p_users uuid[])
returns table (
  user_id uuid, state text, last_action_at timestamptz, created_at timestamptz,
  last_action_source text, last_travel_at timestamptz
)
language sql stable security definer set search_path = ''
as $$
  with acts as (
    select a.user_id, max(a.at) as last_any,
      max(a.at) filter (where a.kind = 'travel') as last_travel,
      (array_agg(a.source order by a.at desc))[1] as last_source
    from public.dashboard_metric_actions(p_users, now()) a
    group by a.user_id
  )
  select p.id,
    case
      when a.last_travel >= now() - interval '30 days' then 'travelling'
      when a.last_any >= now() - interval '30 days' then 'planning'
      when p.created_at >= now() - interval '14 days' then 'new'
      when a.last_travel is null then 'never_started'
      when a.last_any >= now() - interval '60 days' then 'at_risk'
      when a.last_any >= now() - interval '120 days' then 'dormant'
      else 'gone'
    end,
    a.last_any,
    p.created_at,
    a.last_source,
    a.last_travel
  from public.profiles p
  left join acts a on a.user_id = p.id
  where p.id = any(p_users);
$$;

revoke all on function public.dashboard_metric_actions(uuid[], timestamptz) from public, anon, authenticated;
revoke all on function public.dashboard_metric_states(uuid[]) from public, anon, authenticated;

drop function if exists public.dashboard_people_in_state(text);
create function public.dashboard_people_in_state(p_state text)
returns table (
  user_id uuid, name text, last_action_at timestamptz, signed_up_at timestamptz,
  last_action_source text, last_travel_at timestamptz
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  if p_state not in ('travelling', 'planning', 'new', 'never_started', 'at_risk', 'dormant', 'gone') then
    raise exception 'Unknown state' using errcode = '22023';
  end if;
  return query
  select s.user_id,
    coalesce(nullif(q.handle, ''), nullif(q.display_name, ''), 'Traveller'),
    s.last_action_at, s.created_at, s.last_action_source, s.last_travel_at
  from public.dashboard_metric_states(public.dashboard_metric_users()) s
  left join public.quest_public_profiles q on q.user_id = s.user_id
  where s.state = p_state
  order by s.last_action_at desc nulls last, s.created_at desc
  limit 500;
end;
$$;

revoke all on function public.dashboard_people_in_state(text) from public, anon;
grant execute on function public.dashboard_people_in_state(text) to authenticated;

-- One person's recent actions, newest first. Coming back into a county they
-- already have is not listed: each county shows once, at the first entry.
drop function if exists public.dashboard_user_activity(uuid, integer);
create or replace function public.dashboard_user_activity(p_user uuid, p_limit integer default 30)
returns table (at timestamptz, source text, kind text, detail text)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  return query
  with first_entries as (
    select distinct on (e.county_id) e.county_id, e.entered_at
    from public.county_visit_events e
    where e.user_id = p_user and e.source <> 'dev_seed'
    order by e.county_id, e.entered_at
  ),
  feed as (
    select a.at, a.source, a.kind, null::text as detail
    from public.dashboard_metric_actions(array[p_user], now()) a
    where a.source <> 'county_entry'
    union all
    select f.entered_at, 'county_entry', 'travel', c.name::text
    from first_entries f join public.counties c on c.id = f.county_id
  )
  select f.at, f.source, f.kind, f.detail from feed f
  order by f.at desc
  limit least(greatest(coalesce(p_limit, 30), 1), 100);
end;
$$;

revoke all on function public.dashboard_user_activity(uuid, integer) from public, anon;
grant execute on function public.dashboard_user_activity(uuid, integer) to authenticated;
