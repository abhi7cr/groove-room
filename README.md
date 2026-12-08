# Groove Room — Dec 12 workshop page

One-page site for the Dec 12 hip-hop choreo workshop: event details + poster,
RSVP form + live RSVP list (names visible to signed-in users only — only
the count is public; payment is handled in WhatsApp, not on the site), and Abhi's bio (from github.com/abhi7cr/Abhi-Bio). The Dec 12 class caps at 25
spots — note the All That Dance booking is a Large Group Rental for 11–20
people, so 25 needs confirming with the studio.

## Favicon & link previews

`public/favicon.png` (512×512) and `public/apple-touch-icon.png` (180×180)
are resized from the Groove Room studio photo (`public/home-photo.jpg`).
The page head links both and sets Open Graph + Twitter Card tags with
`home-photo.jpg` (640×640) as the share image, so pasting the site link in
WhatsApp/iMessage shows the photo. The tags are static — every class path
shares the same preview image.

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
by the class in the URL and writes `class_slug` on insert.

## Waitlist

When a class fills its cap (25), up to 5 more people can join the waitlist
(30 total). No extra column: status is derived from RSVP order — the first
25 by `created_at` are in, the rest are waitlisted, and if someone cancels
the next waitlisted person moves up automatically. The class page shows the
waitlist under its own heading and tells a new joiner their position; the
workshops list shows waitlist spots left once a class is full. Cancelling:
the RSVP form shows a Cancel RSVP button (with a confirm step) once you're
on the list — it deletes your own row only
(`migrations/20261208060000_allow_cancel_rsvp.sql` grants `authenticated`
DELETE with an own-row policy); that's what frees a spot for the waitlist.

## Sign-in required to RSVP (Google / GitHub)

RSVPs require signing in with Google or GitHub, through Amplify Gen 3
backend auth (managed Better Auth). Email sign-up is off, so Google/GitHub
are the only way to create an account; the same person signing in with both
links to one account (`accountLinking`, trusted providers google + github).
The attendee list is private — only the RSVP count is public. Names are
visible to signed-in users only (anon may select class_slug, not name —
see migrations/20261208050000_private_rsvp_list.sql).

How it works:

- `amplify.jsonc` → `backend.auth`: `appName`, `emailAndPassword`
  (`disableSignUp: true`), `socialProviders.google` + `.github`. The client
  IDs are placeholders until the OAuth apps exist; the secrets are
  `${env:NAME}` references, never in the repo.
- The page loads the client SDK from `public/amplifygen3.js` — the UMD
  bundle of `@aws-amplifygen3/backend-client-js` v1.0.0, vendored so the page
  needs no build step or CDN. To update it: `npm pack
  @aws-amplifygen3/backend-client-js@<version>` and copy
  `package/dist/umd/amplifygen3.js` over it.
- `public/index.html` creates the client on every load (required for token
  mode), shows Google/GitHub buttons when signed out, and gates the RSVP
  form on `auth.getSession()`. Data calls go through
  `backend.from('rsvps')`, which attaches the session token.
- `migrations/20261208030000_require_auth_rsvps.sql`: adds `user_id text`
  (`auth.uid()`), a unique `(class_slug, user_id)` index (one RSVP per user
  per class), revokes anon insert, and grants `authenticated` select/insert/
  update with own-row policies. Anon keeps only a `class_slug` select
  (count only — the list went private in
  `migrations/20261208050000_private_rsvp_list.sql`).

Setup the owner must do (in order — a deploy has to succeed first, so the
backend URL exists):

1. Deploy once and note the backend URL (`aws amplifygen3 backend info
   --env preview`).
2. Google Cloud Console → create an OAuth client (web app) with redirect URI
   `<backend URL>/auth/callback/google`; note the client ID + secret.
3. GitHub Settings → Developer settings → OAuth Apps → New OAuth App with
   Authorization callback URL `<backend URL>/auth/callback/github`; note the
   client ID + secret.
4. Put the real client IDs in `amplify.jsonc` (replace the REPLACE_WITH_*
   placeholders), and store the secrets per environment:
   `printf %s "$GOOGLE_CLIENT_SECRET" | aws amplifygen3 var set GOOGLE_CLIENT_SECRET --secret --scope BACKEND --env preview`
   (same for `GITHUB_CLIENT_SECRET`). A deploy fails with
   `CONFIG_RETRIEVAL_FAILED` if a secret is missing.
5. Deploy. Local testing: put the secrets in `.secrets/client_secrets.env`
   (gitignored) and run `aws amplifygen3 local run`.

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
- `migrations/20261208030000_require_auth_rsvps.sql` — sign-in required to
  RSVP (user_id, own-row policies, one RSVP per user per class)
- `public/amplifygen3.js` — vendored UMD bundle of
  `@aws-amplifygen3/backend-client-js` v1.0.0 (sign-in + data API)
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

## Payment

Payment is not on the site: Abhi collects the $20 in WhatsApp (Venmo
@abhi7cr) and reconciles against his Venmo transactions by hand. The site
only records RSVPs — names and spots left. The `paid` column in the `rsvps`
table is unused since the payment section was removed; it can be dropped in
a future migration if desired.
