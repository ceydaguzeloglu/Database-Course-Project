-- ipek
USE CinemaTicketSystem;

-- Sample rows for Category, Movie and Customer.
-- Run AFTER database.sql and BEFORE cinema-db-backend/02_sample_data.sql
-- (02 needs at least one Movie and one Customer).

START TRANSACTION;

INSERT INTO Category (category_name) VALUES
    ('Action'), ('Comedy'), ('Drama'), ('Animation'), ('Science Fiction');

INSERT INTO Movie (category_id, title, duration_minutes, release_year)
SELECT c.category_id, v.title, v.duration_minutes, v.release_year
FROM (
    SELECT 'Interstellar Journey' AS title, 148 AS duration_minutes, 2026 AS release_year, 'Science Fiction' AS category_name
    UNION ALL SELECT 'The Laughing Apartment', 102, 2026, 'Comedy'
    UNION ALL SELECT 'Silent Harbor',          121, 2025, 'Drama'
    UNION ALL SELECT 'Little Dragon',           95, 2026, 'Animation'
    UNION ALL SELECT 'The Last Chase',         130, 2026, 'Action'
) AS v
JOIN Category AS c ON c.category_name = v.category_name;

INSERT INTO Customer (first_name, last_name, email, phone) VALUES
    ('Ayse',   'Yilmaz', 'ayse.yilmaz@example.com',   '05550000001'),
    ('Mehmet', 'Demir',  'mehmet.demir@example.com',  '05550000002'),
    ('Zeynep', 'Kaya',   'zeynep.kaya@example.com',   '05550000003'),
    ('Can',    'Ozturk', 'can.ozturk@example.com',    '05550000004');

COMMIT;