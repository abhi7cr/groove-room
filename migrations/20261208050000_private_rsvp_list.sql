-- attendee list is private: only the count is public
--
-- Anonymous visitors may count RSVPs (the public spots-left number) but
-- may no longer read names. The rsvps_select_anon policy still says
-- using (true), but the column grant below is what enforces it: anon can
-- select class_slug only, so any query for name fails with a permission
-- error. Signed-in users keep full read access via the existing
-- authenticated select grant + rsvps_select_auth policy.
-- The page branches on session: it selects only class_slug when signed
-- out, and name/created_at when signed in.
revoke select on public.rsvps from anon;
grant select (class_slug) on public.rsvps to anon;
