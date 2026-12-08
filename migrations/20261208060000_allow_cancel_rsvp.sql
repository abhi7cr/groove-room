-- let signed-in users cancel their own rsvp (needed so a waitlisted
-- person can move up when a spot opens)
--
-- Own-row delete only: a user can delete their own row and no one
-- else's (RLS policy), and signed-out visitors can't delete at all
-- (no delete grant for anon).
grant delete on public.rsvps to authenticated;

create policy "rsvps_delete_own" on public.rsvps for delete
  to authenticated using ((select auth.uid()) = user_id);
