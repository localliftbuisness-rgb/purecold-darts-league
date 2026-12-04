# Shared league database setup

The app's current browser preview is local-only. The SQL schema below prepares a shared Supabase database with public read access, player accounts, admin-only fixture/result management and replacement-player approval for swaps. **The front-end is not yet connected to Supabase**, so running this SQL alone will not make phones sync.

## 1. Create a free Supabase project
Create a project on the Supabase free plan. Keep the project URL and publishable/anon key private to your own setup workflow; never paste credentials into chat or commit a service-role key.

## 2. Create the schema
Open Supabase → SQL Editor, then run the complete contents of `supabase/schema.sql`. It creates the tables, row-level security policies and the agreed 2027 schedule:
- Monday, Tuesday, Wednesday and Friday: Break 301 and Lunch 301.
- Thursday: one All-together Killer session.

## 3. Create the first admin
Register your own player account through Supabase Auth first. In the Supabase SQL Editor, promote only your own profile to admin using your authenticated profile UUID from the Supabase dashboard:

```sql
update public.profiles
set role = 'admin'
where id = 'YOUR_AUTH_USER_UUID';
```

Replace the placeholder inside the SQL editor only. Do not send the UUID or any credential here. The admin role is needed to create/manage fixtures, enter results, close seasons and archive them.

## 4. Before the shared app goes live
The front-end still needs Supabase Auth and database integration. That work must:
- Read players, seasons, sessions, fixtures, results and swap requests from Supabase.
- Let players sign up and request/accept swaps using their own account.
- Restrict fixture/result/season administration to the admin role.
- Keep the 301 table and champions derived from saved, played results only.
- Archive a closed season without deleting player identities or lifetime history.
- Keep all secrets out of browser code; only the public publishable/anon key belongs in the client.

Do not enable public write access or use a service-role key in the browser. The SQL policies deliberately keep score and season administration restricted.
