-- The per-minute send-push job was rejected with 401 in prod: the vault never
-- held a usable service key and the function compared exact key strings. The
-- job now sends a dedicated secret that lives only in the vault, and the
-- function checks it through push_cron_secret_ok().

do $$
begin
  if not exists (select 1 from vault.secrets where name = 'push_cron_secret') then
    perform vault.create_secret(
      replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''),
      'push_cron_secret',
      'Shared secret the send-push cron job sends to the send-push function'
    );
  end if;
end $$;

create or replace function public.push_cron_secret_ok(p_secret text)
returns boolean
language sql
security definer
set search_path = ''
stable
as $$
  select coalesce(p_secret <> '' and p_secret = (
    select decrypted_secret from vault.decrypted_secrets where name = 'push_cron_secret'
  ), false);
$$;

revoke all on function public.push_cron_secret_ok(text) from public, anon, authenticated;
grant execute on function public.push_cron_secret_ok(text) to service_role;

-- Point the existing job at the new secret, keeping its URL (so dev and prod
-- each keep their own), schedule and history. Fails loudly if it is missing.
do $$
declare
  v_job bigint;
  v_url text;
begin
  select jobid, substring(command from 'url := ''([^'']+)''')
    into v_job, v_url
    from cron.job where jobname = 'send-push';
  if v_job is null or v_url is null then
    raise exception 'cron job send-push or its url not found';
  end if;
  perform cron.alter_job(
    v_job,
    command := format($cmd$select net.http_post(
      url := %L,
      headers := jsonb_build_object(
        'authorization', 'Bearer ' || (select decrypted_secret from vault.decrypted_secrets where name = 'push_cron_secret'),
        'content-type', 'application/json'),
      body := '{}'::jsonb);$cmd$, v_url)
  );
end $$;
