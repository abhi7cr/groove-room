-- fix class_slug default: the applied migration defaulted it to 'dec-12';
-- the class slug is now 'midnight-trap-hip-hop'. Move the default and any
-- rows written under the old slug. (The slug rename edited the applied file,
-- which broke its checksum, so the change lives here instead — applied
-- migrations are never edited.)

alter table public.rsvps
  alter column class_slug set default 'midnight-trap-hip-hop';

update public.rsvps
  set class_slug = 'midnight-trap-hip-hop'
  where class_slug = 'dec-12';
