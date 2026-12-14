-- Donations ledger for the committee's donations dashboard.
-- Money is never taken in the app: committees record what came in
-- (cash box, bank transfer, online link, card machine) and the app reports on it.

alter table public.mosques add column currency text not null default 'USD';

create type public.donation_method as enum ('cash', 'bank_transfer', 'online', 'card', 'other');

create table public.donations (
  id uuid primary key default gen_random_uuid(),
  mosque_id uuid not null references public.mosques (id) on delete cascade,
  campaign_id uuid references public.campaigns (id) on delete set null,
  amount numeric(12, 2) not null check (amount > 0),
  donated_on date not null default current_date,
  method public.donation_method not null default 'cash',
  donor_name text,
  note text,
  recorded_by uuid default auth.uid() references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);
create index donations_mosque_date_idx on public.donations (mosque_id, donated_on desc);
create index donations_campaign_idx on public.donations (campaign_id);
create index donations_recorded_by_idx on public.donations (recorded_by);

-- Donations are private to the masjid's committee: no public read.
alter table public.donations enable row level security;
create policy "donations: admin read" on public.donations for select to authenticated
  using (private.is_mosque_admin(mosque_id));
create policy "donations: admin insert" on public.donations for insert to authenticated
  with check (private.is_mosque_admin(mosque_id));
create policy "donations: admin update" on public.donations for update to authenticated
  using (private.is_mosque_admin(mosque_id)) with check (private.is_mosque_admin(mosque_id));
create policy "donations: admin delete" on public.donations for delete to authenticated
  using (private.is_mosque_admin(mosque_id));

-- A donation can only count towards a campaign of the same masjid, and it
-- moves that campaign's raised amount by its own amount.
create or replace function public.donation_sync_campaign()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if tg_op in ('INSERT', 'UPDATE') and new.campaign_id is not null and not exists (
    select 1 from public.campaigns c where c.id = new.campaign_id and c.mosque_id = new.mosque_id
  ) then
    raise exception 'Campaign belongs to another masjid';
  end if;

  if tg_op in ('UPDATE', 'DELETE') and old.campaign_id is not null then
    update public.campaigns set raised_amount = greatest(0, raised_amount - old.amount)
    where id = old.campaign_id;
  end if;
  if tg_op in ('INSERT', 'UPDATE') and new.campaign_id is not null then
    update public.campaigns set raised_amount = raised_amount + new.amount
    where id = new.campaign_id;
  end if;

  return coalesce(new, old);
end;
$$;

create trigger donations_sync_campaign
after insert or update or delete on public.donations
for each row execute function public.donation_sync_campaign();
