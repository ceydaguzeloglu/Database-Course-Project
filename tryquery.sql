-- tüm müştrtilerin işlemlerinin listesi
USE CinemaTicketSystem;
SELECT c.first_name, c.last_name, m.title AS film, h.hall_name AS salon,
       sh.start_time, t.seat_number, t.price
FROM Ticket AS t
JOIN Customer AS c  ON c.customer_id  = t.customer_id
JOIN Showtime AS sh ON sh.showtime_id = t.showtime_id
JOIN Movie    AS m  ON m.movie_id     = sh.movie_id
JOIN Hall     AS h  ON h.hall_id      = t.hall_id
ORDER BY c.last_name, sh.start_time;

-- müşteri başına bilet sayısı ve harcama

SELECT c.first_name, c.last_name,
       COUNT(t.ticket_id) AS bilet_sayisi,
       SUM(t.price)       AS toplam_harcama
FROM Customer AS c
JOIN Ticket AS t ON t.customer_id = c.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY toplam_harcama DESC;

-- tek bir müşterinin biletleri
SELECT m.title, c.email, h.hall_name, sh.start_time, t.seat_number, t.price
FROM Ticket AS t
JOIN Customer AS c  ON c.customer_id  = t.customer_id
JOIN Showtime AS sh ON sh.showtime_id = t.showtime_id
JOIN Movie    AS m  ON m.movie_id     = sh.movie_id
JOIN Hall     AS h  ON h.hall_id      = t.hall_id
WHERE c.email = 'ayse.yilmaz@example.com'
ORDER BY sh.start_time;

-- belli bi filmi kimler izlemeye gelmiş
SELECT m.title, c.first_name, c.last_name, sh.start_time, t.seat_number
FROM Movie AS m
JOIN Showtime AS sh ON sh.movie_id    = m.movie_id
JOIN Ticket   AS t  ON t.showtime_id  = sh.showtime_id
JOIN Customer AS c  ON c.customer_id  = t.customer_id
WHERE m.title = 'Silent Harbor'
ORDER BY t.seat_number;
-- query5
SELECT sh.showtime_id, m.title AS movie_title, h.hall_name,
       sh.start_time, COUNT(t.ticket_id) AS tickets_sold,
       COALESCE(SUM(t.price), 0) AS total_revenue
FROM Showtime AS sh
JOIN Movie AS m ON m.movie_id = sh.movie_id
JOIN Hall AS h ON h.hall_id = sh.hall_id
LEFT JOIN Ticket AS t ON t.showtime_id = sh.showtime_id
GROUP BY sh.showtime_id, m.title, h.hall_name, sh.start_time
ORDER BY total_revenue DESC, sh.showtime_id;

