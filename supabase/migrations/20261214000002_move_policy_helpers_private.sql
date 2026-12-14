-- Keep row-level-security helper functions out of the public API.
create schema if not exists private;
grant usage on schema private to anon, authenticated;
alter function public.is_platform_admin() set schema private;
alter function public.is_mosque_admin(uuid) set schema private;
alter function public.is_mosque_owner(uuid) set schema private;
alter function public.mosque_is_public(uuid) set schema private;

create or replace function private.is_mosque_admin(p_mosque uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.mosque_admins where mosque_id = p_mosque and user_id = (select auth.uid()))
      or private.is_platform_admin();
$$;
create or replace function private.is_mosque_owner(p_mosque uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select private.is_platform_admin() or exists (
    select 1 from public.mosque_admins where mosque_id = p_mosque and user_id = (select auth.uid()) and role = 'owner');
$$;
create or replace function public.protect_profile_role()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.platform_role is distinct from old.platform_role
     and (select auth.uid()) is not null and not private.is_platform_admin() then
    new.platform_role := old.platform_role;
  end if;
  return new;
end; $$;
create or replace function public.protect_mosque_status()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is not null and not private.is_platform_admin() then
    if tg_op = 'INSERT' then new.status := 'pending';
    elsif new.status is distinct from old.status then new.status := old.status;
    end if;
  end if;
  return new;
end; $$;
