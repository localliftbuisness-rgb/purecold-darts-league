# Purecold Darts League

Mobile-first web app for the Purecold works darts league.

## League rules in this build
- 301 sessions: Monday, Tuesday, Wednesday and Friday at break and lunch.
- Thursday: one Killer session.
- Create 301 fixtures, then record the result when played.
- Record 180s against the player who hit them.
- Request a replacement for a player who is unavailable; the replacement must accept before the fixture changes.
- Season close-down cancels unplayed sessions and fixtures, locks the final table, and calculates the 301, Killer and (if earned) 180 champions.
- Starting the next season archives the previous season and begins with fresh points.

## Current implementation status
- The browser preview now has local schedule, fixture, result, swap-request, Killer-winner, 180 and season-close-down workflows.
- **This preview still stores data in that browser only. It is not yet a shared league app.** Other phones will not see the same players, fixtures or results until Supabase authentication and database reads/writes are connected and tested.
- The Supabase schema and 2027 session seed are in `supabase/schema.sql`. See `SUPABASE_SETUP.md` before enabling shared use.

## Publish with Netlify
This project is a static site stored in the repository root. Connect the existing Netlify site to this GitHub repository and deploy the `main` branch with a blank build command and `.` as the publish directory. Netlify then publishes new commits automatically. Keep the existing site URL and confirm the production deploy succeeds in Netlify before sharing updates.

The current browser app is still local-data-only. A public website link does not make player data shared between phones; Supabase authentication and database integration must be completed and tested before the league is ready for shared use.
