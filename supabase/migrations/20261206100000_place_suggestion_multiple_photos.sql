begin;

-- Extend existing suggestions without replaying the baseline migration.
alter table public.place_suggestions add column if not exists map_link text;
do $$ begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.place_suggestions'::regclass
      and conname = 'place_suggestions_map_link_check'
  ) then
    alter table public.place_suggestions add constraint place_suggestions_map_link_check
      check (map_link is null or (char_length(map_link) <= 500
        and map_link ~* '^https://(www\.)?(maps\.google\.[a-z.]+|google\.[a-z.]+/maps|maps\.app\.goo\.gl|goo\.gl/maps)(/|\?|$)'));
  end if;
end $$;

-- The original cover photo remains on place_suggestions. Slots 2-5 are stored
-- separately so existing rows and cover-photo validation remain unchanged.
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
      (s.map_link is not null) has_map_link,
      1+(select count(*) from public.place_suggestion_photos x where x.suggestion_id=s.id)::int photo_count,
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

revoke all on function public.submit_place_suggestion(uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.submit_place_suggestion(uuid,uuid,jsonb) to service_role;
revoke all on function public.review_place_suggestion(uuid,uuid,text,jsonb,text,text,text,jsonb) from public,anon,authenticated;
grant execute on function public.review_place_suggestion(uuid,uuid,text,jsonb,text,text,text,jsonb) to service_role;
revoke all on function public.add_place_suggestion_photo(uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.add_place_suggestion_photo(uuid,uuid,jsonb) to service_role;
revoke all on function public.my_place_suggestions(),public.manage_my_place_suggestion(uuid,text),public.list_place_suggestions_dashboard(text) from public,anon;
grant execute on function public.my_place_suggestions(),public.manage_my_place_suggestion(uuid,text),public.list_place_suggestions_dashboard(text) to authenticated;
revoke all on function public.place_suggestion_cleanup_candidates() from public,anon,authenticated;
grant execute on function public.place_suggestion_cleanup_candidates() to service_role;

commit;
