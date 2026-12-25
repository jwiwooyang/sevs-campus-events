# SEVS: Campus Event Booking System

SEVS (Sinta Event Starter) is a campus event booking system built as a joint project for our Database Administration and Web Development courses. Students browse events hosted by campus organizations, book tickets, pay, and keep their tickets in a wallet.

Live demo: https://sevs-campus-events.vercel.app

Built by Group 4 (Project Leader / Database Architect, Developer, Business Analyst, Documentation).

## What's in this repo

| Path | What it is |
| --- | --- |
| `src/`, `public/`, `prisma/` | The web app: Node.js + Express + Prisma 7 + PostgreSQL, with a plain HTML/CSS/JS front end |
| `SevsApi/` | The same app on ASP.NET Core + Entity Framework Core + MySQL, using the DBA final database ([how to run it](SevsApi/README.md)) |
| `phase1_schema.sql` | Hand-written Phase 1 PostgreSQL schema |
| `dba-final/campus_events.sql` | DBA final: MySQL 8 dump with DDL, sample data, views, stored procedures, triggers and roles |
| `dba-final/diagrams/` | ERD and DFD images |
| `dba-final/source/` | The dump split into scripts, plus the generator used to build the written documentation (member names replaced with placeholders) |

## Database

Ten core tables: `users`, `organizations`, `venues`, `categories`, `events`, `ticket_types`, `bookings`, `booking_items`, `payments`, `reviews`. The MySQL version adds an `audit_log` table filled by triggers.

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
3. Deploy. The `vercel-build` script generates the Prisma client, applies the migrations, and loads the demo data only if the database is empty, so redeploys keep live bookings.

To reset the live demo data, run `npm run seed` locally with `DATABASE_URL` pointing at the hosted database.

### Front end
Plain HTML, CSS and JavaScript in `public/`, served by Express.
- `index.html` home and event list, `event.html` tickets and payment, `ticket.html` a single ticket, `tickets.html` the ticket wallet
- `css/sevs.css` is the design system (PUP maroon and gold), `js/app.js` holds shared helpers and the ticket component
- The account menu in the top bar is a demo login: pick who you are booking as.
