-- sign-in required to rsvp (google / github via amplify backend auth)
--
-- Each RSVP row belongs to the signed-in user: user_id is auth.uid() (text,
-- per the Amplify docs). The attendee list stays public to view (anon
-- select); only a signed-in user can add a row, only for themselves, at most
-- one per class, and only they can change their own row (to flip paid after
-- paying on Venmo). Assumes no anonymous RSVP rows exist yet — true while
-- the backend has never deployed.
alter table public.rsvps
  add column if not exists user_id text not null default auth.uid();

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
