# Groove Room — Dec 12 workshop page

One-page site for the Dec 12 hip-hop choreo workshop: event details + poster,
Pay $20 via Venmo button, RSVP form + live RSVP list with paid status, and
Abhi's bio (from github.com/abhi7cr/Abhi-Bio). The Dec 12 class caps at 25
spots — note the All That Dance booking is a Large Group Rental for 11–20
people, so 25 needs confirming with the studio.

## One URL per class

Each class has its own URL and its own RSVP list, named after the song and
style: `/midnight-trap-hip-hop` for the Dec 12 hip-hop class, and so on.
`/` always shows the latest class.
Amplify serves the same `public/index.html` for every class path
(`spa_fallback` in `amplify.jsonc`), and the page picks the class from the
URL, so asset paths in the page are root-relative (`/poster.webp`).

To add a class, add one entry to the `CLASSES` list at the top of
`public/index.html` (newest first) and push — no backend change is needed
per class. RSVPs are scoped by `class_slug`
(`migrations/20261208020000_add_class_slug.sql`); the page filters the list
by the class in the URL and writes `class_slug` on insert. The Venmo note is
per class too, so payments reconcile per class.

## Backend: AWS Amplify Gen 3 (only)

RSVPs live in the Amplify backend — Postgres table `public.rsvps` — reached
through the Amplify data API (PostgREST) from the page. No Supabase, no other
store. The page sends only the publishable key, so requests run as the `anon`
role; `migrations/20261208010805_create_rsvps.sql` grants anon select +
insert and adds matching RLS policies. No sign-in is needed to RSVP. No
update/delete grant is given, so rows can't be changed through the API.

## Files

- `public/index.html` — the page
- `public/poster.webp` — final approved poster
- `scripts/inject-backend-config.js` — build step: writes
  `public/backend-config.js` from `AMPLIFY_BACKEND_URL` /
  `AMPLIFY_BACKEND_PUBLISHABLE_KEY` (set by Amplify at deploy time and by
  `local run`). Both values are safe in browser code.
- `migrations/20261208010805_create_rsvps.sql` — the RSVP table + RLS
- `migrations/20261208020000_add_class_slug.sql` — per-class RSVP scope
- `amplify.jsonc` — app config (deploy build runs the inject script; output
  is `public/`)
- `amplify.local.json` — local project id (gitignored upstream)

## Develop locally

```bash
cd ~/workspace/groove-room/site
aws amplifygen3 local run        # needs Docker/Finch: backend + site at localhost
```

## Deploy (AWS Amplify Gen 3)

Prerequisites on the deploying machine: AWS CLI v2.43+ (includes
`aws amplifygen3`), Node 22.12+, and AWS credentials with Amplify
permissions (`aws sts get-caller-identity` must succeed).

```bash
cd ~/workspace/groove-room/site
aws amplifygen3 deploy                          # preview URL
aws amplifygen3 deploy --env production         # live URL
```

The first deploy creates the app + backend in the AWS account and applies the
migration to the preview branch's database; production deploy applies it to
the production branch. Each environment gets its own database.

Notes:
- `aws amplifygen3 local init` was already run here (app `groove-room`,
  `--type fullstack`). AWS CLI v2.43.4 is installed at `~/bin/aws` on this VM.
- The deploy was NOT run from this VM: no AWS credentials are configured here
  (`~/.aws` does not exist). Run the commands above from a machine with the
  user's AWS credentials, or configure them here first (`aws configure` /
  `aws sso login`).
- `db lint` warns about the anon insert policy (`check (true)`); that is
  intentional for this public signup list.

## Payment caveat

The Venmo button uses the prefilled link
`https://venmo.com/abhi7cr?txn=pay&amount=20&note=Groove+Room+Dec+12`.
Venmo no longer documents this format — it fills in $20 + note on phones with
the Venmo app, but test it on a phone before sharing; the plain profile link
`https://venmo.com/abhi7cr` is the fallback on the page. Venmo personal
accounts have no webhooks, so paid status on the RSVP list is self-reported
and must be reconciled against Venmo transactions by hand.
