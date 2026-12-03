-- EXAMPLE ONLY. FAKE ROWS. NOT REAL ORGANISATIONS.
-- For local development and screenshots. Never run against staging or production, and never listed in
-- supabase/config.jsonc [db.seed]. Real partners are added by the founder after verifying them in person.

insert into public.partner_orgs
  (slug, name, type, city, lat, lon, jumuah, new_muslim_circle, contact_url, schools, verified_at, active)
values
  ('example-masjid-one', 'EXAMPLE Masjid One (fake)', 'masjid', 'Toronto', 43.65, -79.38,
   '{"time": "13:30", "language": "English"}'::jsonb, null,  -- an object, as the /directory contract declares
   'https://example.invalid/masjid-one', array['hanafi', 'shafii'], current_date, true),
  ('example-circle-two', 'EXAMPLE New Muslim Circle Two (fake)', 'circle', 'Mississauga', 43.59, -79.64,
   null, '{"day": "Sunday", "time": "10:00", "frequency": "weekly"}'::jsonb,
   'https://example.invalid/circle-two', array['maliki'], current_date, true),
  ('example-org-stale', 'EXAMPLE Org Verified Long Ago (fake)', 'org', 'Ottawa', 45.42, -75.70,
   null, null, null, array[]::text[], current_date - 800, true)
on conflict (slug) do nothing;
