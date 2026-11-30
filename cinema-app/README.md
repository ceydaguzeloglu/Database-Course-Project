# Cinema Ticket System - Application (Member 4)

A Python application with a web interface and a console menu that connects to the group's MySQL database
(`CinemaTicketSystem`) and lets a user browse movies, see the screening schedule,
check free seats, buy and cancel tickets, and view an occupancy/revenue report.

## Folder layout

| Path | Purpose |
|---|---|
| `sql/00_core_sample_data.sql` | Sample rows for `Category`, `Movie`, `Customer` (needed by `02_sample_data.sql`) |
| `sql/03_extra_showtimes.sql` | Optional: more showtimes and ticket sales for a realistic demo |
| `app/db.py` | MySQL connection (settings from `.env`), commit/rollback helper |
| `app/repository.py` | Every SQL statement the app runs (parameterised queries) |
| `app/main.py` | Console menu |
| `app/web.py`, `app/templates/`, `app/static/` | Web interface (Flask) |

## Quick start on a new Windows PC

1. Install the tools once (skip what is already installed), then run **MySQL Configurator**
   from the Start menu and set a root password:
   ```
   winget install Python.Python.3.12
   winget install Git.Git
   winget install Oracle.MySQL
   ```
2. Get the project: `git clone https://github.com/ceydaguzeloglu/Database-Course-Project.git`
3. In `cinema-app`, double-click **`setup.bat`** and type the MySQL root password.
   It builds the database from all SQL scripts, installs the Python packages and writes `.env`.
4. Double-click **`start.bat`**: the app starts and the browser opens http://127.0.0.1:5000.
   Keep that window open; close it to stop the app.

Running `setup.bat` again rebuilds the database with the original sample data (it asks first).

## Manual setup (Windows, MySQL 8.0.16+)

1. Build the database. From the repository root run the scripts **in this order**
   (enter your MySQL root password when asked):

   ```
   mysql -u root -p < database.sql
   mysql -u root -p < cinema-app/sql/00_core_sample_data.sql
   mysql -u root -p < cinema-db-backend/01_database_implementation.sql
   mysql -u root -p < cinema-db-backend/02_sample_data.sql
   mysql -u root -p < cinema-app/sql/03_extra_showtimes.sql
   ```

   `03_extra_showtimes.sql` is optional: it adds showtimes for the other movies and some
   ticket sales (one screening is sold out) so the seat maps and the report look realistic.

   To start over, first run `mysql -u root -p -e "DROP DATABASE CinemaTicketSystem;"`.

2. Install the Python driver (inside `cinema-app`):

   ```
   python -m venv .venv
   .venv\Scripts\pip install -r requirements.txt
   ```

3. Copy `.env.example` to `.env` and write your MySQL password in `DB_PASSWORD`.

4. Run the application (inside `cinema-app`):

   **Web interface** – then open http://127.0.0.1:5000 in a browser:

   ```
   .venv\Scripts\python -m app.web
   ```

   **Console menu:**

   ```
   .venv\Scripts\python -m app.main
   ```

## Web interface

| Page | What it does |
|---|---|
| Movies & showtimes (`/`) | Showtime cards with free-seat counts, movie list with search |
| Showtime (`/showtime/<id>`) | Clickable seat map (free / sold / your choice) and booking form; new customers are registered on the fly |
| My tickets (`/tickets`) | A customer's tickets by e-mail, with cancel |
| Report (`/report`) | Totals plus occupancy bar and revenue per showtime |

`app/web.py` only handles pages and forms; all SQL still lives in `app/repository.py`,
so the web and console interfaces share the same queries and the same safety checks.
Templates are in `app/templates/`, styles in `app/static/style.css`.

## Console menu

```
 1. List / search movies
 2. Screening schedule
 3. Available seats for a showtime
 4. Buy a ticket
 5. My tickets
 6. Cancel a ticket
 7. Occupancy & revenue report
 0. Exit
```

## Design notes

- **SQL injection:** user input is always passed as a query parameter (`%s`), never
  concatenated into SQL text.
- **Double booking:** `buy_ticket` locks the showtime row (`SELECT ... FOR UPDATE`),
  checks the seat exists in that hall, then inserts. The table's
  `UNIQUE (showtime_id, seat_number)` constraint is the final guard; a duplicate is
  reported to the user as "seat already sold".
- **Transactions:** every operation runs inside `db.transaction()`, which commits on
  success and rolls back on any error.
- **Hall consistency:** the ticket's `hall_id` is always copied from the showtime,
  so the composite foreign keys added in `01_database_implementation.sql` are satisfied.

## Tested

Run against MySQL 8.4.9 with the scripts above: listing/searching movies, schedule,
free seats, selling a ticket, rejecting an already-sold seat, rejecting a seat that is
not in the hall, rejecting an unknown showtime, cancelling only one's own ticket,
and the occupancy/revenue report.
