-- Mosque community app: core schema + RLS

create type public.mosque_status as enum ('pending', 'approved', 'rejected');
create type public.admin_role as enum ('owner', 'editor');
create type public.platform_role as enum ('user', 'platform_admin');
create type public.prayer as enum ('fajr', 'dhuhr', 'asr', 'maghrib', 'isha', 'jumuah');
create type public.jamaah_mode as enum ('fixed', 'offset');
create type public.rsvp_status as enum ('going', 'interested', 'volunteer');
create type public.post_type as enum ('photo', 'announcement');
create type public.featured_target as enum ('event', 'campaign', 'link', 'none');
create type public.featured_season as enum ('always', 'ramadan');
create type public.campaign_status as enum ('draft', 'active', 'completed');

-- Profiles -------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text,
  avatar_url text,
  city text,
  primary_mosque_id uuid,
  platform_role public.platform_role not null default 'user',
  created_at timestamptz not null default now()
);

-- Mosques --------------------------------------------------------------
create table public.mosques (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  address text,
  area text,
  city text,
  country text,
  lat double precision not null,
  lng double precision not null,
  timezone text not null default 'UTC',
  calc_method text not null default 'muslim_world_league',
  madhab text not null default 'shafi',
  logo_url text,
  cover_url text,
  phone text,
  email text,
  website text,
  about text,
  is_live boolean not null default false,
  live_url text,
  status public.mosque_status not null default 'pending',
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);
create index mosques_city_idx on public.mosques (lower(city));
create index mosques_name_idx on public.mosques (lower(name));
create index mosques_created_by_idx on public.mosques (created_by);

alter table public.profiles
  add constraint profiles_primary_mosque_fk
  foreign key (primary_mosque_id) references public.mosques (id) on delete set null;
create index profiles_primary_mosque_idx on public.profiles (primary_mosque_id);

create table public.mosque_admins (
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role public.admin_role not null default 'editor',
  created_at timestamptz not null default now(),
  primary key (mosque_id, user_id)
);
create index mosque_admins_user_idx on public.mosque_admins (user_id);

create table public.follows (
  user_id uuid not null references auth.users (id) on delete cascade,
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  notify boolean not null default true,
  created_at timestamptz not null default now(),
  primary key (user_id, mosque_id)
);
create index follows_mosque_idx on public.follows (mosque_id);

-- Prayer / Jama'ah -------------------------------------------------------
create table public.jamaah_schedules (
  id uuid primary key default gen_random_uuid(),
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  prayer public.prayer not null,
  mode public.jamaah_mode not null default 'fixed',
  fixed_time time,
  offset_min int,
  valid_from date not null default current_date,
  valid_to date,
  created_at timestamptz not null default now(),
  constraint jamaah_mode_value check (
    (mode = 'fixed' and fixed_time is not null) or
    (mode = 'offset' and offset_min is not null and offset_min between 0 and 120)
  )
);
create index jamaah_mosque_idx on public.jamaah_schedules (mosque_id, prayer, valid_from);

-- Events -----------------------------------------------------------------
create table public.events (
  id uuid primary key default gen_random_uuid(),
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  title text not null,
  description text,
  category text not null default 'general',
  start_at timestamptz not null,
  end_at timestamptz,
  recurrence_rule text,
  location text,
  image_url text,
  needs_volunteers boolean not null default false,
  capacity int,
  live_url text,
  created_at timestamptz not null default now()
);
create index events_mosque_start_idx on public.events (mosque_id, start_at);

create table public.event_rsvps (
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  status public.rsvp_status not null default 'going',
  created_at timestamptz not null default now(),
  primary key (event_id, user_id)
);
create index event_rsvps_user_idx on public.event_rsvps (user_id);

-- Feed -------------------------------------------------------------------
create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  title text not null,
  body text,
  image_url text,
  pinned boolean not null default false,
  published_at timestamptz not null default now()
);
create index announcements_mosque_idx on public.announcements (mosque_id, published_at desc);

create table public.posts (
  id uuid primary key default gen_random_uuid(),
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  author_id uuid references auth.users (id) on delete set null,
  author_name text,
  author_avatar_url text,
  type public.post_type not null default 'photo',
  caption text,
  media_urls text[] not null default '{}',
  location_label text,
  created_at timestamptz not null default now()
);
create index posts_mosque_idx on public.posts (mosque_id, created_at desc);
create index posts_author_idx on public.posts (author_id);

create table public.featured_items (
  id uuid primary key default gen_random_uuid(),
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  title text not null,
  body text,
  cta_label text,
  target_type public.featured_target not null default 'none',
  target_id uuid,
  link_url text,
  image_url text,
  season public.featured_season not null default 'always',
  starts_at timestamptz not null default now(),
  ends_at timestamptz
);
create index featured_mosque_idx on public.featured_items (mosque_id, starts_at);

-- Campaigns --------------------------------------------------------------
create table public.campaigns (
  id uuid primary key default gen_random_uuid(),
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  title text not null,
  story text,
  image_url text,
  goal_amount numeric(12, 2) not null check (goal_amount > 0),
  raised_amount numeric(12, 2) not null default 0 check (raised_amount >= 0),
  currency text not null default 'USD',
  ends_at timestamptz,
  donate_url text,
  bank_details text,
  status public.campaign_status not null default 'active',
  created_at timestamptz not null default now()
);
create index campaigns_mosque_idx on public.campaigns (mosque_id, status);

-- Per-user ---------------------------------------------------------------
create table public.fasting_logs (
  user_id uuid not null references auth.users (id) on delete cascade,
  hijri_year int not null,
  day int not null check (day between 1 and 30),
  fasted boolean not null default true,
  primary key (user_id, hijri_year, day)
);

create table public.device_tokens (
  token text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  platform text not null,
  updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens (user_id);

create table public.prayer_reminders (
  user_id uuid not null references auth.users (id) on delete cascade,
  prayer public.prayer not null,
  enabled boolean not null default true,
  primary key (user_id, prayer)
);

-- Helpers ----------------------------------------------------------------
create or replace function public.is_mosque_admin(p_mosque uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.mosque_admins
    where mosque_id = p_mosque and user_id = (select auth.uid())
  ) or exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and platform_role = 'platform_admin'
  );
$$;

create or replace function public.is_platform_admin()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and platform_role = 'platform_admin'
  );
$$;

create or replace function public.mosque_is_public(p_mosque uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.mosques where id = p_mosque and status = 'approved');
$$;

-- New user -> profile row
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, avatar_url)
  values (new.id, new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'avatar_url');
  return new;
end;
$$;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Registering a mosque makes its creator the owner
create or replace function public.handle_new_mosque()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.created_by is not null then
    insert into public.mosque_admins (mosque_id, user_id, role)
    values (new.id, new.created_by, 'owner')
    on conflict do nothing;
  end if;
  return new;
end;
$$;
create trigger on_mosque_created
  after insert on public.mosques
  for each row execute function public.handle_new_mosque();

-- Users can't promote themselves
create or replace function public.protect_profile_role()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.platform_role is distinct from old.platform_role
     and (select auth.uid()) is not null
     and not public.is_platform_admin() then
    new.platform_role := old.platform_role;
  end if;
  return new;
end;
$$;
create trigger protect_profile_role
  before update on public.profiles
  for each row execute function public.protect_profile_role();

-- Non-platform-admins can't approve their own mosque
create or replace function public.protect_mosque_status()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is not null and not public.is_platform_admin() then
    if tg_op = 'INSERT' then
      new.status := 'pending';
    elsif new.status is distinct from old.status then
      new.status := old.status;
    end if;
  end if;
  return new;
end;
$$;
create trigger protect_mosque_status
  before insert or update on public.mosques
  for each row execute function public.protect_mosque_status();

revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.handle_new_mosque() from public, anon, authenticated;
revoke execute on function public.protect_profile_role() from public, anon, authenticated;
revoke execute on function public.protect_mosque_status() from public, anon, authenticated;

-- RLS --------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.mosques enable row level security;
alter table public.mosque_admins enable row level security;
alter table public.follows enable row level security;
alter table public.jamaah_schedules enable row level security;
alter table public.events enable row level security;
alter table public.event_rsvps enable row level security;
alter table public.announcements enable row level security;
alter table public.posts enable row level security;
alter table public.featured_items enable row level security;
alter table public.campaigns enable row level security;
alter table public.fasting_logs enable row level security;
alter table public.device_tokens enable row level security;
alter table public.prayer_reminders enable row level security;

-- profiles
create policy "profiles: own read" on public.profiles for select to authenticated
  using (id = (select auth.uid()) or public.is_platform_admin());
create policy "profiles: own update" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- mosques
create policy "mosques: read approved or own" on public.mosques for select
  using (status = 'approved' or public.is_mosque_admin(id));
create policy "mosques: register" on public.mosques for insert to authenticated
  with check (created_by = (select auth.uid()));
create policy "mosques: admins update" on public.mosques for update to authenticated
  using (public.is_mosque_admin(id)) with check (public.is_mosque_admin(id));
create policy "mosques: platform admin delete" on public.mosques for delete to authenticated
  using (public.is_platform_admin());

-- mosque_admins
create policy "mosque_admins: read" on public.mosque_admins for select to authenticated
  using (user_id = (select auth.uid()) or public.is_mosque_admin(mosque_id));
create or replace function public.is_mosque_owner(p_mosque uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.is_platform_admin() or exists (
    select 1 from public.mosque_admins
    where mosque_id = p_mosque and user_id = (select auth.uid()) and role = 'owner'
  );
$$;
create policy "mosque_admins: owners insert" on public.mosque_admins for insert to authenticated
  with check (public.is_mosque_owner(mosque_id));
create policy "mosque_admins: owners update" on public.mosque_admins for update to authenticated
  using (public.is_mosque_owner(mosque_id)) with check (public.is_mosque_owner(mosque_id));
create policy "mosque_admins: owners delete" on public.mosque_admins for delete to authenticated
  using (public.is_mosque_owner(mosque_id));

-- follows (own rows; admins can count followers via function later)
create policy "follows: own" on public.follows for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Mosque content tables: public read when mosque approved, admin write
do $$
declare t text;
begin
  foreach t in array array['jamaah_schedules','events','announcements','posts','featured_items','campaigns'] loop
    execute format('create policy "%1$s: public read" on public.%1$I for select using (public.mosque_is_public(mosque_id) or public.is_mosque_admin(mosque_id))', t);
    execute format('create policy "%1$s: admin insert" on public.%1$I for insert to authenticated with check (public.is_mosque_admin(mosque_id))', t);
    execute format('create policy "%1$s: admin update" on public.%1$I for update to authenticated using (public.is_mosque_admin(mosque_id)) with check (public.is_mosque_admin(mosque_id))', t);
    execute format('create policy "%1$s: admin delete" on public.%1$I for delete to authenticated using (public.is_mosque_admin(mosque_id))', t);
  end loop;
end $$;

-- event_rsvps: own rows; admins of the event's mosque can read
create policy "rsvps: own" on public.event_rsvps for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "rsvps: admin read" on public.event_rsvps for select to authenticated
  using (exists (select 1 from public.events e where e.id = event_id and public.is_mosque_admin(e.mosque_id)));

create policy "fasting: own" on public.fasting_logs for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "tokens: own" on public.device_tokens for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "reminders: own" on public.prayer_reminders for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Public counts without exposing who follows / RSVPs
create or replace function public.mosque_follower_count(p_mosque uuid)
returns bigint language sql stable security definer set search_path = ''
as $$ select count(*) from public.follows where mosque_id = p_mosque; $$;

create or replace function public.event_rsvp_counts(p_event uuid)
returns table (going bigint, interested bigint, volunteers bigint)
language sql stable security definer set search_path = ''
as $$
  select count(*) filter (where status = 'going'),
         count(*) filter (where status = 'interested'),
         count(*) filter (where status = 'volunteer')
  from public.event_rsvps where event_id = p_event;
$$;

-- Storage bucket for mosque media (public read, admin write under <mosque_id>/...)
insert into storage.buckets (id, name, public) values ('mosque-media', 'mosque-media', true)
on conflict (id) do nothing;

create policy "mosque-media: admin upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'mosque-media' and public.is_mosque_admin(((storage.foldername(name))[1])::uuid));
create policy "mosque-media: admin update" on storage.objects for update to authenticated
  using (bucket_id = 'mosque-media' and public.is_mosque_admin(((storage.foldername(name))[1])::uuid));
create policy "mosque-media: admin delete" on storage.objects for delete to authenticated
  using (bucket_id = 'mosque-media' and public.is_mosque_admin(((storage.foldername(name))[1])::uuid));
