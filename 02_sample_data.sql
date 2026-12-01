USE CinemaTicketSystem;
-- DÜZELTİLDİ

-- Run once, in a single connection. Movie must contain at least one row.

START TRANSACTION;

INSERT INTO Hall (hall_name) VALUES ('Hall 1');
SET @hall_1 = LAST_INSERT_ID();

INSERT INTO Hall (hall_name) VALUES ('Hall 2');
SET @hall_2 = LAST_INSERT_ID();

INSERT INTO Seat (hall_id, seat_number) VALUES
    (@hall_1, 'A1'), (@hall_1, 'A2'), (@hall_1, 'A3'),
    (@hall_1, 'B1'), (@hall_1, 'B2'), (@hall_1, 'B3'),
    (@hall_2, 'A1'), (@hall_2, 'A2'), (@hall_2, 'A3'),
    (@hall_2, 'B1'), (@hall_2, 'B2'), (@hall_2, 'B3');

SET @demo_movie_id = (SELECT movie_id FROM Movie ORDER BY movie_id LIMIT 1);
SET @demo_movie_2  = (SELECT movie_id FROM Movie ORDER BY movie_id LIMIT 1 OFFSET 1);
SET @demo_movie_3  = (SELECT movie_id FROM Movie ORDER BY movie_id LIMIT 1 OFFSET 2);
SELECT @demo_movie_id AS selected_movie_id;

INSERT INTO Showtime (movie_id, hall_id, start_time, ticket_price) VALUES
    (@demo_movie_id, @hall_1, '2026-12-01 14:00:00', 200.00),
    (@demo_movie_2,  @hall_2, '2026-12-02 17:00:00', 180.00),
    (@demo_movie_3,  @hall_1, '2026-12-03 19:00:00', 220.00);

COMMIT;

SET @demo_customer_id = (SELECT customer_id FROM Customer ORDER BY customer_id LIMIT 1);

SET @demo_showtime_id = (
    SELECT sh.showtime_id
    FROM Showtime AS sh
    JOIN Hall AS h ON h.hall_id = sh.hall_id
    WHERE h.hall_name = 'Hall 1' AND sh.start_time = '2026-12-01 14:00:00'
);

SELECT @demo_customer_id AS customer_id, @demo_showtime_id AS showtime_id;

INSERT INTO Ticket (customer_id, showtime_id, hall_id, seat_number, price)
SELECT @demo_customer_id, sh.showtime_id, sh.hall_id, 'A1', sh.ticket_price
FROM Showtime AS sh
WHERE sh.showtime_id = @demo_showtime_id;