# Migrate

A web-based rental listing platform connecting students of **Presbyterian University of East Africa** to vacant houses in **Thogoto and Kikuyu**, Kenya. Students browse, filter, save favourites and contact landlords; landlords and agents post and manage listings; administrators moderate. Payments, leases and in-app chat are out of scope for the first release.

## Stack

Static HTML5 / CSS3 / vanilla JavaScript front end, Supabase (Auth, Postgres, Storage) back end, Google Maps for maps (OpenStreetMap/Leaflet fallback when no key is set). There is no build step. The existing architecture already matched the proposal, so it was kept rather than rewritten.

## Run locally

Prerequisites: Node 18+.

```bash
npm install        # dev dependency only: jsdom, used by the tests
npm start          # static dev server on http://localhost:8080
npm test           # page/logic tests (jsdom + in-memory fake Supabase) (jsdom + in-memory fake Supabase)
```

## Configuration

| Setting | Where | Public? |
|---|---|---|
| Supabase URL and **publishable** key | `js/supabaseClient.js` | Public by design; Row Level Security is the protection |
| Google Maps API key | `js/config.js` → `GOOGLE_MAPS_API_KEY` | Public in the browser, so **restrict it** in Google Cloud Console to your site's HTTP referrers and the Maps JavaScript API only |
| Campus coordinates | `js/config.js` → `CAMPUS` | Public. Verify against the real gate location |

Never put the Supabase **service-role** key in this repository or in any browser file. If it was ever committed, rotate it.

## Database

`supabase/migrations/20261027000000_migrate_overhaul.sql` establishes moderation, constraints, indexes, role-protection triggers, Row Level Security and storage policies. Existing listings are backfilled as `approved`. The follow-up migration `20261209000000_requeue_edited_listings.sql` returns a listing to `pending` when its owner materially changes the advertised details or adds, edits or removes listing photos; changing only availability does not require another review. Apply both migrations in timestamp order. Back up first (Dashboard → Database → Backups), then apply them using Supabase CLI or the SQL editor.

Create the first administrator manually (never from the app):

```sql
update public.profiles set role = 'admin' where id = '<auth user uuid>';
```

Rollback: new columns can be dropped and the previous policies re-created from your backup/dump.

## Database tests

`tests/db/run.sh` applies both migrations twice to a throwaway local Postgres (with a Supabase stub) and runs RLS, constraint, storage and moderation-regression checks:

```bash
PGHOST=<socket dir> PGPORT=<port> PGUSER=<user> tests/db/run.sh
```

These prove the policies as written, not the behaviour of the real hosted project. GitHub Actions runs both `npm test` and this database test suite on pushes to the working branches and on pull requests to `main`.

## Project documentation

- [Software Requirements Specification](docs/SRS.md)
- [System design, architecture and ERD](docs/SYSTEM_DESIGN.md)
- [Functional, security and user-evaluation test plan](docs/TEST_PLAN.md)

## Deployment

Any static host works (Netlify, Vercel, GitHub Pages). Add a `Sitemap:` line to `robots.txt` with your real domain. In Supabase Auth settings, set the Site URL and redirect URLs to the deployed domain.

## Known limitations

- The repository includes automated SQL tests against a throwaway local Postgres/Supabase stub and page-level tests using jsdom with an in-memory fake Supabase client. These are not substitutes for end-to-end testing against the hosted Supabase project. Registration, login, photo upload and browser journeys still require live end-to-end verification.
- Turn on leaked-password protection in the Supabase dashboard (Auth → Passwords).
- Google Maps has not been tested with a real key; the OpenStreetMap fallback is used until one is configured.
- Distances are straight-line (Haversine), not road distance, and are labelled that way.
- Listings are moderated but landlords are **not** independently verified; the site makes no verification claim.
- No sitemap yet (needs the production domain); `supabase-js` is loaded from a pinned CDN version.
- A basic web app manifest is included; a service worker/offline mode is not implemented, so Migrate is not yet a full offline-capable PWA.
