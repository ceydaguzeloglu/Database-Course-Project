USE CinemaTicketSystem;

-- Extra showtimes and ticket sales so every movie has screenings and the
-- report / seat maps show realistic data.
-- Run AFTER cinema-db-backend/02_sample_data.sql (it needs 'Hall 1' and 'Hall 2').
-- Rows are matched by movie title, hall name and customer e-mail, not by ids.

START TRANSACTION;

INSERT INTO Showtime (movie_id, hall_id, start_time, ticket_price)
SELECT m.movie_id, h.hall_id, v.start_time, v.ticket_price
FROM (
    SELECT 'The Laughing Apartment' AS title, 'Hall 1' AS hall_name, '2026-12-01 18:00:00' AS start_time, 180.00 AS ticket_price
    UNION ALL SELECT 'Interstellar Journey', 'Hall 2', '2026-12-01 20:00:00', 220.00
    UNION ALL SELECT 'Little Dragon',        'Hall 1', '2026-12-02 11:00:00', 150.00
    UNION ALL SELECT 'Silent Harbor',        'Hall 2', '2026-12-02 21:00:00', 190.00
    UNION ALL SELECT 'Little Dragon',        'Hall 2', '2026-12-03 14:00:00', 150.00
) AS v
JOIN Movie AS m ON m.title = v.title
JOIN Hall  AS h ON h.hall_name = v.hall_name;

-- Ticket price and hall always come from the showtime itself.
INSERT INTO Ticket (customer_id, showtime_id, hall_id, seat_number, price)
SELECT c.customer_id, sh.showtime_id, sh.hall_id, v.seat_number, sh.ticket_price
FROM (
              SELECT 'mehmet.demir@example.com' AS email, 'Interstellar Journey' AS title, '2026-12-01 20:00:00' AS start_time, 'A1' AS seat_number
    UNION ALL SELECT 'mehmet.demir@example.com',  'Interstellar Journey',   '2026-12-01 20:00:00', 'A2'
    UNION ALL SELECT 'zeynep.kaya@example.com',   'Interstellar Journey',   '2026-12-01 20:00:00', 'A3'
    UNION ALL SELECT 'can.ozturk@example.com',    'Interstellar Journey',   '2026-12-01 20:00:00', 'B2'
    UNION ALL SELECT 'ayse.yilmaz@example.com',   'The Laughing Apartment', '2026-12-01 18:00:00', 'B1'
    UNION ALL SELECT 'ayse.yilmaz@example.com',   'The Laughing Apartment', '2026-12-01 18:00:00', 'B2'
    UNION ALL SELECT 'zeynep.kaya@example.com',   'Silent Harbor',          '2026-12-02 21:00:00', 'A2'
    -- the morning Little Dragon screening is sold out
    UNION ALL SELECT 'can.ozturk@example.com',    'Little Dragon',          '2026-12-02 11:00:00', 'A1'
    UNION ALL SELECT 'can.ozturk@example.com',    'Little Dragon',          '2026-12-02 11:00:00', 'A2'
    UNION ALL SELECT 'can.ozturk@example.com',    'Little Dragon',          '2026-12-02 11:00:00', 'A3'
    UNION ALL SELECT 'mehmet.demir@example.com',  'Little Dragon',          '2026-12-02 11:00:00', 'B1'
    UNION ALL SELECT 'mehmet.demir@example.com',  'Little Dragon',          '2026-12-02 11:00:00', 'B2'
    UNION ALL SELECT 'zeynep.kaya@example.com',   'Little Dragon',          '2026-12-02 11:00:00', 'B3'
) AS v
JOIN Customer AS c  ON c.email = v.email
JOIN Movie    AS m  ON m.title = v.title
JOIN Showtime AS sh ON sh.movie_id = m.movie_id AND sh.start_time = v.start_time;

COMMIT;
