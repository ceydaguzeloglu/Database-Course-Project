"""Data-access functions: every SQL statement the application runs lives here.

All queries use parameter placeholders (%s), so user input is never pasted
into SQL text. This prevents SQL injection.
"""
from mysql.connector import errorcode, errors

from app.db import transaction


class BookingError(Exception):
    """Raised when a ticket cannot be sold (bad seat, seat taken, ...)."""


# ---------- Movies & showtimes -------------------------------------------

def list_movies(search=None):
    sql = """
        SELECT m.movie_id, m.title, c.category_name, m.duration_minutes, m.release_year
        FROM Movie AS m
        JOIN Category AS c ON c.category_id = m.category_id
        WHERE %(q)s IS NULL
           OR m.title LIKE CONCAT('%%', %(q)s, '%%')
           OR c.category_name LIKE CONCAT('%%', %(q)s, '%%')
        ORDER BY m.title
    """
    with transaction() as cur:
        cur.execute(sql, {"q": search or None})
        return cur.fetchall()


def list_showtimes(movie_id=None):
    sql = """
        SELECT sh.showtime_id, m.title, h.hall_name, sh.start_time, sh.ticket_price,
               (SELECT COUNT(*) FROM Seat AS s WHERE s.hall_id = sh.hall_id)
             - (SELECT COUNT(*) FROM Ticket AS t WHERE t.showtime_id = sh.showtime_id)
               AS available_seats
        FROM Showtime AS sh
        JOIN Movie AS m ON m.movie_id = sh.movie_id
        JOIN Hall  AS h ON h.hall_id  = sh.hall_id
        WHERE %(movie_id)s IS NULL OR sh.movie_id = %(movie_id)s
        ORDER BY sh.start_time, sh.showtime_id
    """
    with transaction() as cur:
        cur.execute(sql, {"movie_id": movie_id})
        return cur.fetchall()


def get_showtime(showtime_id):
    sql = """
        SELECT sh.showtime_id, sh.hall_id, sh.ticket_price, sh.start_time,
               m.title, h.hall_name
        FROM Showtime AS sh
        JOIN Movie AS m ON m.movie_id = sh.movie_id
        JOIN Hall  AS h ON h.hall_id  = sh.hall_id
        WHERE sh.showtime_id = %s
    """
    with transaction() as cur:
        cur.execute(sql, (showtime_id,))
        return cur.fetchone()


def list_available_seats(showtime_id):
    sql = """
        SELECT s.seat_number
        FROM Showtime AS sh
        JOIN Seat AS s ON s.hall_id = sh.hall_id
        WHERE sh.showtime_id = %s
          AND NOT EXISTS (
              SELECT 1 FROM Ticket AS t
              WHERE t.showtime_id = sh.showtime_id
                AND t.seat_number = s.seat_number
          )
        ORDER BY s.seat_number
    """
    with transaction() as cur:
        cur.execute(sql, (showtime_id,))
        return [row["seat_number"] for row in cur.fetchall()]


def list_seats_with_status(showtime_id):
    """Every seat of the showtime's hall, with sold = 1 if a ticket exists for it."""
    sql = """
        SELECT s.seat_number,
               EXISTS (
                   SELECT 1 FROM Ticket AS t
                   WHERE t.showtime_id = sh.showtime_id
                     AND t.seat_number = s.seat_number
               ) AS sold
        FROM Showtime AS sh
        JOIN Seat AS s ON s.hall_id = sh.hall_id
        WHERE sh.showtime_id = %s
        ORDER BY s.seat_number
    """
    with transaction() as cur:
        cur.execute(sql, (showtime_id,))
        return cur.fetchall()


# ---------- Customers ------------------------------------------------------

def find_customer_by_email(email):
    sql = """
        SELECT customer_id, first_name, last_name, email, phone
        FROM Customer WHERE email = %s
    """
    with transaction() as cur:
        cur.execute(sql, (email,))
        return cur.fetchone()


def add_customer(first_name, last_name, email, phone=None):
    sql = """
        INSERT INTO Customer (first_name, last_name, email, phone)
        VALUES (%s, %s, %s, %s)
    """
    with transaction() as cur:
        cur.execute(sql, (first_name, last_name, email, phone or None))
        return cur.lastrowid


# ---------- Tickets --------------------------------------------------------

def buy_ticket(customer_id, showtime_id, seat_number):
    """Sells one seat for one showtime and returns the new ticket_id.

    The showtime row is locked (FOR UPDATE) while we check and insert, and the
    UNIQUE (showtime_id, seat_number) constraint is the final guard if two
    people try to buy the same seat at the same moment.
    """
    seat_number = seat_number.strip().upper()
    with transaction() as cur:
        cur.execute(
            "SELECT hall_id, ticket_price FROM Showtime WHERE showtime_id = %s FOR UPDATE",
            (showtime_id,),
        )
        showtime = cur.fetchone()
        if showtime is None:
            raise BookingError("Showtime not found.")

        cur.execute(
            "SELECT 1 FROM Seat WHERE hall_id = %s AND seat_number = %s",
            (showtime["hall_id"], seat_number),
        )
        if cur.fetchone() is None:
            raise BookingError(f"Seat {seat_number} does not exist in this hall.")

        try:
            cur.execute(
                """
                INSERT INTO Ticket (customer_id, showtime_id, hall_id, seat_number, price)
                VALUES (%s, %s, %s, %s, %s)
                """,
                (customer_id, showtime_id, showtime["hall_id"], seat_number,
                 showtime["ticket_price"]),
            )
        except errors.IntegrityError as exc:
            if exc.errno == errorcode.ER_DUP_ENTRY:
                raise BookingError(f"Seat {seat_number} is already sold for this showtime.") from exc
            raise
        return cur.lastrowid


def list_customer_tickets(customer_id):
    sql = """
        SELECT t.ticket_id, m.title, h.hall_name, sh.start_time, t.seat_number,
               t.price, t.sale_timestamp
        FROM Ticket AS t
        JOIN Showtime AS sh ON sh.showtime_id = t.showtime_id
        JOIN Movie    AS m  ON m.movie_id     = sh.movie_id
        JOIN Hall     AS h  ON h.hall_id      = t.hall_id
        WHERE t.customer_id = %s
        ORDER BY sh.start_time
    """
    with transaction() as cur:
        cur.execute(sql, (customer_id,))
        return cur.fetchall()


def cancel_ticket(ticket_id, customer_id):
    """Deletes a ticket only if it belongs to the given customer."""
    with transaction() as cur:
        cur.execute(
            "DELETE FROM Ticket WHERE ticket_id = %s AND customer_id = %s",
            (ticket_id, customer_id),
        )
        return cur.rowcount == 1


# ---------- Reports --------------------------------------------------------

def occupancy_report():
    """Same logic as Query 4 + Query 5 in cinema-db-backend/03_presentation_queries.sql."""
    sql = """
        SELECT sh.showtime_id, m.title, h.hall_name, sh.start_time,
               COALESCE(cap.total_seats, 0) AS total_seats,
               COALESCE(sales.sold_seats, 0) AS sold_seats,
               ROUND(100.0 * COALESCE(sales.sold_seats, 0)
                     / NULLIF(cap.total_seats, 0), 2) AS occupancy_pct,
               COALESCE(sales.revenue, 0) AS revenue
        FROM Showtime AS sh
        JOIN Movie AS m ON m.movie_id = sh.movie_id
        JOIN Hall  AS h ON h.hall_id  = sh.hall_id
        LEFT JOIN (SELECT hall_id, COUNT(*) AS total_seats
                   FROM Seat GROUP BY hall_id) AS cap
               ON cap.hall_id = sh.hall_id
        LEFT JOIN (SELECT showtime_id, COUNT(*) AS sold_seats, SUM(price) AS revenue
                   FROM Ticket GROUP BY showtime_id) AS sales
               ON sales.showtime_id = sh.showtime_id
        ORDER BY sh.start_time, sh.showtime_id
    """
    with transaction() as cur:
        cur.execute(sql)
        return cur.fetchall()
