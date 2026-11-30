USE CinemaTicketSystem;

-- Assumes Movie has a column named title.

-- Query 1: Full screening schedule
SELECT sh.showtime_id, m.title AS movie_title, h.hall_name,
       sh.start_time, sh.ticket_price
FROM Showtime AS sh
JOIN Movie AS m ON m.movie_id = sh.movie_id
JOIN Hall AS h ON h.hall_id = sh.hall_id
ORDER BY sh.start_time, sh.showtime_id;

-- Setup for Queries 2 and 3 (same connection)
SET @selected_showtime_id = (
    SELECT sh.showtime_id
    FROM Showtime AS sh
    JOIN Hall AS h ON h.hall_id = sh.hall_id
    WHERE h.hall_name = 'Hall 1' AND sh.start_time = '2026-12-01 14:00:00'
);

-- Query 2: Available seats for a screening
SELECT sh.showtime_id, h.hall_name, s.seat_number
FROM Showtime AS sh
JOIN Hall AS h ON h.hall_id = sh.hall_id
JOIN Seat AS s ON s.hall_id = sh.hall_id
WHERE sh.showtime_id = @selected_showtime_id
  AND NOT EXISTS (
      SELECT 1 FROM Ticket AS t
      WHERE t.showtime_id = sh.showtime_id
        AND t.seat_number = s.seat_number
  )
ORDER BY s.seat_number;

-- Query 3: Sold seats and customer information
SELECT t.ticket_id, t.seat_number, c.first_name, c.last_name,
       t.price, t.sale_timestamp
FROM Ticket AS t
JOIN Customer AS c ON c.customer_id = t.customer_id
WHERE t.showtime_id = @selected_showtime_id
ORDER BY t.seat_number;

-- Query 4: Capacity, available seats, and occupancy rate
SELECT sh.showtime_id, m.title AS movie_title, h.hall_name, sh.start_time,
       COALESCE(cap.total_seats, 0) AS total_seats,
       COALESCE(sales.sold_seats, 0) AS sold_seats,
       COALESCE(cap.total_seats, 0) - COALESCE(sales.sold_seats, 0) AS available_seats,
       ROUND(100.0 * COALESCE(sales.sold_seats, 0)
             / NULLIF(cap.total_seats, 0), 2) AS occupancy_percentage
FROM Showtime AS sh
JOIN Movie AS m ON m.movie_id = sh.movie_id
JOIN Hall AS h ON h.hall_id = sh.hall_id
LEFT JOIN (SELECT hall_id, COUNT(*) AS total_seats
           FROM Seat GROUP BY hall_id) AS cap
       ON cap.hall_id = sh.hall_id
LEFT JOIN (SELECT showtime_id, COUNT(*) AS sold_seats
           FROM Ticket GROUP BY showtime_id) AS sales
       ON sales.showtime_id = sh.showtime_id
ORDER BY sh.start_time, sh.showtime_id;

-- Query 5: Ticket sales and revenue per screening
SELECT sh.showtime_id, m.title AS movie_title, h.hall_name, sh.start_time,
       COUNT(t.ticket_id) AS tickets_sold,
       COALESCE(SUM(t.price), 0) AS total_revenue
FROM Showtime AS sh
JOIN Movie AS m ON m.movie_id = sh.movie_id
JOIN Hall AS h ON h.hall_id = sh.hall_id
LEFT JOIN Ticket AS t ON t.showtime_id = sh.showtime_id
GROUP BY sh.showtime_id, m.title, h.hall_name, sh.start_time
ORDER BY total_revenue DESC, sh.showtime_id;
