"""Cinema Ticket System - console application.

Run from the cinema-app folder:
    python -m app.main
"""
from mysql.connector import Error as MySQLError

from app import repository as repo


# ---------- small console helpers ------------------------------------------

def print_table(rows, columns):
    """Prints a list of dicts as an aligned text table. columns = [(key, header), ...]"""
    if not rows:
        print("  (no records)")
        return
    cells = [[str(row[key]) if row[key] is not None else "-" for key, _ in columns] for row in rows]
    widths = [max(len(header), *(len(r[i]) for r in cells)) for i, (_, header) in enumerate(columns)]
    line = "  " + "  ".join(h.ljust(w) for (_, h), w in zip(columns, widths))
    print(line)
    print("  " + "  ".join("-" * w for w in widths))
    for r in cells:
        print("  " + "  ".join(c.ljust(w) for c, w in zip(r, widths)))


def ask(prompt, required=True):
    while True:
        value = input(f"{prompt}: ").strip()
        if value or not required:
            return value
        print("  This field is required.")


def ask_int(prompt):
    while True:
        value = input(f"{prompt}: ").strip()
        if value.isdigit():
            return int(value)
        print("  Please enter a number.")


def get_or_create_customer():
    email = ask("Customer e-mail")
    customer = repo.find_customer_by_email(email)
    if customer:
        print(f"  Welcome back, {customer['first_name']} {customer['last_name']}.")
        return customer["customer_id"]
    print("  No customer with this e-mail. Let's register a new one.")
    first = ask("First name")
    last = ask("Last name")
    phone = ask("Phone (optional)", required=False)
    customer_id = repo.add_customer(first, last, email, phone)
    print(f"  Customer registered (id {customer_id}).")
    return customer_id


# ---------- menu actions -----------------------------------------------------

def show_movies():
    search = ask("Search title or category (Enter for all)", required=False)
    print_table(repo.list_movies(search), [
        ("movie_id", "ID"), ("title", "Title"), ("category_name", "Category"),
        ("duration_minutes", "Min"), ("release_year", "Year"),
    ])


def show_showtimes():
    movie = input("Movie ID to filter (Enter for all): ").strip()
    rows = repo.list_showtimes(int(movie) if movie.isdigit() else None)
    print_table(rows, [
        ("showtime_id", "ID"), ("title", "Movie"), ("hall_name", "Hall"),
        ("start_time", "Start"), ("ticket_price", "Price"), ("available_seats", "Free seats"),
    ])


def show_available_seats():
    showtime_id = ask_int("Showtime ID")
    showtime = repo.get_showtime(showtime_id)
    if not showtime:
        print("  Showtime not found.")
        return
    seats = repo.list_available_seats(showtime_id)
    print(f"  {showtime['title']} | {showtime['hall_name']} | {showtime['start_time']}")
    print("  Available seats: " + (", ".join(seats) if seats else "SOLD OUT"))


def buy_ticket():
    customer_id = get_or_create_customer()
    showtime_id = ask_int("Showtime ID")
    showtime = repo.get_showtime(showtime_id)
    if not showtime:
        print("  Showtime not found.")
        return
    seats = repo.list_available_seats(showtime_id)
    if not seats:
        print("  This showtime is sold out.")
        return
    print("  Available seats: " + ", ".join(seats))
    seat = ask("Seat (e.g. A2)")
    try:
        ticket_id = repo.buy_ticket(customer_id, showtime_id, seat)
    except repo.BookingError as exc:
        print(f"  Could not sell ticket: {exc}")
        return
    print(f"  Ticket #{ticket_id} sold: {showtime['title']}, {showtime['hall_name']}, "
          f"seat {seat.upper()}, {showtime['ticket_price']} TL.")


def show_my_tickets():
    email = ask("Customer e-mail")
    customer = repo.find_customer_by_email(email)
    if not customer:
        print("  No customer with this e-mail.")
        return
    print_table(repo.list_customer_tickets(customer["customer_id"]), [
        ("ticket_id", "Ticket"), ("title", "Movie"), ("hall_name", "Hall"),
        ("start_time", "Start"), ("seat_number", "Seat"), ("price", "Price"),
    ])


def cancel_ticket():
    email = ask("Customer e-mail")
    customer = repo.find_customer_by_email(email)
    if not customer:
        print("  No customer with this e-mail.")
        return
    ticket_id = ask_int("Ticket ID to cancel")
    if repo.cancel_ticket(ticket_id, customer["customer_id"]):
        print("  Ticket cancelled.")
    else:
        print("  No such ticket for this customer.")


def show_report():
    print_table(repo.occupancy_report(), [
        ("showtime_id", "ID"), ("title", "Movie"), ("hall_name", "Hall"), ("start_time", "Start"),
        ("sold_seats", "Sold"), ("total_seats", "Total"), ("occupancy_pct", "Occupancy %"),
        ("revenue", "Revenue"),
    ])


MENU = [
    ("List / search movies", show_movies),
    ("Screening schedule", show_showtimes),
    ("Available seats for a showtime", show_available_seats),
    ("Buy a ticket", buy_ticket),
    ("My tickets", show_my_tickets),
    ("Cancel a ticket", cancel_ticket),
    ("Occupancy & revenue report", show_report),
]


def main():
    print("=== Cinema Ticket System ===")
    while True:
        print()
        for i, (label, _) in enumerate(MENU, start=1):
            print(f" {i}. {label}")
        print(" 0. Exit")
        choice = input("Choice: ").strip()
        if choice == "0":
            print("Goodbye!")
            return
        if not choice.isdigit() or not 1 <= int(choice) <= len(MENU):
            print("  Invalid choice.")
            continue
        try:
            MENU[int(choice) - 1][1]()
        except MySQLError as exc:
            print(f"  Database error: {exc}")


if __name__ == "__main__":
    main()
