-- Private community intake. Edge functions authenticate users, validate/re-encode
-- photos and call service-only writes. No suggestion ever awards a check-in.
begin;

-- Preserve every key in the installed constraint rather than replacing its union.
do $$
declare definition text;
begin
  select pg_get_constraintdef(oid) into definition from pg_constraint
  where conrelid = 'public.app_feature_flags'::regclass
    and conname = 'app_feature_flags_feature_key_check';
  if definition is not null then
    alter table public.app_feature_flags drop constraint app_feature_flags_feature_key_check;
    execute 'alter table public.app_feature_flags add constraint app_feature_flags_feature_key_check check (('
      || substr(definition, 7) || ') or feature_key = ''place_suggestions'')';
  end if;
  select pg_get_constraintdef(oid) into definition from pg_constraint
  where conrelid = 'public.places'::regclass and conname = 'places_content_origin_check';
  if definition is not null then
    alter table public.places drop constraint places_content_origin_check;
    execute 'alter table public.places add constraint places_content_origin_check check (('
      || substr(definition, 7) || ') or content_origin = ''user_suggestion'')';
  end if;
end $$;
insert into public.app_feature_flags(feature_key, enabled)
values ('place_suggestions', false) on conflict do nothing;

create table if not exists public.place_suggestions (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 3 and 120),
  type text not null references public.place_types(key),
  county_id smallint not null references public.counties(id),
  note text check (char_length(note) <= 280),
  location_help text check (char_length(location_help) <= 500),
  -- A Google Maps share link: the fastest way for a reviewer to find the place.
  map_link text check (map_link is null or (char_length(map_link) <= 500
    and map_link ~* '^https://(www\.)?(maps\.google\.[a-z.]+|google\.[a-z.]+/maps|maps\.app\.goo\.gl|goo\.gl/maps)(/|\?|$)')),
  photo_path text not null unique,
  thumb_path text not null unique,
  width integer not null check (width between 1 and 1600),
  height integer not null check (height between 1 and 1600),
  content_hash text not null check (content_hash ~ '^[0-9a-f]{64}$'),
  submit_lat double precision,
  submit_lng double precision,
  submit_accuracy double precision,
  exif_lat double precision,
  exif_lng double precision,
  exif_taken_at text check (char_length(exif_taken_at) <= 40),
  signals jsonb not null default '{}',
  consent_version text not null default '2026-12-05',
  consented_at timestamptz not null default now(),
  status text not null default 'pending'
    check (status in ('pending','needs_location','approved','rejected','withdrawn')),
  reject_reason text,
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  verification_source text,
  published_place_id uuid references public.places(id) on delete set null,
  published_image_url text,
  dismissed_at timestamptz,
  result_seen_at timestamptz,
  created_at timestamptz not null default now(),
  check (greatest(width, height) >= 800),
  check ((submit_lat is null and submit_lng is null and submit_accuracy is null)
    or (submit_lat between -90 and 90 and submit_lng between -180 and 180
        and submit_accuracy between 0 and 150 and submit_lat is not null
        and submit_lng is not null and submit_accuracy is not null)),
  check ((exif_lat is null and exif_lng is null) or
    (exif_lat is not null and exif_lng is not null and exif_lat between -90 and 90
      and exif_lng between -180 and 180))
);
-- Re-runnable on a database that already has the first version of the table.
alter table public.place_suggestions add column if not exists map_link text;
do $$ begin
  if not exists (select 1 from pg_constraint
      where conrelid='public.place_suggestions'::regclass and conname='place_suggestions_map_link_check') then
    alter table public.place_suggestions add constraint place_suggestions_map_link_check
      check (map_link is null or (char_length(map_link) <= 500
        and map_link ~* '^https://(www\.)?(maps\.google\.[a-z.]+|google\.[a-z.]+/maps|maps\.app\.goo\.gl|goo\.gl/maps)(/|\?|$)'));
  end if;
end $$;
create index if not exists place_suggestions_queue on public.place_suggestions(status, created_at);
create index if not exists place_suggestions_user on public.place_suggestions(user_id, created_at desc);
create unique index if not exists place_suggestions_photo on public.place_suggestions(user_id, content_hash)
  where status in ('pending','needs_location','approved');
alter table public.place_suggestions enable row level security;
revoke all on public.place_suggestions from public, anon, authenticated;
grant all on public.place_suggestions to service_role;

-- Extra photos (slots 2-5). The cover photo and its hash stay on place_suggestions
-- so every existing check on the cover keeps working unchanged.
create table if not exists public.place_suggestion_photos (
  id uuid primary key default gen_random_uuid(),
  suggestion_id uuid not null references public.place_suggestions(id) on delete cascade,
  slot smallint not null check (slot between 2 and 5),
  photo_path text not null unique,
  thumb_path text not null unique,
  width integer not null check (width between 1 and 1600),
  height integer not null check (height between 1 and 1600),
  content_hash text not null check (content_hash ~ '^[0-9a-f]{64}$'),
  created_at timestamptz not null default now(),
  check (greatest(width, height) >= 800),
  unique (suggestion_id, slot),
  unique (suggestion_id, content_hash)
);
alter table public.place_suggestion_photos enable row level security;
revoke all on public.place_suggestion_photos from public, anon, authenticated;
grant all on public.place_suggestion_photos to service_role;

create table if not exists public.place_suggestion_review_events (
  id bigint generated always as identity primary key,
  suggestion_id uuid not null references public.place_suggestions(id) on delete cascade,
  reviewer_id uuid references auth.users(id) on delete set null,
  action text not null,
  reason text,
  created_at timestamptz not null default now()
);
alter table public.place_suggestion_review_events enable row level security;
revoke all on public.place_suggestion_review_events from public,anon,authenticated;
grant select on public.place_suggestion_review_events to service_role;

-- Outbox survives account deletion and covers interrupted upload/publication.
create table if not exists public.place_suggestion_file_cleanup (
  bucket text not null check (bucket in ('place-suggestion-photos','place-images')),
  path text not null,
  eligible_at timestamptz not null default (now() + interval '1 day'),
  primary key(bucket, path)
);
alter table public.place_suggestion_file_cleanup enable row level security;
revoke all on public.place_suggestion_file_cleanup from public, anon, authenticated;
grant all on public.place_suggestion_file_cleanup to service_role;

insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('place-suggestion-photos','place-suggestion-photos',false,8388608,array['image/jpeg'])
on conflict(id) do nothing;
-- Only the authenticated edge service writes canonical files. No user upload,
-- update or delete policy: evidence cannot change after server validation.
drop policy if exists "Read suggestion photos" on storage.objects;
create policy "Read suggestion photos" on storage.objects for select to authenticated using (
  bucket_id = 'place-suggestion-photos' and
  ((storage.foldername(name))[1] = auth.uid()::text
    or public.current_admin_role() in ('owner','admin','editor'))
);

create or replace function public.set_place_suggestions_enabled_dashboard(p_enabled boolean)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  if coalesce(public.current_admin_role() in ('owner','admin'),false) is not true then
    raise exception 'Admin access required' using errcode = '42501';
  end if;
  if p_enabled is null then raise exception 'invalid_input'; end if;
  update public.app_feature_flags set enabled=p_enabled, updated_at=now(), updated_by=auth.uid()
  where feature_key='place_suggestions';
  return p_enabled;
end $$;

-- Service-only: p_user comes from auth.getUser(), never from the request body.
create or replace function public.submit_place_suggestion(p_user uuid, p_id uuid, p_data jsonb)
returns jsonb language plpgsql security definer set search_path = public, extensions as $$
declare existing public.place_suggestions; duplicate_id uuid; matches jsonb;
  pin_lat double precision := (p_data->>'submit_lat')::double precision;
  pin_lng double precision := (p_data->>'submit_lng')::double precision;
  photo_lat double precision := (p_data->>'exif_lat')::double precision;
  photo_lng double precision := (p_data->>'exif_lng')::double precision;
  county smallint := (p_data->>'county_id')::smallint;
begin
  if p_user is null or p_id is null then raise exception 'Sign in' using errcode='42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_user::text, 127));
  select * into existing from public.place_suggestions where id=p_id;
  if found then
    if existing.user_id <> p_user then raise exception 'invalid_input'; end if;
    return jsonb_build_object('id',existing.id,'photo_path',existing.photo_path);
  end if;
  if not exists(select 1 from public.app_feature_flags where feature_key='place_suggestions' and enabled)
    then raise exception 'feature_off'; end if;
  if not public.has_chosen_username(p_user) then raise exception 'username_required'; end if;
  if p_data->>'consent_version' is distinct from '2026-12-05'
    or not exists(select 1 from public.place_types where key=p_data->>'type' and active)
    or not exists(select 1 from public.counties where id=county)
    or char_length(btrim(coalesce(p_data->>'name',''))) not between 3 and 120
    or (nullif(btrim(coalesce(p_data->>'map_link','')),'') is not null
        and btrim(p_data->>'map_link') !~* '^https://(www\.)?(maps\.google\.[a-z.]+|google\.[a-z.]+/maps|maps\.app\.goo\.gl|goo\.gl/maps)(/|\?|$)')
    then raise exception 'invalid_input'; end if;
  if (select count(*) from public.place_suggestions where user_id=p_user
      and status in ('pending','needs_location')) >= 3 then raise exception 'too_many_pending'; end if;
  if (select count(*) from public.place_suggestions where user_id=p_user
      and created_at > now()-interval '24 hours') >= 5 then raise exception 'daily_limit'; end if;
  if exists(select 1 from public.place_suggestions where user_id=p_user
      and content_hash=p_data->>'content_hash' and status in ('pending','needs_location','approved'))
    then raise exception 'duplicate_photo'; end if;
  if greatest((p_data->>'width')::int,(p_data->>'height')::int) < 800
    then raise exception 'image_too_small'; end if;
  if p_data->>'photo_path' not like p_user::text||'/'||p_id::text||'/%'
    or p_data->>'thumb_path' not like p_user::text||'/'||p_id::text||'/%'
    or not exists(select 1 from storage.objects where bucket_id='place-suggestion-photos' and name=p_data->>'photo_path')
    or not exists(select 1 from storage.objects where bucket_id='place-suggestion-photos' and name=p_data->>'thumb_path')
    then raise exception 'upload_missing'; end if;
  -- Names alone remain review hints: separate branches can have the same name.
  select id into duplicate_id from public.place_similar_core(p_data->>'name',pin_lat,pin_lng,150,null)
    where status='reviewed' and not archived and reason='both' and score >= 0.9 limit 1;
  if duplicate_id is not null then raise exception 'already_listed' using detail=duplicate_id::text; end if;
  select coalesce(jsonb_agg(to_jsonb(m)), '[]') into matches from
    (select * from public.place_similar_core(p_data->>'name',coalesce(pin_lat,photo_lat),
       coalesce(pin_lng,photo_lng),300,null) limit 3) m;
  insert into public.place_suggestions(id,user_id,name,type,county_id,note,location_help,map_link,
    photo_path,thumb_path,width,height,content_hash,submit_lat,submit_lng,submit_accuracy,
    exif_lat,exif_lng,exif_taken_at,signals)
  values(p_id,p_user,btrim(p_data->>'name'),p_data->>'type',county,p_data->>'note',p_data->>'location_help',
    nullif(btrim(coalesce(p_data->>'map_link','')),''),
    p_data->>'photo_path',p_data->>'thumb_path',(p_data->>'width')::int,(p_data->>'height')::int,
    p_data->>'content_hash',pin_lat,pin_lng,(p_data->>'submit_accuracy')::double precision,
    photo_lat,photo_lng,p_data->>'exif_taken_at',jsonb_build_object('matches',matches,
      'county_from_pin',(select id from public.place_ai_county_for_point(pin_lat,pin_lng)),
      'county_from_exif',(select id from public.place_ai_county_for_point(photo_lat,photo_lng))));
  return jsonb_build_object('id',p_id,'photo_path',p_data->>'photo_path');
end $$;

create or replace function public.my_place_suggestions()
returns jsonb language sql stable security definer set search_path=public as $$
  select coalesce(jsonb_agg(to_jsonb(r)), '[]') from (
    select s.id,s.name,s.type,s.county_id,c.name county_name,s.status,s.reject_reason,
      s.created_at,s.reviewed_at,s.note,s.location_help,
      (s.map_link is not null) has_map_link,s.map_link,
      case when s.status in ('pending','needs_location') then (
        select coalesce(jsonb_agg(x.thumb_path order by x.slot),'[]'::jsonb)
        from public.place_suggestion_photos x where x.suggestion_id=s.id) else '[]'::jsonb end extra_thumbs,
      1+(select count(*) from public.place_suggestion_photos x where x.suggestion_id=s.id)::int photo_count,
      -- The user's own cover thumbnail while the private file exists, then the public copy.
      case when s.status in ('pending','needs_location') then s.thumb_path end thumb_path,
      case when s.status='approved' then s.published_image_url end image_url,
      case when p.status='reviewed' and p.archived_at is null then p.id end published_place_id,
      (s.reviewed_at is not null and (s.result_seen_at is null or s.reviewed_at>s.result_seen_at)) unseen
    from public.place_suggestions s join public.counties c on c.id=s.county_id
    left join public.places p on p.id=s.published_place_id
    where s.user_id=auth.uid() and s.dismissed_at is null and s.status <> 'withdrawn'
      and (s.status <> 'rejected' or s.reviewed_at > now()-interval '30 days')
    order by s.created_at desc limit 50
  ) r;
$$;

-- Service-only: attaches one extra photo to the caller's open suggestion.
-- Retrying the same photo returns the stored one, so a lost response is safe.
create or replace function public.add_place_suggestion_photo(p_user uuid, p_id uuid, p_data jsonb)
returns jsonb language plpgsql security definer set search_path = public as $$
declare s public.place_suggestions; kept public.place_suggestion_photos;
  fresh public.place_suggestion_photos; next_slot smallint;
begin
  if p_user is null or p_id is null then raise exception 'Sign in' using errcode='42501'; end if;
  select * into s from public.place_suggestions where id=p_id and user_id=p_user for update;
  if not found then raise exception 'Suggestion unavailable' using errcode='42501'; end if;
  if s.status not in ('pending','needs_location') then raise exception 'invalid_input'; end if;
  if coalesce(p_data->>'content_hash','') !~ '^[0-9a-f]{64}$' then raise exception 'invalid_input'; end if;
  select * into kept from public.place_suggestion_photos
    where suggestion_id=p_id and content_hash=p_data->>'content_hash';
  if found then return jsonb_build_object('id',kept.id,'photo_path',kept.photo_path); end if;
  if s.content_hash = p_data->>'content_hash' or exists(
    select 1 from public.place_suggestions o where o.user_id=p_user and o.id<>p_id
      and o.content_hash=p_data->>'content_hash' and o.status in ('pending','needs_location','approved')
  ) then raise exception 'duplicate_photo'; end if;
  if (select count(*) from public.place_suggestion_photos where suggestion_id=p_id) >= 4 then
    raise exception 'too_many_photos'; end if;
  if greatest((p_data->>'width')::int,(p_data->>'height')::int) < 800
    or (p_data->>'width')::int > 1600 or (p_data->>'height')::int > 1600 then raise exception 'image_too_small'; end if;
  if p_data->>'photo_path' not like p_user::text||'/'||p_id::text||'/%'
    or p_data->>'thumb_path' not like p_user::text||'/'||p_id::text||'/%'
    or not exists(select 1 from storage.objects where bucket_id='place-suggestion-photos' and name=p_data->>'photo_path')
    or not exists(select 1 from storage.objects where bucket_id='place-suggestion-photos' and name=p_data->>'thumb_path')
  then raise exception 'upload_missing'; end if;
  select coalesce(max(slot),1)+1 into next_slot from public.place_suggestion_photos where suggestion_id=p_id;
  insert into public.place_suggestion_photos(suggestion_id,slot,photo_path,thumb_path,width,height,content_hash)
  values(p_id,next_slot,p_data->>'photo_path',p_data->>'thumb_path',(p_data->>'width')::int,
    (p_data->>'height')::int,p_data->>'content_hash') returning * into fresh;
  return jsonb_build_object('id',fresh.id,'photo_path',fresh.photo_path);
end $$;

create or replace function public.manage_my_place_suggestion(p_id uuid, p_action text)
returns void language plpgsql security definer set search_path=public as $$
declare s public.place_suggestions;
begin
  select * into s from public.place_suggestions where id=p_id and user_id=auth.uid() for update;
  if not found then raise exception 'Suggestion unavailable' using errcode='42501'; end if;
  if p_action='withdraw' and s.status in ('pending','needs_location') then
    update public.place_suggestions set status='withdrawn' where id=p_id;
    update public.place_suggestion_file_cleanup set eligible_at=now()
      where bucket='place-suggestion-photos' and (path in (s.photo_path,s.thumb_path)
        or path in (select photo_path from public.place_suggestion_photos where suggestion_id=p_id)
        or path in (select thumb_path from public.place_suggestion_photos where suggestion_id=p_id));
  elsif p_action='dismiss' and s.status='rejected' then
    update public.place_suggestions set dismissed_at=now() where id=p_id;
  elsif p_action='seen' then
    update public.place_suggestions set result_seen_at=now() where id=p_id;
  else raise exception 'Suggestion changed. Refresh and retry.'; end if;
end $$;

create or replace function public.list_place_suggestions_dashboard(p_status text default null)
returns jsonb language plpgsql stable security definer set search_path=public as $$
declare result jsonb;
begin
  if coalesce(public.current_admin_role() in ('owner','admin','editor'),false) is not true then
    raise exception 'Reviewer access required' using errcode='42501'; end if;
  select coalesce(jsonb_agg(to_jsonb(r)), '[]') into result from (
    select s.*, c.name county_name,q.handle,
      (select coalesce(jsonb_agg(jsonb_build_object('id',ph.id,'slot',ph.slot,'photo_path',ph.photo_path,
        'thumb_path',ph.thumb_path,'width',ph.width,'height',ph.height) order by ph.slot),'[]')
        from public.place_suggestion_photos ph where ph.suggestion_id=s.id) extra_photos
    from public.place_suggestions s
    join public.counties c on c.id=s.county_id
    left join public.quest_public_profiles q on q.user_id=s.user_id
    where s.status <> 'withdrawn' and (p_status is null or s.status=p_status)
    order by s.created_at limit 200
  ) r;
  return result;
end $$;

-- Finalization is service-only so callers cannot bypass image validation/copying.
-- p_reviewer is resolved by auth.getUser() in the edge function.
-- The first version had no p_extra argument; drop it so PostgREST never sees two overloads.
drop function if exists public.review_place_suggestion(uuid,uuid,text,jsonb,text,text,text);
create or replace function public.review_place_suggestion(p_id uuid,p_reviewer uuid,p_action text,
  p_place jsonb default '{}',p_image_url text default null,p_thumbnail_url text default null,p_reason text default null,
  p_extra jsonb default '[]')
returns jsonb language plpgsql security definer set search_path=public,extensions as $$
declare s public.place_suggestions; target uuid := gen_random_uuid(); handle text; duplicate_id uuid;
  latitude double precision := (p_place->>'lat')::double precision;
  longitude double precision := (p_place->>'lng')::double precision;
  county smallint := (p_place->>'county_id')::smallint;
begin
  if not exists(select 1 from public.admin_members where user_id=p_reviewer
    and status='active' and role in ('owner','admin','editor')) then
    raise exception 'Reviewer access required' using errcode='42501'; end if;
  select * into s from public.place_suggestions where id=p_id for update;
  if not found then raise exception 'Suggestion unavailable'; end if;
  if s.status='approved' and p_action='approve' then
    return jsonb_build_object('id',s.published_place_id,'image_url',s.published_image_url); end if;
  if s.status not in ('pending','needs_location') then raise exception 'Already reviewed'; end if;
  if p_action in ('reject','needs_location') then
    if char_length(btrim(coalesce(p_reason,''))) not between 1 and 500 then raise exception 'Reason required'; end if;
    update public.place_suggestions set status=case when p_action='reject' then 'rejected' else 'needs_location' end,
      reject_reason=p_reason,reviewed_by=p_reviewer,reviewed_at=now() where id=p_id;
  elsif p_action='approve' then
    if latitude is null or longitude is null or latitude not between -90 and 90 or longitude not between -180 and 180
      or county is null or (select id from public.place_ai_county_for_point(latitude,longitude)) is distinct from county
      or char_length(btrim(coalesce(p_place->>'name',''))) not between 3 and 120
      or char_length(btrim(coalesce(p_place->>'summary',''))) not between 10 and 500
      or not exists(select 1 from public.place_types where key=p_place->>'type' and active)
      or coalesce(p_place->>'verification_source','') !~ '^https://[^[:space:]]+$'
      or p_place->>'verified_public_place' is distinct from 'true'
      or p_image_url is null or p_thumbnail_url is null
      or jsonb_typeof(coalesce(p_extra,'[]'::jsonb)) <> 'array'
      or jsonb_array_length(coalesce(p_extra,'[]'::jsonb)) > 4 then raise exception 'Verify place, source and county pin before approval'; end if;
    -- Serialize community approvals so concurrent suggestions cannot both pass dedup.
    perform pg_advisory_xact_lock(61205,1);
    select id into duplicate_id from public.place_similar_core(p_place->>'name',latitude,longitude,150,null)
      where status='reviewed' and not archived and reason='both' and score>=0.9 limit 1;
    if duplicate_id is not null then raise exception 'already_listed' using detail=duplicate_id::text; end if;
    insert into public.places(id,county_id,name,type,summary,description,location,source,source_url,
      licence,last_verified_at,content_origin,status,reviewed_at)
    values(target,county,btrim(p_place->>'name'),p_place->>'type',btrim(p_place->>'summary'),
      p_place->>'description',st_setsrid(st_makepoint(longitude,latitude),4326),
      'Kaunti47 community',p_place->>'verification_source','Contributor grant to Kaunti47',
      current_date,'user_suggestion','reviewed',now());
    select q.handle into handle from public.quest_public_profiles q where q.user_id=s.user_id;
    insert into public.place_images(place_id,sort_order,image_url,thumbnail_url,width,height,
      source,source_url,licence,attribution,external_id,last_verified_at)
    values(target,0,p_image_url,p_thumbnail_url,s.width,s.height,'kaunti47_user','https://kaunti47.com',
      'Contributor grant to Kaunti47',case when handle is null then null else '@'||handle end,p_id::text,current_date);
    -- Reviewer-chosen extra photos follow the cover in the order they were sent.
    insert into public.place_images(place_id,sort_order,image_url,thumbnail_url,width,height,
      source,source_url,licence,attribution,external_id,last_verified_at)
    select target,(row_number() over (order by ph.slot))::int,x->>'image_url',x->>'thumbnail_url',ph.width,ph.height,
      'kaunti47_user','https://kaunti47.com','Contributor grant to Kaunti47',
      case when handle is null then null else '@'||handle end,p_id::text||':'||ph.slot,current_date
    from jsonb_array_elements(coalesce(p_extra,'[]'::jsonb)) x
    join public.place_suggestion_photos ph on ph.id=(x->>'id')::uuid and ph.suggestion_id=p_id
    where x->>'image_url' is not null and x->>'thumbnail_url' is not null;
    update public.place_suggestions set status='approved',published_place_id=target,published_image_url=p_image_url,
      reject_reason=null,reviewed_by=p_reviewer,reviewed_at=now(),verification_source=p_place->>'verification_source'
      where id=p_id;
  else raise exception 'Unknown action'; end if;
  insert into public.place_suggestion_review_events(suggestion_id,reviewer_id,action,reason)
    values(p_id,p_reviewer,p_action,p_reason);
  if p_action <> 'needs_location' then
    update public.place_suggestion_file_cleanup set eligible_at=now()
      where bucket='place-suggestion-photos' and (path in(s.photo_path,s.thumb_path)
        or path in (select photo_path from public.place_suggestion_photos where suggestion_id=p_id)
        or path in (select thumb_path from public.place_suggestion_photos where suggestion_id=p_id));
  end if;
  return jsonb_build_object('id',case when p_action='approve' then target else p_id end,'image_url',p_image_url);
end $$;

create or replace function public.pending_place_suggestion_count_dashboard()
returns bigint language plpgsql stable security definer set search_path=public as $$
begin
  if coalesce(public.current_admin_role() in ('owner','admin','editor'),false) is not true then
    raise exception 'Reviewer access required' using errcode='42501'; end if;
  return (select count(*) from public.place_suggestions where status in ('pending','needs_location'));
end $$;

create or replace function public.place_suggestion_cleanup_candidates()
returns table(bucket text,path text) language sql stable security definer set search_path=public as $$
  select f.bucket,f.path from public.place_suggestion_file_cleanup f
  where f.eligible_at < now() and (
    (f.bucket='place-suggestion-photos' and not exists (
      select 1 from public.place_suggestions s where s.status in ('pending','needs_location')
      and f.path in (s.photo_path,s.thumb_path))
      and not exists (
      select 1 from public.place_suggestion_photos ph join public.place_suggestions s on s.id=ph.suggestion_id
      where s.status in ('pending','needs_location') and f.path in (ph.photo_path,ph.thumb_path)))
    or (f.bucket='place-images' and not exists (
      select 1 from public.place_images i where
        right(i.image_url,length(f.path)+1)='/'||f.path or right(i.thumbnail_url,length(f.path)+1)='/'||f.path))
  ) order by f.eligible_at limit 100;
$$;
create or replace function public.place_suggestion_cleanup_settle()
returns integer language sql security definer set search_path=public as $$
  with gone as (
    delete from public.place_suggestion_file_cleanup f
    where f.bucket='place-images' and f.eligible_at < now() and exists (
      select 1 from public.place_images i where
        right(i.image_url,length(f.path)+1)='/'||f.path or right(i.thumbnail_url,length(f.path)+1)='/'||f.path)
    returning 1)
  select count(*)::int from gone;
$$;
revoke all on function public.place_suggestion_cleanup_settle() from public,anon,authenticated;
grant execute on function public.place_suggestion_cleanup_settle() to service_role;
revoke all on function public.place_suggestion_cleanup_candidates() from public,anon,authenticated;
grant execute on function public.place_suggestion_cleanup_candidates() to service_role;
revoke all on function public.pending_place_suggestion_count_dashboard() from public,anon;
grant execute on function public.pending_place_suggestion_count_dashboard() to authenticated;

-- No PUBLIC execute defaults, including service-only helpers.
revoke all on function public.submit_place_suggestion(uuid,uuid,jsonb) from public,anon,authenticated;
revoke all on function public.review_place_suggestion(uuid,uuid,text,jsonb,text,text,text,jsonb) from public,anon,authenticated;
revoke all on function public.add_place_suggestion_photo(uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.add_place_suggestion_photo(uuid,uuid,jsonb) to service_role;
grant execute on function public.submit_place_suggestion(uuid,uuid,jsonb) to service_role;
grant execute on function public.review_place_suggestion(uuid,uuid,text,jsonb,text,text,text,jsonb) to service_role;
revoke all on function public.my_place_suggestions(),public.manage_my_place_suggestion(uuid,text),
  public.list_place_suggestions_dashboard(text),public.set_place_suggestions_enabled_dashboard(boolean) from public,anon;
grant execute on function public.my_place_suggestions(),public.manage_my_place_suggestion(uuid,text),
  public.list_place_suggestions_dashboard(text),public.set_place_suggestions_enabled_dashboard(boolean) to authenticated;
commit;
