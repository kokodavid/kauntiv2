-- Read-only insight functions for the rebuilt dashboard Notifications area:
--   push_delivery_health_dashboard   queue, last send, and whether the minute
--                                    job's calls are being accepted
--   push_delivery_log_dashboard      every notification with who, status and why
-- Both are security definer and read only. The log names people, so it is
-- owner/admin only; the health summary has no personal data (any dashboard role).

create or replace function public.push_delivery_health_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_queue jsonb;
  v_recent jsonb;
  v_sched jsonb := jsonb_build_object('available', false);
begin
  perform public.push_require_draft_role();

  select jsonb_build_object(
    'waiting_now', count(*) filter (where status in ('queued', 'sending') and send_after <= now()),
    'held_for_later', count(*) filter (where status = 'queued' and send_after > now()),
    'oldest_waiting_minutes', coalesce(
      (extract(epoch from (now() - min(send_after) filter (
        where status in ('queued', 'sending') and send_after <= now()))) / 60)::int, 0)
  ) into v_queue
  from public.push_events
  where status in ('queued', 'sending');

  select jsonb_build_object(
    'last_sent_at', max(sent_at),
    'sent_24h', count(*) filter (where status = 'sent' and sent_at > now() - interval '24 hours'),
    'failed_24h', count(*) filter (where status = 'failed' and created_at > now() - interval '24 hours'),
    'skipped_24h', count(*) filter (where status = 'skipped' and created_at > now() - interval '24 hours'),
    'opened_24h', count(*) filter (where opened_at > now() - interval '24 hours')
  ) into v_recent
  from public.push_events
  where kind <> 'test' and created_at > now() - interval '7 days';

  -- Scheduled calls: pg_net keeps the answers of the minute jobs. A run of 401s
  -- here is exactly the "send-push is not authorised" failure. Optional: dev
  -- or a project without pg_net just reports available = false.
  begin
    execute $q$
      select jsonb_build_object(
        'available', true,
        'last_call_at', max(created),
        'last_status', (array_agg(status_code order by created desc))[1],
        'accepted_1h', count(*) filter (where status_code between 200 and 299),
        'rejected_1h', count(*) filter (where status_code in (401, 403)),
        'errors_1h', count(*) filter (where status_code >= 500 or status_code is null))
      from net._http_response
      where created > now() - interval '1 hour'
    $q$ into v_sched;
  exception when others then
    v_sched := jsonb_build_object('available', false);
  end;

  return jsonb_build_object('queue', v_queue, 'recent', v_recent, 'scheduler', v_sched, 'now', now());
end;
$$;

revoke all on function public.push_delivery_health_dashboard() from public, anon;
grant execute on function public.push_delivery_health_dashboard() to authenticated;

create or replace function public.push_delivery_log_dashboard(
  p_search text default null,
  p_status text default null,
  p_kind text default null,
  p_campaign uuid default null,
  p_limit int default 50,
  p_before timestamptz default null
)
returns table (
  id uuid,
  created_at timestamptz,
  sent_at timestamptz,
  opened_at timestamptz,
  kind text,
  delivery text,
  status text,
  status_reason text,
  attempts int,
  send_after timestamptz,
  campaign_id uuid,
  campaign_title text,
  user_id uuid,
  person text
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_limit int := least(greatest(coalesce(p_limit, 50), 1), 200);
  v_search text := nullif(btrim(p_search), '');
begin
  if coalesce(public.current_admin_role()::text in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  return query
  select e.id, e.created_at, e.sent_at, e.opened_at, e.kind, e.delivery, e.status,
         e.status_reason, e.attempts, e.send_after, e.campaign_id, c.title,
         e.user_id,
         coalesce(nullif(q.handle, ''), nullif(q.display_name, ''), 'Traveller')
  from public.push_events e
  left join public.push_campaigns c on c.id = e.campaign_id
  left join public.quest_public_profiles q on q.user_id = e.user_id
  where (p_status is null or e.status = p_status)
    and (p_kind is null or e.kind = p_kind)
    and (p_campaign is null or e.campaign_id = p_campaign)
    and (p_before is null or e.created_at < p_before)
    and (v_search is null
         or q.handle ilike '%' || v_search || '%'
         or q.display_name ilike '%' || v_search || '%'
         or e.user_id::text like v_search || '%')
  order by e.created_at desc
  limit v_limit;
end;
$$;

revoke all on function public.push_delivery_log_dashboard(text, text, text, uuid, int, timestamptz) from public, anon;
grant execute on function public.push_delivery_log_dashboard(text, text, text, uuid, int, timestamptz) to authenticated;
