"""Cinema Ticket System - web interface (Flask).

Run from the cinema-app folder:
    python -m app.web
then open http://127.0.0.1:5000 in a browser.

The web layer only handles pages and forms; every database access goes
through app.repository, exactly like the console application.
"""
import os
import re
from collections import OrderedDict

from flask import Flask, flash, redirect, render_template, request, url_for
from mysql.connector import Error as MySQLError

from app import repository as repo

app = Flask(__name__)
app.secret_key = os.getenv("FLASK_SECRET_KEY") or os.urandom(24)


def _seat_rows(seats):
    """Groups seats like A1, A2, B1 ... into rows: {'A': [...], 'B': [...]}."""
    rows = OrderedDict()

    def key(seat):
        m = re.match(r"([A-Za-z]+)(\d+)", seat["seat_number"])
        return (m.group(1), int(m.group(2))) if m else (seat["seat_number"], 0)

    for seat in sorted(seats, key=key):
        rows.setdefault(key(seat)[0], []).append(seat)
    return rows


@app.errorhandler(MySQLError)
def database_error(exc):
    return render_template("error.html", message=str(exc)), 500


@app.route("/")
def index():
    search = request.args.get("q", "").strip()
    movies = repo.list_movies(search or None)
    showtimes = repo.list_showtimes()
    return render_template("index.html", movies=movies, showtimes=showtimes, search=search)


@app.route("/showtime/<int:showtime_id>")
def showtime(showtime_id):
    show = repo.get_showtime(showtime_id)
    if not show:
        flash("Showtime not found.", "error")
        return redirect(url_for("index"))
    seats = repo.list_seats_with_status(showtime_id)
    free = sum(1 for s in seats if not s["sold"])
    return render_template("showtime.html", show=show, rows=_seat_rows(seats), free=free, total=len(seats))


@app.route("/showtime/<int:showtime_id>/buy", methods=["POST"])
def buy(showtime_id):
    seat = request.form.get("seat", "").strip()
    email = request.form.get("email", "").strip()
    first = request.form.get("first_name", "").strip()
    last = request.form.get("last_name", "").strip()
    phone = request.form.get("phone", "").strip()

    if not seat:
        flash("Please choose a seat on the map.", "error")
        return redirect(url_for("showtime", showtime_id=showtime_id))
    if not email:
        flash("Please enter your e-mail.", "error")
        return redirect(url_for("showtime", showtime_id=showtime_id))

    customer = repo.find_customer_by_email(email)
    if customer:
        customer_id = customer["customer_id"]
    elif first and last:
        customer_id = repo.add_customer(first, last, email, phone)
    else:
        flash("New customer: please also enter your first and last name.", "error")
        return redirect(url_for("showtime", showtime_id=showtime_id))

    try:
        ticket_id = repo.buy_ticket(customer_id, showtime_id, seat)
    except repo.BookingError as exc:
        flash(str(exc), "error")
        return redirect(url_for("showtime", showtime_id=showtime_id))

    flash(f"Ticket #{ticket_id} sold: seat {seat.upper()}. Enjoy the movie!", "success")
    return redirect(url_for("tickets", email=email))


@app.route("/tickets")
def tickets():
    email = request.args.get("email", "").strip()
    customer = repo.find_customer_by_email(email) if email else None
    rows = repo.list_customer_tickets(customer["customer_id"]) if customer else []
    if email and not customer:
        flash("No customer with this e-mail.", "error")
    return render_template("tickets.html", email=email, customer=customer, tickets=rows)


@app.route("/tickets/cancel", methods=["POST"])
def cancel():
    email = request.form.get("email", "").strip()
    ticket_id = request.form.get("ticket_id", type=int)
    customer = repo.find_customer_by_email(email)
    if customer and ticket_id and repo.cancel_ticket(ticket_id, customer["customer_id"]):
        flash(f"Ticket #{ticket_id} cancelled.", "success")
    else:
        flash("No such ticket for this customer.", "error")
    return redirect(url_for("tickets", email=email))


@app.route("/report")
def report():
    rows = repo.occupancy_report()
    total_revenue = sum(r["revenue"] or 0 for r in rows)
    total_sold = sum(r["sold_seats"] for r in rows)
    return render_template("report.html", rows=rows, total_revenue=total_revenue, total_sold=total_sold)


if __name__ == "__main__":
    # debug stays off; the server only listens on this computer
    app.run(host="127.0.0.1", port=int(os.getenv("PORT", "5000")))
