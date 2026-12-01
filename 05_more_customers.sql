USE CinemaTicketSystem;

START TRANSACTION;

INSERT INTO Customer (first_name, last_name, email, phone) VALUES
    ('Ahmet',  'Kara',   'ahmet.kara@example.com',   '05550000009'),
    ('Fatma',  'Polat',  'fatma.polat@example.com',  '05550000010'),
    ('Mert',   'Eren',   'mert.eren@example.com',    '05550000011'),
    ('Aylin',  'Koc',    'aylin.koc@example.com',    '05550000012'),
    ('Emre',   'Tas',    'emre.tas@example.com',     '05550000013'),
    ('Zehra',  'Gunes',  'zehra.gunes@example.com',  '05550000014'),
    ('Oguz',   'Yildiz', 'oguz.yildiz@example.com',  '05550000015'),
    ('Merve',  'Aksoy',  'merve.aksoy@example.com',  '05550000016'),
    ('Kerem',  'Bulut',  'kerem.bulut@example.com',  '05550000017'),
    ('Ece',    'Demirci','ece.demirci@example.com',  '05550000018');

INSERT INTO Ticket (customer_id, showtime_id, hall_id, seat_number, price)
SELECT c.customer_id, sh.showtime_id, sh.hall_id, v.seat_number, sh.ticket_price
FROM (
    SELECT 'ahmet.kara@example.com' AS email, '2026-12-01 14:00:00' AS start_time, 'A2' AS seat_number
    UNION ALL SELECT 'fatma.polat@example.com', '2026-12-01 14:00:00', 'A3'
    UNION ALL SELECT 'mert.eren@example.com',   '2026-12-01 14:00:00', 'B1'

    UNION ALL SELECT 'aylin.koc@example.com',   '2026-12-02 17:00:00', 'A1'
    UNION ALL SELECT 'emre.tas@example.com',    '2026-12-02 17:00:00', 'A2'

    UNION ALL SELECT 'zehra.gunes@example.com', '2026-12-03 19:00:00', 'A1'
    UNION ALL SELECT 'oguz.yildiz@example.com', '2026-12-03 19:00:00', 'A2'
    UNION ALL SELECT 'merve.aksoy@example.com', '2026-12-03 19:00:00', 'A3'

    UNION ALL SELECT 'ahmet.kara@example.com',  '2026-12-04 15:00:00', 'A3'
    UNION ALL SELECT 'fatma.polat@example.com', '2026-12-04 15:00:00', 'B2'

    UNION ALL SELECT 'mert.eren@example.com',   '2026-12-05 18:00:00', 'A1'
    UNION ALL SELECT 'aylin.koc@example.com',   '2026-12-05 18:00:00', 'A2'
    UNION ALL SELECT 'emre.tas@example.com',    '2026-12-05 18:00:00', 'A3'
    UNION ALL SELECT 'zehra.gunes@example.com', '2026-12-05 18:00:00', 'B1'
    UNION ALL SELECT 'oguz.yildiz@example.com', '2026-12-05 18:00:00', 'B2'

    UNION ALL SELECT 'merve.aksoy@example.com', '2026-12-05 20:00:00', 'A3'
    UNION ALL SELECT 'ahmet.kara@example.com',  '2026-12-05 20:00:00', 'B1'

    UNION ALL SELECT 'fatma.polat@example.com', '2026-12-06 21:00:00', 'B1'

    UNION ALL SELECT 'mert.eren@example.com',   '2026-12-06 14:00:00', 'A1'
    UNION ALL SELECT 'aylin.koc@example.com',   '2026-12-06 14:00:00', 'A2'
    UNION ALL SELECT 'emre.tas@example.com',    '2026-12-06 14:00:00', 'A3'
    UNION ALL SELECT 'zehra.gunes@example.com', '2026-12-06 14:00:00', 'B1'

    UNION ALL SELECT 'oguz.yildiz@example.com', '2026-12-07 19:30:00', 'A1'
    UNION ALL SELECT 'merve.aksoy@example.com', '2026-12-07 19:30:00', 'A2'

    UNION ALL SELECT 'ahmet.kara@example.com',  '2026-12-07 16:00:00', 'A1'
    UNION ALL SELECT 'fatma.polat@example.com', '2026-12-07 16:00:00', 'A2'
    UNION ALL SELECT 'mert.eren@example.com',   '2026-12-07 16:00:00', 'A3'
) AS v
JOIN Customer AS c  ON c.email = v.email
JOIN Showtime AS sh ON sh.start_time = v.start_time;

COMMIT;