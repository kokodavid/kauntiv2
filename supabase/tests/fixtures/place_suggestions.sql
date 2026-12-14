-- SCRATCH ONLY. Lightweight dependency stubs; never apply to a real project.
create role anon; create role authenticated; create role service_role;
create schema auth; create schema storage; create schema extensions;
grant usage on schema public,auth,storage to authenticated,service_role;
create table auth.users(id uuid primary key);
create function auth.uid() returns uuid language sql as $$select nullif(current_setting('app.uid',true),'')::uuid$$;
create table public.admin_members(user_id uuid,role text,status text);
create function public.current_admin_role() returns text language sql security definer as
  $$select role from public.admin_members where user_id=auth.uid() and status='active'$$;
create table public.quest_public_profiles(user_id uuid,handle text);
create function public.has_chosen_username(p_user uuid) returns boolean language sql as
  $$select exists(select 1 from public.quest_public_profiles where user_id=p_user and handle not like 'user-%')$$;
create table public.app_feature_flags(feature_key text primary key,enabled boolean,updated_at timestamptz,updated_by uuid,
  constraint app_feature_flags_feature_key_check check(feature_key in ('place_photos','place_operators')));
insert into public.app_feature_flags values ('place_photos',true,null,null);
create table public.counties(id smallint primary key,name text);
create table public.place_types(key text primary key,active boolean);
create table public.places(id uuid primary key,county_id smallint,name text,type text,summary text,description text,
  location text,source text,source_url text,licence text,last_verified_at date,content_origin text,
  status text,reviewed_at timestamptz,archived_at timestamptz,
  constraint places_content_origin_check check(content_origin in ('dashboard','candidate_review')));
create table public.place_images(id uuid default gen_random_uuid() primary key,place_id uuid,sort_order int,
  image_url text,thumbnail_url text,width int,height int,source text,source_url text,licence text,
  attribution text,external_id text,last_verified_at date);
create table storage.buckets(id text primary key,name text,public boolean,file_size_limit int,allowed_mime_types text[]);
create table storage.objects(id uuid default gen_random_uuid(),bucket_id text,name text);
create function storage.foldername(text) returns text[] language sql as $$select string_to_array($1,'/')$$;
create function extensions.st_makepoint(double precision,double precision) returns text language sql as $$select $1||','||$2$$;
create function extensions.st_setsrid(text,int) returns text language sql as $$select $1$$;
-- Spatial helpers are stubbed. Real PostGIS integration remains a rollout gate.
create function public.place_ai_county_for_point(double precision,double precision)
returns table(id smallint,name text) language sql as
  $$select 1::smallint,'Test County'::text where $1 between -4 and 0 and $2 between 30 and 42$$;
create function public.place_similar_core(text,double precision,double precision,int,uuid)
returns table(id uuid,name text,county_id smallint,status text,archived boolean,reason text,score real,distance_m int)
language sql as $$select p.id,p.name,p.county_id,p.status,p.archived_at is not null,
  case when $2 is null then 'name' else 'both' end,1.0::real,10
  from public.places p where lower(p.name)=lower($1)$$;
insert into public.counties values(1,'Test County'),(2,'Other County');
insert into public.place_types values('park',true),('closed_type',false);
insert into auth.users values
 ('00000000-0000-4000-8000-000000000001'),('00000000-0000-4000-8000-000000000002'),
 ('00000000-0000-4000-8000-000000000003'),('00000000-0000-4000-8000-000000000004');
insert into public.quest_public_profiles values
 ('00000000-0000-4000-8000-000000000001','traveller'),
 ('00000000-0000-4000-8000-000000000002','another'),
 ('00000000-0000-4000-8000-000000000003','editor');
insert into public.admin_members values
 ('00000000-0000-4000-8000-000000000003','editor','active'),
 ('00000000-0000-4000-8000-000000000004','owner','active');
