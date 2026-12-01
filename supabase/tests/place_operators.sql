-- Place operators: behaviour checks. Run after the migration on a scratch db
-- with stubs for auth, storage, counties, places and admin roles. It inserts
-- fixed test users, so never run it on dev or prod.
\set ON_ERROR_STOP on
set client_min_messages = notice;
insert into public.counties values (1, 'Mombasa'), (2, 'Kericho');
insert into public.places (id, name, county_id) values
  ('00000000-0000-0000-0000-0000000000a1', 'Tea Walk', 2),
  ('00000000-0000-0000-0000-0000000000a2', 'Fort', 1);
insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000aa01'),
  ('00000000-0000-0000-0000-00000000aa02'),
  ('00000000-0000-0000-0000-00000000aa03');
insert into public.admin_members values
  ('00000000-0000-0000-0000-00000000aa01', 'owner', 'active'),
  ('00000000-0000-0000-0000-00000000aa02', 'editor', 'active');

do $$
declare
  op uuid; svc uuid; r jsonb; n int; ok boolean;
begin
  perform set_config('app.uid', '00000000-0000-0000-0000-00000000aa01', false);
  set local role authenticated;

  -- owner builds an operator, a service and links
  op := public.upsert_place_operator_dashboard(jsonb_build_object(
    'name','Safari Co','kind','agency','whatsapp','+254700000000',
    'licence_number','TRA-1'));
  svc := public.upsert_place_operator_service_dashboard(jsonb_build_object(
    'operator_id', op, 'title','Kericho weekend','service_type','weekend_trip',
    'price_from_kes', 12000, 'includes', jsonb_build_array('Transport','Guide'),
    'published', true));
  perform public.set_place_operator_service_links_dashboard(svc, jsonb_build_array(
    jsonb_build_object('county_id', 2),
    jsonb_build_object('place_id','00000000-0000-0000-0000-0000000000a1')));

  -- flag off: both reads empty even though everything is visible otherwise
  perform public.set_place_operator_verified_dashboard(op, true);
  r := public.get_place_operators_for_county(2::smallint);
  assert r = '[]'::jsonb, 'flag off must return empty';

  perform public.set_place_operators_enabled_dashboard(true);
  r := public.get_place_operators_for_county(2::smallint);
  assert jsonb_array_length(r) = 1, 'county read should show the operator';
  assert jsonb_array_length(r->0->'services') = 1, 'one service';
  assert (r->0->>'licensed')::boolean, 'licensed flag';
  assert not (r->0 ? 'licence_number'), 'licence number must not leak';

  -- place read shows it once (place link and county link dedupe per service)
  r := public.get_place_operators_for_place('00000000-0000-0000-0000-0000000000a1');
  assert jsonb_array_length(r) = 1, 'place read';
  assert jsonb_array_length(r->0->'services') = 1, 'service not duplicated';

  -- other county shows nothing
  assert public.get_place_operators_for_county(1::smallint) = '[]'::jsonb;

  -- unverified, unpublished, inactive and expired are hidden
  perform public.set_place_operator_verified_dashboard(op, false);
  assert public.get_place_operators_for_county(2::smallint) = '[]'::jsonb, 'unverified';
  perform public.set_place_operator_verified_dashboard(op, true);
  perform public.upsert_place_operator_service_dashboard(jsonb_build_object(
    'id', svc, 'title','Kericho weekend','published', false));
  assert public.get_place_operators_for_county(2::smallint) = '[]'::jsonb, 'unpublished';
  perform public.upsert_place_operator_service_dashboard(jsonb_build_object(
    'id', svc, 'title','Kericho weekend','published', true));
  perform public.set_place_operator_service_links_dashboard(svc, jsonb_build_array(
    jsonb_build_object('county_id', 2, 'featured_until', (current_date - 1)::text)));
  assert public.get_place_operators_for_county(2::smallint) = '[]'::jsonb, 'expired';
  perform public.set_place_operator_service_links_dashboard(svc, jsonb_build_array(
    jsonb_build_object('county_id', 2, 'featured_until', (current_date + 30)::text)));
  assert jsonb_array_length(public.get_place_operators_for_county(2::smallint)) = 1, 'future';
  perform public.upsert_place_operator_dashboard(jsonb_build_object(
    'id', op, 'name','Safari Co','kind','agency','active', false));
  assert public.get_place_operators_for_county(2::smallint) = '[]'::jsonb, 'inactive';
  perform public.upsert_place_operator_dashboard(jsonb_build_object(
    'id', op, 'name','Safari Co','kind','agency','whatsapp','+254700000000',
    'licence_number','TRA-1','active', true));

  -- a link with both or neither target is rejected
  begin
    perform public.set_place_operator_service_links_dashboard(svc, jsonb_build_array(
      jsonb_build_object('county_id', 2,
        'place_id','00000000-0000-0000-0000-0000000000a1')));
    assert false, 'both targets must fail';
  exception when check_violation then null; end;
  begin
    perform public.set_place_operator_service_links_dashboard(svc, jsonb_build_array('{}'::jsonb));
    assert false, 'no target must fail';
  exception when check_violation then null; end;
  perform public.set_place_operator_service_links_dashboard(svc, jsonb_build_array(
    jsonb_build_object('county_id', 2)));

  -- taps: logged once per minute per user, service and kind
  perform set_config('app.uid', '00000000-0000-0000-0000-00000000aa03', false);
  ok := public.log_place_operator_tap(op, svc, 'whatsapp', 'county');
  assert ok, 'first tap logs';
  ok := public.log_place_operator_tap(op, svc, 'whatsapp', 'county');
  assert not ok, 'repeat tap is rate limited';
  ok := public.log_place_operator_tap(op, svc, 'call', 'place');
  assert ok, 'other kind logs';
  ok := public.log_place_operator_tap(op, svc, 'bogus', 'place');
  assert not ok, 'bad kind ignored';

  -- editor can read the dashboard list and stats but cannot write
  perform set_config('app.uid', '00000000-0000-0000-0000-00000000aa02', false);
  r := public.list_place_operators_dashboard();
  assert jsonb_array_length(r) = 1 and (r->0->>'taps_30d')::int = 2, 'editor list';
  r := public.get_place_operator_stats_dashboard(op, 30);
  assert (r->'by_kind'->>'whatsapp')::int = 1, 'stats by kind';
  begin
    perform public.upsert_place_operator_dashboard('{"name":"Nope","kind":"agency"}');
    assert false, 'editor write must fail';
  exception when insufficient_privilege then null; end;
  begin
    perform public.set_place_operators_enabled_dashboard(false);
    assert false, 'editor flag must fail';
  exception when insufficient_privilege then null; end;

  -- a signed-in non-admin cannot use the dashboard
  perform set_config('app.uid', '00000000-0000-0000-0000-00000000aa03', false);
  begin
    perform public.list_place_operators_dashboard();
    assert false, 'non-admin list must fail';
  exception when insufficient_privilege then null; end;

  -- anon cannot call dashboard RPCs, tables are closed
  reset role; set local role anon;
  begin
    perform public.list_place_operators_dashboard();
    assert false, 'anon rpc must fail';
  exception when insufficient_privilege then null; end;
  begin
    select count(*) into n from public.place_operators;
    assert false, 'anon table read must fail';
  exception when insufficient_privilege then null; end;
  -- but anon can read the public payload
  assert jsonb_array_length(public.get_place_operators_for_county(2::smallint)) = 1, 'anon read';
  reset role; set local role authenticated;
  begin
    select count(*) into n from public.place_operator_taps;
    assert false, 'authenticated table read must fail';
  exception when insufficient_privilege then null; end;
  reset role;
  raise notice 'ALL OPERATOR CHECKS PASSED';
end $$;
