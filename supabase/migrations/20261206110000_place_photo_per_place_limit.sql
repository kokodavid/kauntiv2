begin;

-- A traveller can have up to 5 photos of one place waiting for review (was 2).
-- Every other rule in submit_place_photo is unchanged: 5 waiting overall,
-- 10 in 24 hours, and the same photo cannot be sent twice for a place.
create or replace function public.submit_place_photo(
  p_submission_id uuid,
  p_place_id uuid,
  p_caption text,
  p_width integer,
  p_height integer,
  p_content_hash text
)
returns public.place_photo_submissions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_path text;
  v_thumb text;
  v_caption text := nullif(btrim(coalesce(p_caption, '')), '');
  v_row public.place_photo_submissions;
begin
  if v_user is null then
    raise exception 'Sign in to add a photo' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.app_feature_flags
    where feature_key = 'place_photos' and enabled
  ) then
    raise exception 'feature_off' using errcode = 'P0001';
  end if;
  if not public.has_chosen_username(v_user) then
    raise exception 'username_required' using errcode = 'P0001';
  end if;
  if p_submission_id is null or p_place_id is null then
    raise exception 'Missing submission or place' using errcode = '22004';
  end if;
  if v_caption is not null and char_length(v_caption) > 140 then
    raise exception 'Caption is too long' using errcode = '22001';
  end if;
  if coalesce(p_width, 0) <= 0 or coalesce(p_height, 0) <= 0 then
    raise exception 'Missing image size' using errcode = '22004';
  end if;
  if greatest(p_width, p_height) < 800 then
    raise exception 'image_too_small' using errcode = 'P0001';
  end if;
  if p_content_hash is not null and p_content_hash !~ '^[0-9a-f]{64}$' then
    raise exception 'Bad content hash' using errcode = '22023';
  end if;

  if not exists (
    select 1 from public.places
    where id = p_place_id and status = 'reviewed' and archived_at is null
  ) then
    raise exception 'place_unavailable' using errcode = 'P0001';
  end if;

  v_path := v_user::text || '/' || p_submission_id::text || '.jpg';
  v_thumb := v_user::text || '/' || p_submission_id::text || '_thumb.jpg';
  if (
    select count(*) from storage.objects
    where bucket_id = 'place-photo-submissions' and name in (v_path, v_thumb)
  ) < 2 then
    raise exception 'upload_missing' using errcode = 'P0001';
  end if;

  if (select count(*) from public.place_photo_submissions
      where user_id = v_user and status = 'pending') >= 5 then
    raise exception 'too_many_pending' using errcode = 'P0001';
  end if;
  if (select count(*) from public.place_photo_submissions
      where user_id = v_user and place_id = p_place_id and status = 'pending') >= 5 then
    raise exception 'place_limit' using errcode = 'P0001';
  end if;
  if (select count(*) from public.place_photo_submissions
      where user_id = v_user and created_at > now() - interval '24 hours') >= 10 then
    raise exception 'daily_limit' using errcode = 'P0001';
  end if;

  insert into public.place_photo_submissions (
    id, place_id, user_id, storage_path, thumb_path, caption,
    width, height, content_hash
  )
  values (
    p_submission_id, p_place_id, v_user, v_path, v_thumb, v_caption,
    p_width, p_height, p_content_hash
  )
  returning * into v_row;
  return v_row;
exception
  when unique_violation then
    raise exception 'duplicate_photo' using errcode = 'P0001';
end;
$$;

revoke all on function public.submit_place_photo(uuid, uuid, text, integer, integer, text)
  from public, anon;
grant execute on function public.submit_place_photo(uuid, uuid, text, integer, integer, text)
  to authenticated;

commit;
