# Shared league database — next phase

The current app is a local preview. To make everyone see the same players and results, connect a shared database such as Supabase.

Before enabling public shared writes:
1. Create the database tables for players, matches and knockouts.
2. Enable Row Level Security on every table.
3. Define who may register players, submit results and correct mistakes.
4. Protect admin actions separately.
5. Use only the public anon key in browser code. Never put a service-role key or private credential in this app.

League rules and admin permissions should be agreed before public write access is enabled.
