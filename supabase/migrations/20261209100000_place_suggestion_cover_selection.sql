-- Let reviewers reject individual submitted photos and choose an accepted
-- extra photo as the published cover.

drop function if exists public.review_place_suggestion(uuid,uuid,text,jsonb,text,text,text,jsonb);

create or replace function public.review_place_suggestion(
  p_id uuid,
  p_reviewer uuid,
  p_action text,
  p_place jsonb default '{}',
  p_image_url text default null,
  p_thumbnail_url text default null,
  p_reason text default null,
  p_cover_extra_id uuid default null,
  p_extra jsonb default '[]'
)
returns jsonb language plpgsql security definer set search_path=public,extensions as $$
declare
  s public.place_suggestions;
  cover_extra public.place_suggestion_photos;
  target uuid := gen_random_uuid();
  handle text;
  duplicate_id uuid;
  cover_width integer;
  cover_height integer;
  latitude double precision := (p_place->>'lat')::double precision;
  longitude double precision := (p_place->>'lng')::double precision;
  county smallint := (p_place->>'county_id')::smallint;
begin
  if not exists(select 1 from public.admin_members where user_id=p_reviewer
    and status='active' and role in ('owner','admin','editor')) then
    raise exception 'Reviewer access required' using errcode='42501';
  end if;

  select * into s from public.place_suggestions where id=p_id for update;
  if not found then raise exception 'Suggestion unavailable'; end if;
  if s.status='approved' and p_action='approve' then
    return jsonb_build_object('id',s.published_place_id,'image_url',s.published_image_url);
  end if;
  if s.status not in ('pending','needs_location') then raise exception 'Already reviewed'; end if;

  if p_action in ('reject','needs_location') then
    if char_length(btrim(coalesce(p_reason,''))) not between 1 and 500 then raise exception 'Reason required'; end if;
    update public.place_suggestions set status=case when p_action='reject' then 'rejected' else 'needs_location' end,
      reject_reason=p_reason,reviewed_by=p_reviewer,reviewed_at=now() where id=p_id;
  elsif p_action='approve' then
    if p_cover_extra_id is not null then
      select * into cover_extra from public.place_suggestion_photos
        where id=p_cover_extra_id and suggestion_id=p_id;
      if not found then raise exception 'Selected cover photo unavailable'; end if;
      cover_width := cover_extra.width;
      cover_height := cover_extra.height;
    else
      cover_width := s.width;
      cover_height := s.height;
    end if;

    if latitude is null or longitude is null or latitude not between -90 and 90 or longitude not between -180 and 180
      or county is null or (select id from public.place_ai_county_for_point(latitude,longitude)) is distinct from county
      or char_length(btrim(coalesce(p_place->>'name',''))) not between 3 and 120
      or char_length(btrim(coalesce(p_place->>'summary',''))) not between 10 and 500
      or not exists(select 1 from public.place_types where key=p_place->>'type' and active)
      or coalesce(p_place->>'verification_source','') !~ '^https://[^[:space:]]+$'
      or p_place->>'verified_public_place' is distinct from 'true'
      or p_image_url is null or p_thumbnail_url is null
      or jsonb_typeof(coalesce(p_extra,'[]'::jsonb)) <> 'array'
      or jsonb_array_length(coalesce(p_extra,'[]'::jsonb)) > 4 then
      raise exception 'Verify place, source and county pin before approval';
    end if;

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
    values(target,0,p_image_url,p_thumbnail_url,cover_width,cover_height,'kaunti47_user','https://kaunti47.com',
      'Contributor grant to Kaunti47',case when handle is null then null else '@'||handle end,p_id::text,current_date);

    insert into public.place_images(place_id,sort_order,image_url,thumbnail_url,width,height,
      source,source_url,licence,attribution,external_id,last_verified_at)
    select target,(row_number() over (order by ph.slot))::int,x->>'image_url',x->>'thumbnail_url',ph.width,ph.height,
      'kaunti47_user','https://kaunti47.com','Contributor grant to Kaunti47',
      case when handle is null then null else '@'||handle end,p_id::text||':'||ph.slot,current_date
    from jsonb_array_elements(coalesce(p_extra,'[]'::jsonb)) x
    join public.place_suggestion_photos ph on ph.id=(x->>'id')::uuid and ph.suggestion_id=p_id
    where x->>'image_url' is not null and x->>'thumbnail_url' is not null
      and ph.id is distinct from p_cover_extra_id;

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

revoke all on function public.review_place_suggestion(uuid,uuid,text,jsonb,text,text,text,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.review_place_suggestion(uuid,uuid,text,jsonb,text,text,text,uuid,jsonb) to service_role;
