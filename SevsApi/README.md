# SevsApi: SEVS on ASP.NET Core, EF Core and MySQL

The SEVS web app with a C# backend. ASP.NET Core serves the API and the HTML/CSS/JS front end, and Entity Framework Core reads and writes the `campus_events` MySQL database from our Database Administration final. It follows the **Database-First** approach: the C# models are generated from the existing database.

It is separate from the Node.js version in the rest of this repository, which stays the one that is deployed.

| | |
| --- | --- |
| .NET / ASP.NET Core | 10 (LTS) |
| EF Core | 10.0.16 |
| MySQL provider | `MySql.EntityFrameworkCore` 10.0.12 |
| Database | MySQL 8, `../dba-final/campus_events.sql` |

## Run it on a Mac

1. Install the tools (once):
   ```bash
   brew install --cask dotnet-sdk@10
   brew install mysql@8.4
   brew services start mysql@8.4
   ```
   Skip the MySQL lines if you already have MySQL 8 running.
2. Open a terminal in this `SevsApi` folder.
3. Run `./setup.sh` (once). It loads the database, creates a database account for the app, and saves the connection string in .NET User Secrets.
4. Run `dotnet run`, then open http://localhost:5080. Press `Ctrl+C` to stop it.

To put the original sample data back, run `./setup.sh --reset`.

## Where things are

| Path | What it is |
| --- | --- |
| `Models/Entities/` | One C# class per table and view, **generated** by the scaffold |
| `Data/SevsDbContext.cs` | The DbContext: `DbSet`s, keys, relationships. **Generated** |
| `Data/SevsDbContext.Custom.cs`, `Models/Entities/Event.Custom.cs` | Our additions as partial classes, safe from re-scaffolding |
| `Models/Dtos/` | What the API accepts (with validation rules) and returns |
| `Controllers/` | The API endpoints with async LINQ queries |
| `Infrastructure/` | Error responses and Manila-time dates |
| `Program.cs` | Connection string, dependency injection, start-up |
| `wwwroot/` | The front end. `manage.html` and `js/manage.js` are the create/edit/delete page |

## API

| Request | Does | Success | Errors |
| --- | --- | --- | --- |
| `GET /api/events?category=` | List published events | 200 | |
| `GET /api/events/{id}` | One event with seats left and reviews | 200 | 404 |
| `POST /api/events` | Create a draft with its ticket types | 201 | 400, 403 |
| `PUT /api/events/{id}` | Edit an event | 200 | 400, 404, 409 |
| `PATCH /api/events/{id}/status` | Publish or cancel | 200 | 400, 404, 409 |
| `DELETE /api/events/{id}` | Delete a draft | 204 | 404, 409 |
| `POST /api/bookings` | Book tickets | 201 | 400, 409 |
| `GET /api/bookings/{id}` | One booking | 200 | 404 |
| `POST /api/bookings/{id}/pay` | Pay (calls `sp_process_payment`) | 201 | 400, 404, 409 |
| `POST /api/bookings/{id}/cancel` | Cancel and refund (calls `sp_cancel_booking`) | 200 | 404, 409 |
| `GET /api/users` | Demo accounts | 200 | |
| `GET /api/users/{id}/bookings` | My Tickets | 200 | 404 |
| `GET /api/users/{id}/events` | An organizer's events with sales | 200 | 404 |
| `GET /api/organizations`, `/categories`, `/venues` | Dropdown lists | 200 | |

Errors look like `{ "error": "...", "errors": { "title": "..." } }`. The account menu is a demo login, so the API does not check passwords.

## How the models were generated

```bash
dotnet ef dbcontext scaffold "Name=ConnectionStrings:DefaultConnection" MySql.EntityFrameworkCore \
  --output-dir Models/Entities --context-dir Data --context SevsDbContext --no-onconfiguring --force
```

There are no EF Core migrations because the database is the source of truth. When the schema changes: run the `ALTER TABLE` in MySQL, run the same command again, then `dotnet build` and review the diff. Never edit the generated files; use the `.Custom.cs` ones.

## Check that data persists

1. Create an event on the Manage page (switch the account menu to Carla).
2. Stop the server with `Ctrl+C`, run `dotnet run` again, and refresh: the event is still there.
3. Or ask MySQL directly, also possible in MySQL Workbench:
   ```bash
   mysql -u root -p campus_events -e "SELECT event_id, title, status, created_at FROM events ORDER BY event_id DESC LIMIT 3"
   ```
   If the terminal says `mysql: command not found`, use `$(brew --prefix mysql@8.4)/bin/mysql` in place of `mysql`.
