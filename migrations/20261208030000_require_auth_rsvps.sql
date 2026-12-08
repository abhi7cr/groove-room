-- sign-in required to rsvp (google via amplify backend auth)
--
-- Each RSVP row belongs to the signed-in user: user_id is auth.uid() (text,
-- per the Amplify docs). The attendee list stays public to view (anon
-- select); only a signed-in user can add a row, only for themselves, at most
-- one per class, and only they can change their own row (to flip paid after
-- paying on Venmo).
--
-- NOTE: auth.uid() returns NULL in a migration session (no signed-in user),
-- so the column can't be added NOT NULL with that default in one step while
-- rows exist. The deployed table held only pre-login test rows, so this
-- migration deletes them (clean slate — anyone re-RSVPs after signing in).
alter table public.rsvps
  add column if not exists user_id text;

delete from public.rsvps where user_id is null;

alter table public.rsvps
  alter column user_id set not null,
  alter column user_id set default auth.uid();

create unique index if not exists rsvps_class_user_unique
  on public.rsvps (class_slug, user_id);
create index if not exists rsvps_user_idx on public.rsvps (user_id);

-- Signed-out visitors can no longer add RSVPs.
revoke insert on public.rsvps from anon;
drop policy if exists "rsvps_insert_anon" on public.rsvps;

grant select, insert, update on public.rsvps to authenticated;

-- Signed-in users read the public attendee list, same as anon.
create policy "rsvps_select_auth" on public.rsvps for select
  to authenticated using (true);

create policy "rsvps_insert_own" on public.rsvps for insert
  to authenticated with check ((select auth.uid()) = user_id);

create policy "rsvps_update_own" on public.rsvps for update
  to authenticated using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
