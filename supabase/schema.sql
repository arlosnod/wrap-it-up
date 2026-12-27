-- Wrap It Up (Arlo & Gabe's Christmas takedown service): quote requests from the website survey.
-- Run this once in the Supabase SQL editor (or through the Supabase connector).
-- Safe to run again: it only creates what is missing.

create table if not exists public.quote_requests (
  id               uuid primary key default gen_random_uuid(),
  created_at       timestamptz not null default now(),

  -- who and where
  full_name        text not null check (char_length(full_name) between 2 and 120),
  email            text not null check (char_length(email) <= 254 and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  phone            text not null check (char_length(phone) between 7 and 30),
  street_address   text not null check (char_length(street_address) between 3 and 200),
  city             text check (char_length(city) <= 100),
  zip              text check (char_length(zip) <= 12),

  -- what they want taken down
  wants_tree       boolean not null default false,
  wants_lights     boolean not null default false,
  tree_height      text check (tree_height in ('under_6ft', '6_to_8ft', 'over_8ft', 'not_sure')),
  home_stories     text check (home_stories in ('1', '2', '3_plus', 'not_sure')),
  preferred_date   date,
  contact_method   text not null default 'text' check (contact_method in ('text', 'call', 'email')),
  notes            text check (char_length(notes) <= 1000),
  agreed_to_terms  boolean not null check (agreed_to_terms),

  -- for Arlo and Gabe to fill in as they work the list
  status           text not null default 'new' check (status in ('new', 'quoted', 'scheduled', 'done', 'declined')),
  quoted_price     numeric(8, 2),
  crew_notes       text,

  constraint wants_something check (wants_tree or wants_lights)
);

create index if not exists quote_requests_created_at_idx on public.quote_requests (created_at desc);
create index if not exists quote_requests_status_idx on public.quote_requests (status);

-- Lock the table down. With row level security on and no "select" rule,
-- the public website key can add a request but can never read anyone's details.
alter table public.quote_requests enable row level security;

revoke all on public.quote_requests from anon, authenticated;

-- The website may only fill in the survey columns, not status, price or crew notes.
grant insert (
  full_name, email, phone, street_address, city, zip,
  wants_tree, wants_lights, tree_height, home_stories,
  preferred_date, contact_method, notes, agreed_to_terms
) on public.quote_requests to anon;

drop policy if exists "Website visitors can submit a quote request" on public.quote_requests;
create policy "Website visitors can submit a quote request"
  on public.quote_requests
  for insert
  to anon
  with check (agreed_to_terms);

comment on table public.quote_requests is
  'Quote requests from the Christmas Takedown website survey. Read them in the Supabase Table Editor.';
