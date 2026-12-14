-- The signed-in person's place on the Kenya board, for Profile's rank chip.
-- Same ordering as the dashboard leaderboard: explored counties, then all
-- counties reached, then who got there first. Returns only the caller's own
-- number (never other people, never the total), and null when they have fewer
-- than 3 explored counties, have turned leaderboards off, or are a hidden/test account.
create or replace function public.profile_kenya_rank()
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  with evidence as (
    select e.user_id, e.county_id, e.entered_at as at, e.outcome = 'explored' as explored
      from public.county_visit_events e
     where e.source <> 'dev_seed' and e.outcome in ('explored', 'passed_through')
    union all
    select v.user_id, v.county_id, v.entered_at, v.state = 'explored'
      from public.county_visits v
     where v.state in ('explored', 'passed_through')
       and not exists (select 1 from public.county_visit_events e
                        where e.user_id = v.user_id and e.county_id = v.county_id)
  ),
  coverage as (
    select user_id, county_id, min(at) as first_at, bool_or(explored) as explored
      from evidence group by user_id, county_id
  ),
  leaders as (
    select c.user_id, count(*) as total,
           count(*) filter (where c.explored) as explored,
           max(c.first_at) as achieved_at
      from coverage c
      join public.profiles p on p.id = c.user_id
     where p.show_on_leaderboards
       and c.user_id = any(public.dashboard_metric_users())
     group by c.user_id
    having count(*) filter (where c.explored) > 2
  ),
  ranked as (
    select user_id,
           row_number() over (order by explored desc, total desc, achieved_at, user_id)::integer as rank
      from leaders
  )
  select r.rank from ranked r where r.user_id = auth.uid();
$$;

revoke all on function public.profile_kenya_rank() from public, anon;
grant execute on function public.profile_kenya_rank() to authenticated;
