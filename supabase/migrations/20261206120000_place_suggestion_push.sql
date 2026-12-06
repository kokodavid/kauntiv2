begin;

-- Tell the person who suggested a place when the team has decided or needs
-- more from them. Reuses the photo-review notification kind, so it follows the
-- same "Photo reviews" setting, quiet-hours exemption and email fallback.
-- Each decision is its own message (no merging: the wording is about one place).
create or replace function public.queue_place_suggestion_push()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text := left(coalesce(new.name, 'your place'), 60);
  v_title text;
  v_body text;
  v_has_device boolean;
  v_email text;
begin
  if new.status = old.status or new.status not in ('approved', 'rejected', 'needs_location') then
    return new;
  end if;
  if new.status = 'approved' then
    v_title := 'Your place is live';
    v_body := v_name || ' is now on Kaunti47. Thank you for suggesting it.';
  elsif new.status = 'needs_location' then
    v_title := 'We need a bit more on your suggestion';
    v_body := 'Help us confirm where ' || v_name || ' is.';
  else
    v_title := 'An update on your suggestion';
    v_body := 'We looked at ' || v_name || '. See what we decided.';
  end if;

  select exists (select 1 from public.push_devices
                 where user_id = new.user_id and os_permission = 'granted') into v_has_device;
  select u.email::text into v_email from auth.users u where u.id = new.user_id;
  if not v_has_device and v_email is null then return new; end if;

  insert into public.push_events (user_id, kind, delivery, payload, dedupe_key, send_after)
  values (new.user_id, 'photo_review',
    case when v_has_device then 'push' else 'email' end,
    jsonb_build_object('title', v_title, 'body', v_body, 'dest_kind', 'my_suggestions'),
    'suggestion:' || new.id || ':' || new.status, public.push_next_send_time(now()))
  on conflict (dedupe_key) do nothing;
  return new;
end;
$$;

drop trigger if exists place_suggestions_queue_push on public.place_suggestions;
create trigger place_suggestions_queue_push
  after update of status on public.place_suggestions
  for each row execute function public.queue_place_suggestion_push();

revoke all on function public.queue_place_suggestion_push() from public, anon, authenticated;

commit;
