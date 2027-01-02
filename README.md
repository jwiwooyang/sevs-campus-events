# SEVS: Campus Event Booking System

SEVS (Sinta Event Starter) is a campus event booking system built as a joint project for our Database Administration and Web Development courses. Students browse events hosted by campus organizations, book tickets, pay, and keep their tickets in a wallet.

Live demo: https://sevs-campus-events.vercel.app

Built by Group 4 (Project Leader / Database Architect, Developer, Business Analyst, Documentation).

## What's in this repo

| Path | What it is |
| --- | --- |
| `src/`, `public/`, `prisma/` | The web app: Node.js + Express + Prisma 7 + PostgreSQL, with a plain HTML/CSS/JS front end |
| `docs/database.md` | ERD and data dictionary for the web app's PostgreSQL database |
| `phase1_schema.sql` | Hand-written Phase 1 PostgreSQL schema |
| `dba-final/campus_events.sql` | DBA final: MySQL 8 dump with DDL, sample data, views, stored procedures, triggers and roles |
| `dba-final/diagrams/` | ERD and DFD images |
| `dba-final/source/` | The dump split into scripts, plus the generator used to build the written documentation (member names replaced with placeholders) |

## Database

Ten core tables, plus `sessions` and `login_attempts` for sign-in: `users`, `organizations`, `venues`, `categories`, `events`, `ticket_types`, `bookings`, `booking_items`, `payments`, `reviews`. The MySQL version adds an `audit_log` table filled by triggers.

MySQL highlights (`dba-final/`):
- 5 views and a `fn_seats_remaining` function
- Stored procedures `sp_book_tickets`, `sp_process_payment`, `sp_cancel_booking`, `sp_organization_report`, run as transactions with error handlers
- `SELECT ... FOR UPDATE` row locking so the last seats can't be oversold
- 9 triggers for business rules and the audit trail
- Roles `sevs_app` / `sevs_report` and an app user `sevs_web`

Restore the MySQL dump:

```bash
mysql -u root -p < dba-final/campus_events.sql
```

The `sevs_web` password in the dump (`ChangeMe!2026`) is a placeholder for local testing. Change it before using the database anywhere real.

## Run the web app

1. Install Node.js 20+ and PostgreSQL 16+.
2. Create a database: `createdb campus_events`
3. Copy `.env.example` to `.env` and put your PostgreSQL connection string in it.
4. `npm install`
5. `npm run migrate` (creates the tables and CHECK constraints)
6. `npm run seed` (demo organizations, users, venues, events, ticket types)
7. `npm run dev`, then open http://localhost:3000

`npm run studio` opens Prisma Studio to browse the tables.

## Deploy to Vercel

The app deploys to Vercel as is: `src/server.ts` exports the Express app, which runs as a Vercel Function, and `public/` is served by Vercel's CDN.

1. Import this repository in Vercel (framework preset: Express).
2. Add a hosted PostgreSQL database, for example Neon from the Vercel Marketplace (Storage tab), connected to the project. It sets `DATABASE_URL` (and `DATABASE_URL_UNPOOLED`, which migrations use when present).
3. Deploy. The `vercel-build` script generates the Prisma client, applies the migrations, and loads the demo data only if the database is empty, so redeploys keep live bookings. Preview deployments share the live database, so they skip the migrations and the demo data: a preview that needs a new migration only works fully after it is merged.

If you loaded local data while PostgreSQL was set to Manila time, run `npm run seed` again: older versions saved those times 8 hours off.

To reset the live demo data, run `npm run seed` locally with `DATABASE_URL` pointing at the hosted database.

### Front end
Plain HTML, CSS and JavaScript in `public/`, served by Express.
- `index.html` home and event list, `event.html` tickets and payment, `ticket.html` a single ticket, `tickets.html` the ticket wallet
- `css/sevs.css` is the design system (PUP maroon and gold), `js/app.js` holds shared helpers and the ticket component
- `login.html` signs in or creates an account. Bookings are private to the account that made them.

## Managing events

Organizers get a **Manage** link (`manage.html`) to create drafts with ticket types, edit them, publish, cancel and delete events. Cancelling a published event also cancels its bookings and marks their payments as refunded. Ticket types can be changed later, but one with bookings can't be removed or cut below the seats already booked. Price changes only affect new bookings.

## Accounts

- Demo attendees: `ana@school.edu` and `ben@school.edu`, password `sevs-demo`. They are public, so anyone can see their bookings.
- New sign-ups are attendees. Only organizers and admins can create events, and organizers can change only their own.
- The demo organizer, `carla@school.edu`, is locked until you give it a private password: `npm run set-password -- carla@school.edu` (uses `DATABASE_URL`).
- Sign-ins last 7 days and are stored in the `sessions` table.
- Unpaid bookings hold their seats for 24 hours, then are cancelled. Students can also cancel an unpaid booking themselves from its ticket page.
- After 10 wrong passwords for one account from the same network in 15 minutes, sign-in is paused.

## Tests

`npm run typecheck` checks the types. `npm test` runs the API tests against the local database in `.env` (run `npm run migrate` first); it refuses any database that isn't local, and removes the data it makes. Both run on every pull request through GitHub Actions.
