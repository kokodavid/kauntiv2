-- People (not phones) the app can reach with notifications, split by how
-- recently they opened the app, platform and build. Aggregates only, so any
-- dashboard role may read it. Uses production devices; on a project with none
-- (dev) it falls back to every device.

create or replace function public.push_reach_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  perform public.push_require_draft_role();

  with d as (
    select * from public.push_devices
    where flavor = 'prod'
       or not exists (select 1 from public.push_devices where flavor = 'prod')
  ), latest as (
    select distinct on (user_id) user_id, platform, app_version, last_seen_at
    from d order by user_id, last_seen_at desc
  ), perm as (
    select user_id, bool_or(os_permission is distinct from 'denied') as can_push
    from d group by user_id
  ), people as (
    select l.user_id, l.platform, coalesce(l.app_version, 'unknown') as app_version, l.last_seen_at,
           (p.can_push and coalesce(pr.notify_announcements, true)) as reachable
    from latest l
    join perm p using (user_id)
    left join public.profiles pr on pr.id = l.user_id
  )
  select jsonb_build_object(
    'people', count(*),
    'reachable', count(*) filter (where reachable),
    'not_reachable', count(*) filter (where not reachable),
    'active_7d', count(*) filter (where reachable and last_seen_at > now() - interval '7 days'),
    'away_8_30d', count(*) filter (where reachable and last_seen_at <= now() - interval '7 days'
                                      and last_seen_at > now() - interval '30 days'),
    'dormant_30d', count(*) filter (where reachable and last_seen_at <= now() - interval '30 days'),
    'by_platform', coalesce((select jsonb_object_agg(platform, n) from (
        select platform, count(*) n from people where reachable group by 1) s), '{}'::jsonb),
    'by_version', coalesce((select jsonb_object_agg(app_version, n) from (
        select app_version, count(*) n from people where reachable group by 1) s), '{}'::jsonb)
  ) into v from people;

  return v;
end;
$$;

revoke all on function public.push_reach_dashboard() from public, anon;
grant execute on function public.push_reach_dashboard() to authenticated;
