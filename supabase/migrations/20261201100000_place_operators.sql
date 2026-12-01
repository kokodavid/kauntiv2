-- Place operators (MVP): travel agencies, guides, transfers and stays that an
-- admin registers, with the services they offer, shown to app users on place
-- and county pages. Contact only: no payments, booking or operator login.
--
-- Plan: claude/operators-mvp-build-plan.md. Off by default behind the
-- 'place_operators' flag; every app read returns an empty list while it is off.
--
-- The allowed flag keys are the union of every flag so far, so applying this
-- in any order never drops a key another migration added.

alter table public.app_feature_flags
  drop constraint if exists app_feature_flags_feature_key_check;
alter table public.app_feature_flags add constraint app_feature_flags_feature_key_check
  check (feature_key in (
    'county_news', 'public_trips_read', 'public_trips_publish',
    'place_photos', 'push_broadcasts', 'place_check_ins', 'ads', 'billing',
    'trip_plans', 'trip_plan_invites', 'trip_plan_links', 'passport_share',
    'place_operators'
  ));
insert into public.app_feature_flags (feature_key, enabled)
values ('place_operators', false)
on conflict (feature_key) do nothing;

create or replace function public.set_place_operators_enabled_dashboard(
  p_enabled boolean
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  if p_enabled is null then
    raise exception 'Enabled value is required' using errcode = '22004';
  end if;
  insert into public.app_feature_flags (feature_key, enabled, updated_at, updated_by)
  values ('place_operators', p_enabled, now(), auth.uid())
  on conflict (feature_key) do update
  set enabled = excluded.enabled,
      updated_at = excluded.updated_at,
      updated_by = excluded.updated_by;
  return p_enabled;
end;
$$;

revoke execute on function public.set_place_operators_enabled_dashboard(boolean)
  from public, anon;
grant execute on function public.set_place_operators_enabled_dashboard(boolean)
  to authenticated;

-- Tables --------------------------------------------------------------------
create table if not exists public.place_operators (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 2 and 120),
  kind text not null
    check (kind in ('agency', 'guide', 'transfer', 'accommodation')),
  description text check (description is null or char_length(description) <= 600),
  phone text check (phone is null or char_length(phone) <= 32),
  whatsapp text check (whatsapp is null or char_length(whatsapp) <= 32),
  website text check (website is null or char_length(website) <= 300),
  licence_number text check (licence_number is null or char_length(licence_number) <= 80),
  licence_body text check (licence_body is null or char_length(licence_body) <= 120),
  logo_path text check (logo_path is null or char_length(logo_path) <= 300),
  verified boolean not null default false,
  verified_at timestamptz,
  verified_by uuid references auth.users (id) on delete set null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.place_operator_services (
  id uuid primary key default gen_random_uuid(),
  operator_id uuid not null references public.place_operators (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 2 and 120),
  summary text check (summary is null or char_length(summary) <= 280),
  details text check (details is null or char_length(details) <= 2000),
  service_type text not null default 'other'
    check (service_type in (
      'day_trip', 'weekend_trip', 'multi_day', 'transfer', 'stay', 'guide', 'other'
    )),
  price_from_kes integer check (price_from_kes is null or price_from_kes >= 0),
  price_note text check (price_note is null or char_length(price_note) <= 80),
  duration_text text check (duration_text is null or char_length(duration_text) <= 60),
  includes text[] not null default '{}'
    check (coalesce(array_length(includes, 1), 0) <= 12),
  cover_image_path text check (cover_image_path is null or char_length(cover_image_path) <= 300),
  published boolean not null default false,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists place_operator_services_operator_idx
  on public.place_operator_services (operator_id);

create table if not exists public.place_operator_service_links (
  id uuid primary key default gen_random_uuid(),
  service_id uuid not null references public.place_operator_services (id) on delete cascade,
  county_id smallint references public.counties (id) on delete cascade,
  place_id uuid references public.places (id) on delete cascade,
  featured_until date,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  -- A link points at exactly one of a county or a place.
  check ((county_id is null) <> (place_id is null))
);
create unique index if not exists place_operator_links_county_uidx
  on public.place_operator_service_links (service_id, county_id)
  where county_id is not null;
create unique index if not exists place_operator_links_place_uidx
  on public.place_operator_service_links (service_id, place_id)
  where place_id is not null;
create index if not exists place_operator_links_place_idx
  on public.place_operator_service_links (place_id) where place_id is not null;
create index if not exists place_operator_links_county_idx
  on public.place_operator_service_links (county_id) where county_id is not null;

create table if not exists public.place_operator_taps (
  id uuid primary key default gen_random_uuid(),
  operator_id uuid not null references public.place_operators (id) on delete cascade,
  service_id uuid references public.place_operator_services (id) on delete set null,
  kind text not null check (kind in ('whatsapp', 'call', 'web')),
  surface text not null check (surface in ('place', 'county')),
  user_id uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists place_operator_taps_operator_idx
  on public.place_operator_taps (operator_id, created_at desc);

-- No direct access: RPCs only.
alter table public.place_operators enable row level security;
alter table public.place_operator_services enable row level security;
alter table public.place_operator_service_links enable row level security;
alter table public.place_operator_taps enable row level security;
revoke all on public.place_operators from public, anon, authenticated;
revoke all on public.place_operator_services from public, anon, authenticated;
revoke all on public.place_operator_service_links from public, anon, authenticated;
revoke all on public.place_operator_taps from public, anon, authenticated;

-- Images --------------------------------------------------------------------
-- Public bucket for logos and cover photos. Read is public; write is limited
-- to owners and admins (the dashboard).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'operator-images', 'operator-images', true, 1048576,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = true,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Admins can upload operator images" on storage.objects;
create policy "Admins can upload operator images"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'operator-images'
    and public.current_admin_role() in ('owner', 'admin')
  );
drop policy if exists "Admins can update operator images" on storage.objects;
create policy "Admins can update operator images"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'operator-images'
    and public.current_admin_role() in ('owner', 'admin')
  );
drop policy if exists "Admins can delete operator images" on storage.objects;
create policy "Admins can delete operator images"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'operator-images'
    and public.current_admin_role() in ('owner', 'admin')
  );

-- App reads -----------------------------------------------------------------
-- Visible = operator verified and active, service published, link not expired.
-- Public fields only: no licence details beyond a "licensed" flag.
create or replace function public.place_operators_payload(
  p_place_id uuid,
  p_county_id smallint
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if not exists (
    select 1 from public.app_feature_flags
    where feature_key = 'place_operators' and enabled
  ) then
    return '[]'::jsonb;
  end if;

  -- One row per service (a service linked to both a place and its county is
  -- shown once, at its best sort order), then one row per operator.
  select coalesce(jsonb_agg(op order by op_sort, op_name), '[]'::jsonb)
  into v_result
  from (
    select
      o.name as op_name,
      min(v.link_sort) as op_sort,
      jsonb_build_object(
        'id', o.id,
        'name', o.name,
        'kind', o.kind,
        'description', o.description,
        'phone', o.phone,
        'whatsapp', o.whatsapp,
        'website', o.website,
        'licensed', o.licence_number is not null,
        'logo_path', o.logo_path,
        'services', jsonb_agg(
          jsonb_build_object(
            'id', s.id,
            'title', s.title,
            'summary', s.summary,
            'details', s.details,
            'service_type', s.service_type,
            'price_from_kes', s.price_from_kes,
            'price_note', s.price_note,
            'duration_text', s.duration_text,
            'includes', s.includes,
            'cover_image_path', s.cover_image_path
          )
          order by v.link_sort, s.sort_order, s.title
        )
      ) as op
    from (
      select l.service_id, min(l.sort_order) as link_sort
      from public.place_operator_service_links l
      where (l.featured_until is null or l.featured_until >= current_date)
        and (
          (p_place_id is not null and l.place_id = p_place_id)
          or (p_county_id is not null and l.county_id = p_county_id)
        )
      group by l.service_id
    ) v
    join public.place_operator_services s on s.id = v.service_id
    join public.place_operators o on o.id = s.operator_id
    where o.verified and o.active and s.published
    group by o.id
  ) grouped;

  return v_result;
end;
$$;

revoke execute on function public.place_operators_payload(uuid, smallint)
  from public, anon, authenticated;

create or replace function public.get_place_operators_for_place(p_place_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  -- A place also shows services linked to its county.
  select public.place_operators_payload(
    p_place_id,
    (select county_id from public.places where id = p_place_id)
  );
$$;

create or replace function public.get_place_operators_for_county(p_county_id smallint)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select public.place_operators_payload(null, p_county_id);
$$;

revoke execute on function public.get_place_operators_for_place(uuid)
  from public;
revoke execute on function public.get_place_operators_for_county(smallint)
  from public;
grant execute on function public.get_place_operators_for_place(uuid)
  to anon, authenticated;
grant execute on function public.get_place_operators_for_county(smallint)
  to anon, authenticated;

-- Tap logging: never raises for a normal call, rate limited per user, service
-- and kind (one tap per minute) so a stuck button cannot flood the table.
create or replace function public.log_place_operator_tap(
  p_operator_id uuid,
  p_service_id uuid,
  p_kind text,
  p_surface text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null
     or p_kind not in ('whatsapp', 'call', 'web')
     or p_surface not in ('place', 'county') then
    return false;
  end if;
  if not exists (
    select 1 from public.app_feature_flags
    where feature_key = 'place_operators' and enabled
  ) then
    return false;
  end if;
  if not exists (
    select 1 from public.place_operators where id = p_operator_id
  ) then
    return false;
  end if;
  if exists (
    select 1 from public.place_operator_taps
    where user_id = v_user
      and operator_id = p_operator_id
      and service_id is not distinct from p_service_id
      and kind = p_kind
      and created_at > now() - interval '1 minute'
  ) then
    return false;
  end if;
  insert into public.place_operator_taps (
    operator_id, service_id, kind, surface, user_id
  ) values (p_operator_id, p_service_id, p_kind, p_surface, v_user);
  return true;
end;
$$;

revoke execute on function public.log_place_operator_tap(uuid, uuid, text, text)
  from public, anon;
grant execute on function public.log_place_operator_tap(uuid, uuid, text, text)
  to authenticated;

-- Dashboard -----------------------------------------------------------------
-- Owners and admins manage everything; editors may read.
create or replace function public.list_place_operators_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin', 'editor'), false) is not true then
    raise exception 'Dashboard access required' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(
      to_jsonb(o) || jsonb_build_object(
        'services', coalesce((
          select jsonb_agg(
            to_jsonb(s) || jsonb_build_object(
              'links', coalesce((
                select jsonb_agg(jsonb_build_object(
                  'id', l.id,
                  'county_id', l.county_id,
                  'place_id', l.place_id,
                  'place_name', p.name,
                  'county_name', coalesce(c.name, pc.name),
                  'featured_until', l.featured_until,
                  'sort_order', l.sort_order
                ) order by l.sort_order, l.created_at)
                from public.place_operator_service_links l
                left join public.places p on p.id = l.place_id
                left join public.counties c on c.id = l.county_id
                left join public.counties pc on pc.id = p.county_id
                where l.service_id = s.id
              ), '[]'::jsonb)
            )
            order by s.sort_order, s.created_at
          )
          from public.place_operator_services s
          where s.operator_id = o.id
        ), '[]'::jsonb),
        'taps_30d', (
          select count(*) from public.place_operator_taps t
          where t.operator_id = o.id and t.created_at > now() - interval '30 days'
        )
      )
      order by o.created_at desc
    )
    from public.place_operators o
  ), '[]'::jsonb);
end;
$$;

create or replace function public.upsert_place_operator_dashboard(p_operator jsonb)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid := nullif(p_operator ->> 'id', '')::uuid;
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  if v_id is null then
    insert into public.place_operators (
      name, kind, description, phone, whatsapp, website,
      licence_number, licence_body, logo_path, active
    ) values (
      p_operator ->> 'name',
      coalesce(p_operator ->> 'kind', 'agency'),
      nullif(btrim(p_operator ->> 'description'), ''),
      nullif(btrim(p_operator ->> 'phone'), ''),
      nullif(btrim(p_operator ->> 'whatsapp'), ''),
      nullif(btrim(p_operator ->> 'website'), ''),
      nullif(btrim(p_operator ->> 'licence_number'), ''),
      nullif(btrim(p_operator ->> 'licence_body'), ''),
      nullif(btrim(p_operator ->> 'logo_path'), ''),
      coalesce((p_operator ->> 'active')::boolean, true)
    )
    returning id into v_id;
  else
    update public.place_operators set
      name = coalesce(p_operator ->> 'name', name),
      kind = coalesce(p_operator ->> 'kind', kind),
      description = nullif(btrim(p_operator ->> 'description'), ''),
      phone = nullif(btrim(p_operator ->> 'phone'), ''),
      whatsapp = nullif(btrim(p_operator ->> 'whatsapp'), ''),
      website = nullif(btrim(p_operator ->> 'website'), ''),
      licence_number = nullif(btrim(p_operator ->> 'licence_number'), ''),
      licence_body = nullif(btrim(p_operator ->> 'licence_body'), ''),
      logo_path = nullif(btrim(p_operator ->> 'logo_path'), ''),
      active = coalesce((p_operator ->> 'active')::boolean, active),
      updated_at = now()
    where id = v_id;
    if not found then
      raise exception 'Operator not found' using errcode = 'P0002';
    end if;
  end if;
  return v_id;
end;
$$;

create or replace function public.set_place_operator_verified_dashboard(
  p_operator_id uuid,
  p_verified boolean
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  update public.place_operators set
    verified = coalesce(p_verified, false),
    verified_at = case when p_verified then now() else null end,
    verified_by = case when p_verified then auth.uid() else null end,
    updated_at = now()
  where id = p_operator_id;
  if not found then
    raise exception 'Operator not found' using errcode = 'P0002';
  end if;
  return coalesce(p_verified, false);
end;
$$;

create or replace function public.upsert_place_operator_service_dashboard(
  p_service jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid := nullif(p_service ->> 'id', '')::uuid;
  v_includes text[] := coalesce(
    (select array_agg(btrim(x)) from jsonb_array_elements_text(
      coalesce(p_service -> 'includes', '[]'::jsonb)) as x
     where btrim(x) <> ''),
    '{}'
  );
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  if v_id is null then
    insert into public.place_operator_services (
      operator_id, title, summary, details, service_type, price_from_kes,
      price_note, duration_text, includes, cover_image_path, published, sort_order
    ) values (
      (p_service ->> 'operator_id')::uuid,
      p_service ->> 'title',
      nullif(btrim(p_service ->> 'summary'), ''),
      nullif(btrim(p_service ->> 'details'), ''),
      coalesce(p_service ->> 'service_type', 'other'),
      nullif(p_service ->> 'price_from_kes', '')::integer,
      nullif(btrim(p_service ->> 'price_note'), ''),
      nullif(btrim(p_service ->> 'duration_text'), ''),
      v_includes,
      nullif(btrim(p_service ->> 'cover_image_path'), ''),
      coalesce((p_service ->> 'published')::boolean, false),
      coalesce((p_service ->> 'sort_order')::integer, 0)
    )
    returning id into v_id;
  else
    update public.place_operator_services set
      title = coalesce(p_service ->> 'title', title),
      summary = nullif(btrim(p_service ->> 'summary'), ''),
      details = nullif(btrim(p_service ->> 'details'), ''),
      service_type = coalesce(p_service ->> 'service_type', service_type),
      price_from_kes = nullif(p_service ->> 'price_from_kes', '')::integer,
      price_note = nullif(btrim(p_service ->> 'price_note'), ''),
      duration_text = nullif(btrim(p_service ->> 'duration_text'), ''),
      includes = v_includes,
      cover_image_path = nullif(btrim(p_service ->> 'cover_image_path'), ''),
      published = coalesce((p_service ->> 'published')::boolean, published),
      sort_order = coalesce((p_service ->> 'sort_order')::integer, sort_order),
      updated_at = now()
    where id = v_id;
    if not found then
      raise exception 'Service not found' using errcode = 'P0002';
    end if;
  end if;
  return v_id;
end;
$$;

create or replace function public.delete_place_operator_service_dashboard(
  p_service_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  delete from public.place_operator_services where id = p_service_id;
  return found;
end;
$$;

-- Replace every link of a service in one call. Each link is
-- {county_id | place_id, featured_until?, sort_order?}.
create or replace function public.set_place_operator_service_links_dashboard(
  p_service_id uuid,
  p_links jsonb
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_link jsonb;
  v_count integer := 0;
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin'), false) is not true then
    raise exception 'Owner or admin access required' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.place_operator_services where id = p_service_id
  ) then
    raise exception 'Service not found' using errcode = 'P0002';
  end if;
  delete from public.place_operator_service_links where service_id = p_service_id;
  for v_link in select * from jsonb_array_elements(coalesce(p_links, '[]'::jsonb))
  loop
    insert into public.place_operator_service_links (
      service_id, county_id, place_id, featured_until, sort_order
    ) values (
      p_service_id,
      nullif(v_link ->> 'county_id', '')::smallint,
      nullif(v_link ->> 'place_id', '')::uuid,
      nullif(v_link ->> 'featured_until', '')::date,
      coalesce((v_link ->> 'sort_order')::integer, v_count)
    )
    on conflict do nothing;
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

create or replace function public.get_place_operator_stats_dashboard(
  p_operator_id uuid,
  p_days integer default 30
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_days integer := least(greatest(coalesce(p_days, 30), 1), 365);
begin
  if coalesce(public.current_admin_role() in ('owner', 'admin', 'editor'), false) is not true then
    raise exception 'Dashboard access required' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'days', v_days,
    'by_kind', coalesce((
      select jsonb_object_agg(kind, n) from (
        select kind, count(*) as n from public.place_operator_taps
        where operator_id = p_operator_id
          and created_at > now() - make_interval(days => v_days)
        group by kind
      ) k
    ), '{}'::jsonb),
    'by_service', coalesce((
      select jsonb_agg(jsonb_build_object(
        'service_id', service_id, 'title', title, 'taps', n
      ) order by n desc) from (
        select t.service_id, s.title, count(*) as n
        from public.place_operator_taps t
        left join public.place_operator_services s on s.id = t.service_id
        where t.operator_id = p_operator_id
          and t.created_at > now() - make_interval(days => v_days)
        group by t.service_id, s.title
      ) b
    ), '[]'::jsonb)
  );
end;
$$;

do $$
declare
  fn text;
begin
  foreach fn in array array[
    'list_place_operators_dashboard()',
    'upsert_place_operator_dashboard(jsonb)',
    'set_place_operator_verified_dashboard(uuid, boolean)',
    'upsert_place_operator_service_dashboard(jsonb)',
    'delete_place_operator_service_dashboard(uuid)',
    'set_place_operator_service_links_dashboard(uuid, jsonb)',
    'get_place_operator_stats_dashboard(uuid, integer)'
  ] loop
    execute format('revoke execute on function public.%s from public, anon', fn);
    execute format('grant execute on function public.%s to authenticated', fn);
  end loop;
end $$;
