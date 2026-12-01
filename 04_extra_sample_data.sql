USE CinemaTicketSystem;

START TRANSACTION;

-- 1) Yeni filmler (kategori adı mevcut olanlardan biri olmalı)
INSERT INTO Movie (category_id, title, duration_minutes, release_year)
SELECT c.category_id, v.title, v.duration_minutes, v.release_year
FROM (
    SELECT 'Midnight Express Run' AS title, 112 AS duration_minutes, 2026 AS release_year, 'Action' AS category_name
    UNION ALL SELECT 'Family Weekend',       98, 2025, 'Comedy'
    UNION ALL SELECT 'The Quiet Letter',    126, 2026, 'Drama'
    UNION ALL SELECT 'Space Pups',           91, 2026, 'Animation'
    UNION ALL SELECT 'Orbit Zero',          139, 2026, 'Science Fiction'
) AS v
JOIN Category AS c ON c.category_name = v.category_name;

-- 2) Yeni müşteriler
INSERT INTO Customer (first_name, last_name, email, phone) VALUES
    ('Elif',  'Arslan', 'elif.arslan@example.com',  '05550000005'),
    ('Burak', 'Celik',  'burak.celik@example.com',  '05550000006'),
    ('Deniz', 'Aydin',  'deniz.aydin@example.com',  '05550000007'),
    ('Selin', 'Sahin',  'selin.sahin@example.com',  '05550000008');

-- 3) Yeni seanslar (salon ve film adıyla aranır, tarihler mevcut seanslarla çakışmaz)
INSERT INTO Showtime (movie_id, hall_id, start_time, ticket_price)
SELECT m.movie_id, h.hall_id, v.start_time, v.ticket_price
FROM (
    SELECT 'The Laughing Apartment' AS title, 'Hall 1' AS hall_name, '2026-12-04 15:00:00' AS start_time, 190.00 AS ticket_price
    UNION ALL SELECT 'Little Dragon',        'Hall 2', '2026-12-04 17:00:00', 150.00
    UNION ALL SELECT 'Silent Harbor',        'Hall 1', '2026-12-05 18:00:00', 200.00
    UNION ALL SELECT 'Interstellar Journey', 'Hall 2', '2026-12-05 20:00:00', 230.00
    UNION ALL SELECT 'Midnight Express Run', 'Hall 1', '2026-12-06 21:00:00', 210.00
    UNION ALL SELECT 'Family Weekend',       'Hall 2', '2026-12-06 14:00:00', 160.00
    UNION ALL SELECT 'Orbit Zero',           'Hall 1', '2026-12-07 19:30:00', 240.00
    UNION ALL SELECT 'The Quiet Letter',     'Hall 2', '2026-12-07 16:00:00', 180.00
) AS v
JOIN Movie AS m ON m.title = v.title
JOIN Hall  AS h ON h.hall_name = v.hall_name;

-- 4) Biletler (fiyat ve salon seanstan otomatik gelir)
INSERT INTO Ticket (customer_id, showtime_id, hall_id, seat_number, price)
SELECT c.customer_id, sh.showtime_id, sh.hall_id, v.seat_number, sh.ticket_price
FROM (
    SELECT 'ayse.yilmaz@example.com' AS email, 'The Laughing Apartment' AS title, '2026-12-04 15:00:00' AS start_time, 'A1' AS seat_number
    UNION ALL SELECT 'mehmet.demir@example.com', 'The Laughing Apartment', '2026-12-04 15:00:00', 'A2'
    UNION ALL SELECT 'zeynep.kaya@example.com',  'The Laughing Apartment', '2026-12-04 15:00:00', 'B1'
    UNION ALL SELECT 'ayse.yilmaz@example.com',  'Little Dragon', '2026-12-04 17:00:00', 'A1'
    UNION ALL SELECT 'mehmet.demir@example.com', 'Little Dragon', '2026-12-04 17:00:00', 'A2'
    UNION ALL SELECT 'zeynep.kaya@example.com',  'Little Dragon', '2026-12-04 17:00:00', 'A3'
    UNION ALL SELECT 'can.ozturk@example.com',   'Little Dragon', '2026-12-04 17:00:00', 'B1'
    UNION ALL SELECT 'elif.arslan@example.com',  'Little Dragon', '2026-12-04 17:00:00', 'B2'
    UNION ALL SELECT 'burak.celik@example.com',  'Little Dragon', '2026-12-04 17:00:00', 'B3'
    UNION ALL SELECT 'elif.arslan@example.com',  'Silent Harbor', '2026-12-05 18:00:00', 'B3'
    UNION ALL SELECT 'can.ozturk@example.com',   'Interstellar Journey', '2026-12-05 20:00:00', 'A1'
    UNION ALL SELECT 'deniz.aydin@example.com',  'Interstellar Journey', '2026-12-05 20:00:00', 'A2'
    UNION ALL SELECT 'burak.celik@example.com',  'Midnight Express Run', '2026-12-06 21:00:00', 'A1'
    UNION ALL SELECT 'selin.sahin@example.com',  'Midnight Express Run', '2026-12-06 21:00:00', 'A2'
    UNION ALL SELECT 'ayse.yilmaz@example.com',  'Midnight Express Run', '2026-12-06 21:00:00', 'A3'
    UNION ALL SELECT 'can.ozturk@example.com',   'Midnight Express Run', '2026-12-06 21:00:00', 'B2'
) AS v
JOIN Customer AS c  ON c.email = v.email
JOIN Movie    AS m  ON m.title = v.title
JOIN Showtime AS sh ON sh.movie_id = m.movie_id AND sh.start_time = v.start_time;

COMMIT;