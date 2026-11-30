# Cinema Ticket System - Backend & Database Implementation

COME381 Database course project (MySQL). This folder contains the Hall, Seat and
Showtime implementation, the Ticket integration, sample data and the demonstration queries.

## Files

| File | Purpose |
|---|---|
| `01_database_implementation.sql` | Creates `Hall`, `Seat`, `Showtime` and integrates `Ticket` |
| `02_sample_data.sql` | Inserts sample halls, seats, showtimes and one optional test ticket |
| `03_presentation_queries.sql` | Five demonstration queries (schedule, available seats, sold seats, occupancy, revenue) |

## Prerequisites

- MySQL 8.0.16 or newer (needed for `CHECK` constraints)
- Database `CinemaTicketSystem` with `Customer`, `Movie` and `Ticket` already created
- `Ticket` empty before step 1; `Movie` and `Customer` contain at least one row before step 2

## Run order

1. `01_database_implementation.sql`
2. `02_sample_data.sql`
3. `03_presentation_queries.sql`

Run each file once, in order, using a single connection (session variables are used).

## Design notes

- Each seat belongs to one hall; seat labels are unique within a hall.
- `Ticket.hall_id` is added so composite foreign keys enforce that the ticket's hall
  matches the showtime's hall and that the seat exists in that hall.
- `UNIQUE (showtime_id, seat_number)` prevents double-booking a seat.
- Limitation: two showtimes in the same hall with different start times may still overlap in duration.

## Status

The scripts have not been executed against the group's database. Test them before relying on the results.
