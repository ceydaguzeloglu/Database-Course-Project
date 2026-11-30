USE CinemaTicketSystem;

-- Sample rows for Category, Movie and Customer.
-- Run AFTER database.sql and BEFORE cinema-db-backend/02_sample_data.sql
-- (02 needs at least one Movie and one Customer; it uses the movie with the
-- lowest movie_id, which is Interstellar here).

START TRANSACTION;

INSERT INTO Category (category_name) VALUES
    ('Action'), ('Animation'), ('Drama'), ('Romance'), ('Science Fiction');

-- ORDER BY keeps the movie_id order fixed: Interstellar gets movie_id 1.
INSERT INTO Movie (category_id, title, duration_minutes, release_year)
SELECT c.category_id, v.title, v.duration_minutes, v.release_year
FROM (
    SELECT 1 AS ord, 'Interstellar' AS title, 169 AS duration_minutes, 2014 AS release_year, 'Science Fiction' AS category_name
    UNION ALL SELECT 2, 'Inception',     148, 2010, 'Science Fiction'
    UNION ALL SELECT 3, 'The Lion King',  88, 1994, 'Animation'
    UNION ALL SELECT 4, 'Titanic',       194, 1997, 'Romance'
    UNION ALL SELECT 5, 'Issız Adam',    115, 2008, 'Drama'
) AS v
JOIN Category AS c ON c.category_name = v.category_name
ORDER BY v.ord;

INSERT INTO Customer (first_name, last_name, email, phone) VALUES
    ('Ayse',   'Yilmaz', 'ayse.yilmaz@example.com',   '05550000001'),
    ('Mehmet', 'Demir',  'mehmet.demir@example.com',  '05550000002'),
    ('Zeynep', 'Kaya',   'zeynep.kaya@example.com',   '05550000003'),
    ('Can',    'Ozturk', 'can.ozturk@example.com',    '05550000004');

COMMIT;
