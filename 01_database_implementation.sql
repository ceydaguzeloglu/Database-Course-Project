-- irem
USE CinemaTicketSystem;

-- Requires existing tables: Customer, Movie (movie_id INT PK), Ticket.
-- Run once on a fresh setup. Ticket must be empty before the ALTER TABLE.

CREATE TABLE Hall (
    hall_id INT AUTO_INCREMENT PRIMARY KEY,
    hall_name VARCHAR(50) NOT NULL,
    CONSTRAINT uq_hall_name UNIQUE (hall_name)
) ENGINE = InnoDB;

CREATE TABLE Seat (
    seat_id INT AUTO_INCREMENT PRIMARY KEY,
    hall_id INT NOT NULL,
    seat_number VARCHAR(10) NOT NULL,
    CONSTRAINT uq_seat_hall_number UNIQUE (hall_id, seat_number),
    CONSTRAINT fk_seat_hall FOREIGN KEY (hall_id)
        REFERENCES Hall(hall_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Showtime (
    showtime_id INT AUTO_INCREMENT PRIMARY KEY,
    movie_id INT NOT NULL,
    hall_id INT NOT NULL,
    start_time DATETIME NOT NULL,
    ticket_price DECIMAL(10, 2) NOT NULL,
    CONSTRAINT chk_showtime_price CHECK (ticket_price >= 0),
    CONSTRAINT uq_showtime_hall_start UNIQUE (hall_id, start_time),
    CONSTRAINT uq_showtime_id_hall UNIQUE (showtime_id, hall_id),
    CONSTRAINT fk_showtime_movie FOREIGN KEY (movie_id)
        REFERENCES Movie(movie_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_showtime_hall FOREIGN KEY (hall_id)
        REFERENCES Hall(hall_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE = InnoDB;

ALTER TABLE Ticket
    ADD COLUMN hall_id INT NOT NULL AFTER showtime_id,
    ADD CONSTRAINT fk_ticket_showtime_hall
        FOREIGN KEY (showtime_id, hall_id)
        REFERENCES Showtime(showtime_id, hall_id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    ADD CONSTRAINT fk_ticket_hall_seat
        FOREIGN KEY (hall_id, seat_number)
        REFERENCES Seat(hall_id, seat_number)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    ADD CONSTRAINT uq_ticket_showtime_seat
        UNIQUE (showtime_id, seat_number);