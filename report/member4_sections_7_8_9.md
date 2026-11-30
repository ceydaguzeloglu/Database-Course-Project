# Report Draft - Member 4 (Sections 7, 8, 9)

> Draft for the group report. All figures are ready as PNG files in `report/figures/`
> and can be inserted into the Word/PDF report as they are. The Mermaid source of the
> two diagrams is kept below so they can be changed and exported again
> (https://mermaid.live).

---

## 7. Application Modeling Steps

### 7.1 Actors

| Actor | Description |
|---|---|
| Customer | A person who browses movies and buys tickets. |
| Cinema Staff | Views occupancy and revenue for each screening. |

### 7.2 Use Case Diagram

```mermaid
flowchart LR
    C([Customer])
    subgraph SYS [Cinema Ticket System]
        direction TB
        UC1((Search movies))
        UC2((View screening schedule))
        UC4((Buy ticket))
        UC3((View available seats))
        UC5((Register as customer))
        UC6((View my tickets))
        UC7((Cancel ticket))
        UC8((View occupancy & revenue report))
    end
    S([Cinema Staff])
    C --- UC1
    C --- UC2
    C --- UC3
    C --- UC4
    C --- UC6
    C --- UC7
    UC2 --- S
    UC8 --- S
    UC4 -. include .-> UC3
    UC4 -. extend .-> UC5
```

![Use case diagram](figures/fig7_1_use_case.png)

**Figure 7.1 - Use case diagram**

| Use case | Main flow | Alternative flows |
|---|---|---|
| Buy ticket | Customer enters e-mail → chooses a showtime → system lists free seats → customer picks a seat → system stores the ticket at the showtime price. | E-mail not found → register new customer. Seat already sold / not in hall / showtime unknown → error message, nothing is stored. |
| Cancel ticket | Customer opens *My tickets* with their e-mail → presses *Cancel* on a ticket → system deletes the ticket. | Ticket does not belong to that customer → nothing is deleted. |
| View occupancy report | Staff opens the report → system shows sold seats, capacity, occupancy % and revenue per screening. | - |

### 7.3 Class Diagram

The application is organised in three layers: the **presentation layer**
(`web.py`, the Flask web interface, and `main.py`, a console menu), the
**data-access layer** (`repository.py`, all SQL) and the **connection layer**
(`db.py`). Both user interfaces call the same repository functions, so every rule is
implemented only once. The entity classes below mirror the database tables.

```mermaid
classDiagram
    class Category {
        +int category_id
        +string category_name
    }
    class Movie {
        +int movie_id
        +int category_id
        +string title
        +int duration_minutes
        +int release_year
    }
    class Hall {
        +int hall_id
        +string hall_name
    }
    class Seat {
        +int seat_id
        +int hall_id
        +string seat_number
    }
    class Showtime {
        +int showtime_id
        +int movie_id
        +int hall_id
        +datetime start_time
        +decimal ticket_price
    }
    class Customer {
        +int customer_id
        +string first_name
        +string last_name
        +string email
        +string phone
        +date registration_date
    }
    class Ticket {
        +int ticket_id
        +int customer_id
        +int showtime_id
        +int hall_id
        +string seat_number
        +decimal price
        +datetime sale_timestamp
    }
    Category "1" -- "0..*" Movie
    Movie "1" -- "0..*" Showtime
    Hall "1" -- "1..*" Seat
    Hall "1" -- "0..*" Showtime
    Customer "1" -- "0..*" Ticket
    Showtime "1" -- "0..*" Ticket
    Seat "1" -- "0..*" Ticket

    class Database {
        +get_connection()
        +transaction()
    }
    class Repository {
        +list_movies(search)
        +list_showtimes(movie_id)
        +get_showtime(showtime_id)
        +list_available_seats(showtime_id)
        +list_seats_with_status(showtime_id)
        +find_customer_by_email(email)
        +add_customer(first, last, email, phone)
        +buy_ticket(customer_id, showtime_id, seat)
        +list_customer_tickets(customer_id)
        +cancel_ticket(ticket_id, customer_id)
        +occupancy_report()
    }
    class WebApp {
        +index()
        +showtime(showtime_id)
        +buy(showtime_id)
        +tickets()
        +cancel()
        +report()
    }
    class ConsoleApp {
        +main()
    }
    WebApp --> Repository : calls
    ConsoleApp --> Repository : calls
    Repository --> Database : uses
```

![Class diagram](figures/fig7_2_class_diagram.png)

**Figure 7.2 - Class diagram**

---

## 8. Application Implementation

### 8.1 Technologies

| Component | Choice |
|---|---|
| DBMS | MySQL 8.4 (InnoDB) |
| Language | Python 3 |
| Driver | `mysql-connector-python` (official Oracle driver) |
| Web framework | Flask 3 (web interface with a clickable seat map) |
| Interface | Web pages in the browser; a console menu is also included |

### 8.2 Connecting to the Database

Connection settings are read from a `.env` file so the password is not written in
the source code. Each operation is wrapped in a transaction that commits on success
and rolls back on error:

```python
def get_connection():
    _load_env_file()
    return mysql.connector.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", "3306")),
        user=os.getenv("DB_USER", "root"),
        password=os.getenv("DB_PASSWORD", ""),
        database=os.getenv("DB_NAME", "CinemaTicketSystem"),
        charset="utf8mb4",
    )

@contextmanager
def transaction():
    conn = get_connection()
    cur = conn.cursor(dictionary=True)
    try:
        yield cur
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cur.close()
        conn.close()
```

### 8.3 Reading Data - Available Seats

The application lists the seats of the showtime's hall that have no ticket yet.
The value typed by the user is sent as a parameter (`%s`), which protects the
system against SQL injection:

```python
sql = """
    SELECT s.seat_number
    FROM Showtime AS sh
    JOIN Seat AS s ON s.hall_id = sh.hall_id
    WHERE sh.showtime_id = %s
      AND NOT EXISTS (SELECT 1 FROM Ticket AS t
                      WHERE t.showtime_id = sh.showtime_id
                        AND t.seat_number = s.seat_number)
    ORDER BY s.seat_number
"""
cur.execute(sql, (showtime_id,))
```

### 8.4 Writing Data - Selling a Ticket

Selling a ticket is the most critical operation, because two customers must never
get the same seat. It is done in one transaction:

1. Lock the showtime row with `SELECT ... FOR UPDATE` and read its hall and price.
2. Check that the seat exists in that hall.
3. Insert the ticket. If the `UNIQUE (showtime_id, seat_number)` constraint is
   violated, the error is caught and shown as "seat already sold".

```python
cur.execute("SELECT hall_id, ticket_price FROM Showtime "
            "WHERE showtime_id = %s FOR UPDATE", (showtime_id,))
...
try:
    cur.execute("""INSERT INTO Ticket
                   (customer_id, showtime_id, hall_id, seat_number, price)
                   VALUES (%s, %s, %s, %s, %s)""",
                (customer_id, showtime_id, hall_id, seat_number, price))
except errors.IntegrityError as exc:
    if exc.errno == errorcode.ER_DUP_ENTRY:
        raise BookingError("Seat is already sold for this showtime.")
```

The ticket's `hall_id` and `price` are taken from the showtime, not from the user,
so the composite foreign keys defined in Section 5 are always satisfied and the
customer always pays the listed price.

### 8.5 Interface

The user works with the system through a web interface built with Flask. It runs on
the same computer (http://127.0.0.1:5000) and has four pages. Each page only calls
functions of `repository.py`; no SQL is written in the web layer.

| Page | What it does | Repository functions |
|---|---|---|
| Movies & showtimes (`/`) | Showtime cards with the number of free seats, movie list with search | `list_showtimes`, `list_movies` |
| Seat map (`/showtime/<id>`) | Free and sold seats of one showtime; the customer picks a seat and buys it | `get_showtime`, `list_seats_with_status`, `find_customer_by_email`, `add_customer`, `buy_ticket` |
| My tickets (`/tickets`) | Tickets of a customer, found by e-mail, with a *Cancel* button | `list_customer_tickets`, `cancel_ticket` |
| Report (`/report`) | Sold seats, occupancy and revenue of every showtime | `occupancy_report` |

![Movies and showtimes page](figures/fig8_1_showtimes.png)

**Figure 8.1 - Movies & showtimes.** Free seats are counted from the database; the
first screening of *The Lion King* is sold out.

![Seat map](figures/fig8_2_seatmap.png)

**Figure 8.2 - Seat map.** Sold seats are red and cannot be clicked; the chosen seat
is yellow. An existing customer only enters their e-mail.

![Ticket sold](figures/fig8_3_ticket_sold.png)

**Figure 8.3 - Buying a ticket.** After the purchase the customer sees the new ticket
on the *My tickets* page, where it can also be cancelled.

![Already sold error](figures/fig8_4_already_sold.png)

**Figure 8.4 - Error when choosing an already sold seat.** The request was sent for a
seat that had just been sold; the `UNIQUE (showtime_id, seat_number)` constraint
rejected it and nothing was stored.

![Occupancy and revenue report](figures/fig8_5_report.png)

**Figure 8.5 - Occupancy & revenue report.** The result of the occupancy query,
shown live from the database.

![Search for drama](figures/fig8_6_search.png)

**Figure 8.6 - Searching movies by category** ("drama").

### 8.6 Testing

| Test | Expected result | Result |
|---|---|---|
| Search movies by category "drama" | Only drama movies listed | Passed |
| Search with `' OR 1=1 --` | No rows (input treated as text) | Passed |
| Buy a free seat | Ticket stored, seat disappears from free list | Passed |
| Buy the same seat again | "already sold" error, nothing stored | Passed |
| Buy seat `Z9` (not in hall) | "does not exist in this hall" error | Passed |
| Buy for unknown showtime | "Showtime not found" error | Passed |
| Cancel another customer's ticket | Not deleted | Passed |
| Cancel own ticket | Deleted | Passed |
| Occupancy report | Sold/total/percentage/revenue per showtime | Passed |

---

## 9. References

1. Elmasri, R., & Navathe, S. B. (2016). *Fundamentals of Database Systems* (7th ed.). Pearson.
2. Silberschatz, A., Korth, H. F., & Sudarshan, S. (2019). *Database System Concepts* (7th ed.). McGraw-Hill.
3. Oracle Corporation. *MySQL 8.4 Reference Manual*. https://dev.mysql.com/doc/refman/8.4/en/
4. Oracle Corporation. *MySQL Connector/Python Developer Guide*. https://dev.mysql.com/doc/connector-python/en/
5. Python Software Foundation. *Python 3 Documentation*. https://docs.python.org/3/
6. Pallets Projects. *Flask Documentation (3.x)*. https://flask.palletsprojects.com/
7. OWASP Foundation. *SQL Injection Prevention Cheat Sheet*. https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html
8. Object Management Group. (2017). *Unified Modeling Language (UML) Specification, Version 2.5.1*. https://www.omg.org/spec/UML/2.5.1/

> Add the course lecture notes and any sources used by the other members here.
