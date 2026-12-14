-- Sample data for development (fictional mosques)
with m as (
  insert into public.mosques (name, slug, address, area, city, country, lat, lng, timezone, calc_method, about, is_live, status)
  values
    ('Masjid An-Noor', 'masjid-an-noor', '12 Al Safa St', 'Al Safa', 'Dubai', 'UAE', 25.1865, 55.2380, 'Asia/Dubai', 'dubai',
     'A welcoming neighbourhood masjid with daily classes, a youth circle and a weekly community iftar in Ramadan.', true, 'approved'),
    ('Masjid Ar-Rahma', 'masjid-ar-rahma', '4 Marina Walk', 'Dubai Marina', 'Dubai', 'UAE', 25.0805, 55.1403, 'Asia/Dubai', 'dubai',
     'Serving the Marina community with Jumu''ah in English and Arabic, Quran classes and family events.', false, 'approved'),
    ('Masjid Al-Huda', 'masjid-al-huda', '88 Jumeirah Rd', 'Jumeirah', 'Dubai', 'UAE', 25.2048, 55.2482, 'Asia/Dubai', 'dubai',
     'Weekly tafsir, sisters'' study circle and a monthly community breakfast.', false, 'approved'),
    ('Masjid As-Salam', 'masjid-as-salam', '21 Al Barsha 1', 'Al Barsha', 'Dubai', 'UAE', 25.1124, 55.1990, 'Asia/Dubai', 'dubai',
     'Hifz programme for children and weekend Arabic classes.', false, 'approved')
  returning id, slug
)
select 1;

-- Jama'ah schedules
insert into public.jamaah_schedules (mosque_id, prayer, mode, fixed_time, offset_min)
select id, p.prayer::public.prayer, p.mode::public.jamaah_mode, p.t::time, p.o
from public.mosques,
  (values ('fajr','offset',null,30), ('dhuhr','fixed','13:30',null), ('asr','offset',null,15),
          ('maghrib','offset',null,5), ('isha','fixed','20:15',null), ('jumuah','fixed','13:15',null)) as p(prayer, mode, t, o);

-- Events
insert into public.events (mosque_id, title, description, category, start_at, end_at, recurrence_rule, location, needs_volunteers, capacity)
select id, e.title, e.descr, e.cat,
       date_trunc('day', now()) + e.day_off * interval '1 day' + e.hr * interval '1 hour',
       date_trunc('day', now()) + e.day_off * interval '1 day' + (e.hr + 1.5) * interval '1 hour',
       e.rrule, 'Main prayer hall', e.vol, e.cap
from public.mosques m,
  (values
    ('masjid-an-noor', 'Weekly Tafsir Halaqa', 'Reflections on Surah Al-Kahf after Isha. All welcome.', 'class', 1, 20.5, 'FREQ=WEEKLY', false, 80),
    ('masjid-an-noor', 'Youth Football & Dinner', 'Football at the community pitch, then dinner together at the masjid.', 'youth', 3, 17, null, true, 40),
    ('masjid-an-noor', 'Masjid Clean-up Day', 'Help us prepare the masjid for the new season. Gloves and snacks provided.', 'volunteer', 5, 9, null, true, 30),
    ('masjid-ar-rahma', 'New Muslims Circle', 'A relaxed weekly gathering for new Muslims and those curious about Islam.', 'class', 2, 19, 'FREQ=WEEKLY', false, 25),
    ('masjid-ar-rahma', 'Family Seerah Night', 'Stories from the life of the Prophet ﷺ for the whole family.', 'family', 6, 18.5, 'FREQ=MONTHLY', false, 120),
    ('masjid-al-huda', 'Sisters'' Study Circle', 'Fiqh of worship, every Tuesday morning.', 'sisters', 2, 10, 'FREQ=WEEKLY', false, 40)
  ) as e(slug, title, descr, cat, day_off, hr, rrule, vol, cap)
where m.slug = e.slug;

-- Announcements
insert into public.announcements (mosque_id, title, body, pinned, published_at)
select id, a.title, a.body, a.pinned, now() - a.hrs * interval '1 hour'
from public.mosques m,
  (values
    ('masjid-an-noor', 'Isha Jama''ah moves to 8:15 PM', 'From this week Isha congregation will be at 8:15 PM.', true, 5),
    ('masjid-an-noor', 'Parking on Fridays', 'Please use the overflow car park behind the school for Jumu''ah.', false, 30),
    ('masjid-ar-rahma', 'Jumu''ah khutbah in English', 'The first Jumu''ah this week will be delivered in English.', false, 12)
  ) as a(slug, title, body, pinned, hrs)
where m.slug = a.slug;

-- Posts (media_urls filled once admins upload photos)
insert into public.posts (mosque_id, author_name, type, caption, location_label, created_at)
select id, p.author, p.ptype::public.post_type, p.caption, p.loc, now() - p.hrs * interval '1 hour'
from public.mosques m,
  (values
    ('masjid-ar-rahma', 'Aziz', 'photo', 'Islamic Picture', 'Dubai Marina', 2),
    ('masjid-an-noor', 'Imam Yusuf', 'photo', 'Community Iftar', 'Al Safa', 26),
    ('masjid-al-huda', 'Admin', 'announcement', 'New Quran class timings', 'Jumeirah', 48)
  ) as p(slug, author, ptype, caption, loc, hrs)
where m.slug = p.slug;

-- Campaigns
insert into public.campaigns (mosque_id, title, story, goal_amount, raised_amount, currency, ends_at, donate_url, bank_details)
select id, c.title, c.story, c.goal, c.raised, 'AED', now() + c.days * interval '1 day', 'https://example.org/donate', c.bank
from public.mosques m,
  (values
    ('masjid-an-noor', 'New Wudu Area', 'Our wudu area serves hundreds of worshippers every day and needs a full renovation.', 150000, 62000, 45, 'Bank: Example Bank · IBAN: AE00 0000 0000 0000 0000 000 · Ref: WUDU'),
    ('masjid-ar-rahma', 'Ramadan Iftar Fund', 'Help us serve free iftar to 300 people every night this Ramadan.', 90000, 81000, 20, null),
    ('masjid-al-huda', 'Children''s Library', 'Books and reading corner for our weekend school.', 20000, 4500, 60, null)
  ) as c(slug, title, story, goal, raised, days, bank)
where m.slug = c.slug;

-- Featured cards
insert into public.featured_items (mosque_id, title, body, cta_label, target_type, season, starts_at, ends_at)
select id, f.title, f.body, f.cta, f.tt::public.featured_target, f.season::public.featured_season, now() - interval '1 day', now() + f.days * interval '1 day'
from public.mosques m,
  (values
    ('masjid-an-noor', 'Community Moments', 'Join our weekly halaqa and grow in faith, gratitude and brotherhood.', 'Join Halaqa', 'event', 'always', 30),
    ('masjid-an-noor', 'Ramadan Moments', 'Embrace faith, patience, gratitude, and spiritual growth daily.', 'Ramadan Special', 'none', 'ramadan', 365)
  ) as f(slug, title, body, cta, tt, season, days)
where m.slug = f.slug;

update public.featured_items fi set target_id = (
  select e.id from public.events e where e.mosque_id = fi.mosque_id and e.title = 'Weekly Tafsir Halaqa')
where fi.target_type = 'event';

-- Donations ---------------------------------------------------------------
-- Sample donations for the demo masjid (An-Noor), Jan 2025 to today.
update public.mosques set currency = 'AED' where country = 'UAE';

select setseed(0.42);
insert into public.donations (mosque_id, campaign_id, amount, donated_on, method, donor_name, recorded_by)
select m.id,
  case when d.day >= date '2026-09-01' and random() < 0.45 then c.id end,
  round((50 + random() * random() * 2500)::numeric * (case when extract(month from d.day) in (3, 4) and extract(year from d.day) = 2025 then 2.2 when extract(month from d.day) = 2 and extract(year from d.day) = 2026 then 2.4 when extract(month from d.day) = 3 and extract(year from d.day) = 2026 then 1.8 else 1 end), 0),
  d.day,
  (array['cash', 'bank_transfer', 'online', 'card', 'cash', 'online']::public.donation_method[])[1 + floor(random() * 6)::int],
  case when random() < 0.35 then (array['Ahmed K.', 'Fatima R.', 'Yusuf A.', 'Maryam S.', 'Omar H.', 'Anonymous'])[1 + floor(random() * 6)::int] end,
  null
from public.mosques m
cross join lateral generate_series(date '2025-01-01', current_date, interval '1 day') as d(day)
left join public.campaigns c on c.mosque_id = m.id and c.title = 'New Wudu Area'
where m.slug = 'masjid-an-noor' and random() < 0.32;

-- Keep the demo campaign's total equal to its recorded donations.
update public.campaigns c set raised_amount = coalesce((select sum(amount) from public.donations d where d.campaign_id = c.id), 0)
where c.title = 'New Wudu Area';
