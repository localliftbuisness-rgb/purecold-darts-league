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

## Publish
GitHub repository → Settings → Pages. Choose GitHub Actions or the main branch/root option that is available in the repository. Confirm the deployment succeeds in Actions before sharing the live URL.
