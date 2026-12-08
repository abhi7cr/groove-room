-- create rsvps
--
-- RSVP list for the Groove Room Dec 12 workshop. The list is intentionally
-- public: anyone with the page link can see who is coming and add their own
-- RSVP. Names and paid status are the only columns, and there is no
-- update/delete grant, so rows can only be added and read through the API.

create table public.rsvps (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  paid boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.rsvps enable row level security;

-- Signed-out visitors read the list (anon role = request with only the
-- publishable key). Per the Amplify docs, grant anon only the operations
-- signed-out visitors need, and pair each with a policy.
create policy "rsvps_select_anon" on public.rsvps
  for select to anon using (true);

-- Signed-out visitors add their own RSVP (name + self-reported paid status).
create policy "rsvps_insert_anon" on public.rsvps
  for insert to anon with check (true);

grant select, insert on public.rsvps to anon;

-- Note: `db lint` flags a write policy whose check is `true` as a warning.
-- That is intentional here: this is a public signup list, not users' private
-- data. No update or delete grant is given, so rows can't be changed or
-- removed through the data API; corrections happen in the dashboard.
