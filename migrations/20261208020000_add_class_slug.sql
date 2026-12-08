-- one url per class: scope rsvps to a class
--
-- Each class gets its own URL (e.g. /dec-12) and its own RSVP list. The page
-- filters by class_slug on read and writes it on insert. Existing rows (if
-- any) default to 'midnight-trap-hip-hop', the first class. No RLS or grant
-- needed: the existing anon select/insert policies are column-agnostic, and
-- no update/delete grant exists, so rows still can't be changed through the
-- API.

alter table public.rsvps
  add column if not exists class_slug text not null default 'midnight-trap-hip-hop';

create index if not exists rsvps_class_slug_created_idx
  on public.rsvps (class_slug, created_at);
