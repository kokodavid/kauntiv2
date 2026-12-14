-- Ranking now puts explored counties first, then all counties (explored plus
-- passed through), then whoever got there earliest. A person is ranked from
-- 3 explored counties (it was 4 counties of any kind). Passing through still
-- counts, but only to separate people level on explored.
--
-- The three dashboard functions are large and already live, so they are
-- patched from their current definition instead of being copied again. Each
-- replacement must match, or the migration stops and changes nothing.
create or replace function pg_temp.patch_fn(p_sig regprocedure, p_pairs text[])
returns void language plpgsql as $$
declare
  v_def text := pg_get_functiondef(p_sig::oid);
  i integer;
begin
  for i in 1 .. array_length(p_pairs, 1) / 2 loop
    if position(p_pairs[2 * i - 1] in v_def) = 0 then
      raise exception 'Cannot patch %: text not found: %', p_sig, p_pairs[2 * i - 1];
    end if;
    v_def := replace(v_def, p_pairs[2 * i - 1], p_pairs[2 * i]);
  end loop;
  execute v_def;
end;
$$;

select pg_temp.patch_fn('public.dashboard_leaderboard_analysis(timestamptz, timestamptz)'::regprocedure, array[
  'over (order by d.total desc, d.explored desc, d.user_id)',
  'over (order by d.explored desc, d.total desc, d.user_id)',
  'd.shown and d.total > 3',
  'd.shown and d.explored > 2',
  'a.total as a_value, b.total as b_value',
  'a.explored as a_value, b.explored as b_value',
  'where a.total - b.total <= 1',
  'where a.explored - b.explored <= 1',
  'order by t.total desc, t.explored desc, t.user_id limit 1',
  'order by t.explored desc, t.total desc, t.user_id limit 1'
]);

select pg_temp.patch_fn('public.dashboard_overview_metrics(timestamptz, timestamptz)'::regprocedure, array[
  'group by c.user_id having count(*) > 3',
  'group by c.user_id having count(*) filter (where c.explored) > 2',
  'over (order by b.total desc, b.explored desc, b.user_id) as rank',
  'over (order by b.explored desc, b.total desc, b.user_id) as rank',
  'from board b order by b.total desc, b.explored desc, b.user_id limit 5',
  'from board b order by b.explored desc, b.total desc, b.user_id limit 5'
]);

select pg_temp.patch_fn('public.dashboard_growth_stats(timestamptz, timestamptz, boolean)'::regprocedure, array[
  'having count(*)>3',
  'having count(*) filter(where explored)>2',
  'order by l.total desc,l.explored desc,l.achieved_at,l.user_id',
  'order by l.explored desc,l.total desc,l.achieved_at,l.user_id'
]);
