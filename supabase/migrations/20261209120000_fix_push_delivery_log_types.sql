-- push_events.attempts is smallint, so the log function's declared int column
-- did not match and every call failed with "structure of query does not match
-- function result type". Cast it (and the name columns) explicitly.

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
         e.status_reason, e.attempts::int, e.send_after, e.campaign_id, c.title,
         e.user_id,
         coalesce(nullif(q.handle::text, ''), nullif(q.display_name::text, ''), 'Traveller')
  from public.push_events e
  left join public.push_campaigns c on c.id = e.campaign_id
  left join public.quest_public_profiles q on q.user_id = e.user_id
  where (p_status is null or e.status = p_status)
    and (p_kind is null or e.kind = p_kind)
    and (p_campaign is null or e.campaign_id = p_campaign)
    and (p_before is null or e.created_at < p_before)
    and (v_search is null
         or q.handle::text ilike '%' || v_search || '%'
         or q.display_name::text ilike '%' || v_search || '%'
         or e.user_id::text like v_search || '%')
  order by e.created_at desc
  limit v_limit;
end;
$$;

revoke all on function public.push_delivery_log_dashboard(text, text, text, uuid, int, timestamptz) from public, anon;
grant execute on function public.push_delivery_log_dashboard(text, text, text, uuid, int, timestamptz) to authenticated;
