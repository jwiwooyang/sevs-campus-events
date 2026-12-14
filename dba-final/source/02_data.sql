-- =====================================================================
--  Part 2: DML - sample data (historic rows, loaded before the triggers)
-- =====================================================================
USE campus_events;

INSERT INTO users (user_id, first_name, last_name, email, password_hash, role, created_at) VALUES
 (1,  'Carla',   'Reyes',     'carla.reyes@iskolarngbayan.pup.edu.ph',   '$2b$10$Qe7Nf0yJm3k2s9Q1oV6xUeYh3m4K8zZp1cR5tW7aL2bN9dF0gH1i', 'organizer', '2026-07-01 09:00:00'),
 (2,  'Ana',     'Cruz',      'ana.cruz@iskolarngbayan.pup.edu.ph',      '$2b$10$R8sKp2Lm9Qx4Vb7Nc1Zd3uYh6m2K8zZp1cR5tW7aL2bN9dF0gH2j', 'attendee',  '2026-07-03 10:15:00'),
 (3,  'Ben',     'Lim',       'ben.lim@iskolarngbayan.pup.edu.ph',       '$2b$10$T1uWq5Er8Ty2Ui4Op6As8dYh6m2K8zZp1cR5tW7aL2bN9dF0gH3k', 'attendee',  '2026-07-03 11:20:00'),
 (4,  'Miguel',  'Santos',    'miguel.santos@iskolarngbayan.pup.edu.ph', '$2b$10$Y3hJk6Lz9Xc2Vb5Nm8Qw1eYh6m2K8zZp1cR5tW7aL2bN9dF0gH4l', 'organizer', '2026-07-05 08:30:00'),
 (5,  'Bea',     'Villanueva','bea.villanueva@iskolarngbayan.pup.edu.ph','$2b$10$U7iOp0As3Df6Gh9Jk2Lz5xYh6m2K8zZp1cR5tW7aL2bN9dF0gH5m', 'attendee',  '2026-07-10 13:45:00'),
 (6,  'Paolo',   'Garcia',    'paolo.garcia@iskolarngbayan.pup.edu.ph',  '$2b$10$I9oPa2Sd5Fg8Hj1Kl4Zx7cYh6m2K8zZp1cR5tW7aL2bN9dF0gH6n', 'attendee',  '2026-07-12 16:00:00'),
 (7,  'Jasmine', 'Mendoza',   'jasmine.mendoza@iskolarngbayan.pup.edu.ph','$2b$10$O1pAs4Df7Gh0Jk3Lz6Xc9vYh6m2K8zZp1cR5tW7aL2bN9dF0gH7o','attendee',  '2026-08-01 09:10:00'),
 (8,  'Rafael',  'Bautista',  'rafael.bautista@iskolarngbayan.pup.edu.ph','$2b$10$P2aSd5Fg8Hj1Kl4Zx7Cv0bYh6m2K8zZp1cR5tW7aL2bN9dF0gH8p','attendee',  '2026-08-02 10:05:00'),
 (9,  'Lea',     'Navarro',   'lea.navarro@iskolarngbayan.pup.edu.ph',   '$2b$10$A3sDf6Gh9Jk2Lz5Xc8Vb1nYh6m2K8zZp1cR5tW7aL2bN9dF0gH9q', 'organizer', '2026-08-04 14:30:00'),
 (10, 'Kevin',   'Aquino',    'kevin.aquino@iskolarngbayan.pup.edu.ph',  '$2b$10$S4dFg7Hj0Kl3Zx6Cv9Bn2mYh6m2K8zZp1cR5tW7aL2bN9dF0gH0r', 'attendee',  '2026-08-15 15:20:00'),
 (11, 'Trisha',  'Ramos',     'trisha.ramos@iskolarngbayan.pup.edu.ph',  '$2b$10$D5fGh8Jk1Lz4Xc7Vb0Nm3qYh6m2K8zZp1cR5tW7aL2bN9dF0gH1s', 'attendee',  '2026-09-01 08:00:00'),
 (12, 'Admin',   'SEVS',      'sevs.admin@pup.edu.ph',                   '$2b$10$F6gHj9Kl2Zx5Cv8Bn1Mq4wYh6m2K8zZp1cR5tW7aL2bN9dF0gH2t', 'admin',     '2026-07-01 08:00:00');

INSERT INTO organizations (organization_id, name, short_name, description, created_at) VALUES
 (1, 'Iskolar Developers Society', 'IDS', 'Student developers building for the PUP community', '2026-07-01 09:00:00'),
 (2, 'Sinta Music Collective',     'SMC', 'Bands, choirs and open mics on campus',             '2026-07-01 09:00:00'),
 (3, 'Central Student Council',    'CSC', 'The student government of the university',          '2026-07-01 09:00:00'),
 (4, 'Women in Tech PUP',          'WIT', 'Community for women in computing',                  '2026-07-01 09:00:00'),
 (5, 'PUP Debate Society',         'PDS', 'Parliamentary debate and public speaking',          '2026-08-01 09:00:00');

INSERT INTO venues (venue_id, name, building, room, capacity) VALUES
 (1, 'Main Hall',            'Student Center',            NULL,  300),
 (2, 'Lab 204',              'Engineering Building',      '204', 40),
 (3, 'Bulwagang Balagtas',   'Main Building',             NULL,  500),
 (4, 'CCIS AVR',             'College of Computer and Information Sciences', 'AVR', 120),
 (5, 'Freedom Park Stage',   'Open Grounds',              NULL,  800),
 (6, 'Seminar Room 3',       'Main Building',             'S-301', 60);

INSERT INTO categories (category_id, name, description) VALUES
 (1, 'Workshop', 'Hands-on learning sessions'),
 (2, 'Concert',  'Live music'),
 (3, 'Talk',     'Talks, forums and panel discussions'),
 (4, 'Competition', 'Hackathons, debates and contests'),
 (5, 'Social',   'Socials, fairs and community nights');

INSERT INTO events (event_id, organizer_id, organization_id, venue_id, category_id, title, description, start_time, end_time, status, created_at) VALUES
 (1,  1, 3, 1, 2, 'Freshmen Welcome Night', 'Music, games and org booths to welcome the new iskolars.', '2026-08-22 18:00:00', '2026-08-22 22:00:00', 'completed', '2026-07-15 10:00:00'),
 (2,  1, 1, 2, 1, 'Intro to Figma',         'Beginner UI design workshop. Bring a laptop.',            '2026-09-12 13:00:00', '2026-09-12 16:00:00', 'completed', '2026-08-10 10:00:00'),
 (3,  9, 4, 1, 3, 'Women in Tech Forum',    'Panel of alumnae working in the tech industry.',          '2026-10-08 10:00:00', '2026-10-08 15:00:00', 'completed', '2026-09-01 10:00:00'),
 (4,  1, 3, 3, 2, 'Paskuhan sa PUP',        'The university Christmas concert and fair.',              '2026-12-05 17:00:00', '2026-12-05 22:00:00', 'completed', '2026-11-01 10:00:00'),
 (5,  4, 5, 6, 4, 'Inter-College Debate Cup','Parliamentary debate tournament between colleges.',      '2026-11-20 08:00:00', '2026-11-20 17:00:00', 'cancelled', '2026-10-15 10:00:00'),
 (6,  1, 1, 1, 1, 'Web Dev Summit',         'A full day of talks and workshops on modern web development.', '2027-02-10 09:00:00', '2027-02-10 17:00:00', 'published', '2026-11-25 10:00:00'),
 (7,  1, 1, 2, 1, 'SQL Bootcamp',           'From SELECT to stored procedures in one afternoon.',      '2027-01-20 13:00:00', '2027-01-20 16:00:00', 'published', '2026-11-25 11:00:00'),
 (8,  4, 2, 5, 2, 'Battle of the Bands',    'Campus bands compete for the Sinta Cup.',                 '2027-03-05 18:00:00', '2027-03-05 22:00:00', 'published', '2026-11-28 09:00:00'),
 (9,  9, 4, 4, 4, 'HackHer 2027',           '24-hour hackathon for women and allies.',                 '2027-02-20 08:00:00', '2027-02-21 08:00:00', 'published', '2026-12-01 09:00:00'),
 (10, 9, 1, 4, 3, 'Cloud Careers Talk',     'Industry speakers on careers in cloud computing.',        '2027-03-12 13:00:00', '2027-03-12 16:00:00', 'draft',     '2026-12-10 09:00:00');

INSERT INTO ticket_types (ticket_type_id, event_id, name, price, quantity, sales_start, sales_end) VALUES
 (1,  1, 'General', 50.00, 300, '2026-07-23 00:00:00', '2026-08-22 18:00:00'),
 (2,  2, 'Student',  0.00,  40, '2026-08-13 00:00:00', '2026-09-12 13:00:00'),
 (3,  3, 'Regular',120.00, 300, '2026-09-08 00:00:00', '2026-10-08 10:00:00'),
 (4,  4, 'General', 80.00, 450, '2026-11-05 00:00:00', '2026-12-05 17:00:00'),
 (5,  4, 'VIP',    250.00,  50, '2026-11-05 00:00:00', '2026-12-05 17:00:00'),
 (6,  5, 'Delegate',100.00, 60, '2026-10-20 00:00:00', '2026-11-19 23:59:00'),
 (7,  6, 'Student', 150.00, 200, '2026-12-01 00:00:00', '2027-02-09 23:59:00'),
 (8,  6, 'Regular', 250.00,  80, '2026-12-01 00:00:00', '2027-02-09 23:59:00'),
 (9,  6, 'VIP',     500.00,  20, '2026-12-01 00:00:00', '2027-02-09 23:59:00'),
 (10, 7, 'Student',   0.00,  40, '2026-12-01 00:00:00', '2027-01-19 23:59:00'),
 (11, 8, 'General', 100.00, 700, '2026-12-01 00:00:00', '2027-03-04 23:59:00'),
 (12, 8, 'Front Row',300.00, 100, '2026-12-01 00:00:00', '2027-03-04 23:59:00'),
 (13, 9, 'Participant',200.00,100,'2026-12-01 00:00:00', '2027-02-15 23:59:00'),
 (14, 9, 'Mentor',    0.00,  20, '2026-12-01 00:00:00', '2027-02-15 23:59:00'),
 (15, 10,'Student',  50.00, 120, '2026-12-15 00:00:00', '2027-03-11 23:59:00');

INSERT INTO bookings (booking_id, user_id, status, booked_at) VALUES
 (1,  2, 'confirmed', '2026-08-15 18:00:00'),
 (2,  3, 'confirmed', '2026-08-15 19:30:00'),
 (3,  5, 'confirmed', '2026-08-18 12:10:00'),
 (4,  2, 'confirmed', '2026-09-05 13:00:00'),
 (5,  3, 'confirmed', '2026-09-05 14:00:00'),
 (6,  7, 'confirmed', '2026-09-06 09:20:00'),
 (7,  2, 'confirmed', '2026-10-01 10:00:00'),
 (8,  11,'confirmed', '2026-10-02 08:45:00'),
 (9,  2, 'confirmed', '2026-11-28 17:00:00'),
 (10, 3, 'confirmed', '2026-11-28 17:30:00'),
 (11, 6, 'confirmed', '2026-11-29 20:00:00'),
 (12, 8, 'cancelled', '2026-11-30 21:00:00'),
 (13, 10,'cancelled', '2026-11-01 09:00:00'),
 (14, 2, 'confirmed', '2026-12-02 09:00:00'),
 (15, 5, 'confirmed', '2026-12-03 15:30:00'),
 (16, 6, 'pending',   '2026-12-04 11:00:00'),
 (17, 7, 'confirmed', '2026-12-05 08:15:00'),
 (18, 8, 'confirmed', '2026-12-06 19:40:00'),
 (19, 11,'confirmed', '2026-12-08 10:00:00'),
 (20, 3, 'pending',   '2026-12-10 22:05:00');

INSERT INTO booking_items (booking_item_id, booking_id, ticket_type_id, quantity, unit_price) VALUES
 (1,  1,  1, 2,  50.00),
 (2,  2,  1, 2,  50.00),
 (3,  3,  1, 1,  50.00),
 (4,  4,  2, 1,   0.00),
 (5,  5,  2, 1,   0.00),
 (6,  6,  2, 1,   0.00),
 (7,  7,  3, 1, 120.00),
 (8,  8,  3, 2, 120.00),
 (9,  9,  4, 3,  80.00),
 (10, 10, 4, 3,  80.00),
 (11, 11, 5, 2, 250.00),
 (12, 12, 4, 1,  80.00),
 (13, 13, 6, 1, 100.00),
 (14, 14, 7, 2, 150.00),
 (15, 14, 9, 1, 500.00),
 (16, 15, 8, 1, 250.00),
 (17, 16, 7, 1, 150.00),
 (18, 17, 10,1,   0.00),
 (19, 18, 11,4, 100.00),
 (20, 18, 12,1, 300.00),
 (21, 19, 13,1, 200.00),
 (22, 20, 11,2, 100.00);

INSERT INTO payments (payment_id, booking_id, amount, method, status, transaction_ref, paid_at) VALUES
 (1,  1, 100.00, 'gcash', 'paid',     'GC-2026081500001', '2026-08-15 18:02:00'),
 (2,  2, 100.00, 'gcash', 'paid',     'GC-2026081500002', '2026-08-15 19:31:00'),
 (3,  3,  50.00, 'cash',  'paid',     'CA-2026082200001', '2026-08-22 17:30:00'),
 (4,  7, 120.00, 'card',  'paid',     'CD-2026100100001', '2026-10-01 10:01:00'),
 (5,  8, 240.00, 'gcash', 'paid',     'GC-2026100200001', '2026-10-02 08:46:00'),
 (6,  9, 240.00, 'cash',  'paid',     'CA-2026120500001', '2026-12-05 16:00:00'),
 (7,  10,240.00, 'gcash', 'paid',     'GC-2026112800001', '2026-11-28 17:31:00'),
 (8,  11,500.00, 'card',  'paid',     'CD-2026112900001', '2026-11-29 20:02:00'),
 (9,  12, 80.00, 'gcash', 'refunded', 'GC-2026113000001', '2026-11-30 21:01:00'),
 (10, 13,100.00, 'card',  'refunded', 'CD-2026110100001', '2026-11-01 09:02:00'),
 (11, 14,800.00, 'gcash', 'paid',     'GC-2026120200001', '2026-12-02 09:01:00'),
 (12, 15,250.00, 'card',  'paid',     'CD-2026120300001', '2026-12-03 15:31:00'),
 (13, 16,150.00, 'gcash', 'failed',   'GC-2026120400001', NULL),
 (14, 18,700.00, 'gcash', 'paid',     'GC-2026120600001', '2026-12-06 19:41:00'),
 (15, 19,200.00, 'card',  'paid',     'CD-2026120800001', '2026-12-08 10:01:00');

INSERT INTO reviews (review_id, user_id, event_id, rating, comment, created_at) VALUES
 (1, 2, 1, 5, 'Best way to start the semester!',               '2026-08-23 09:00:00'),
 (2, 3, 1, 4, 'Fun night, the lines were a bit long.',         '2026-08-23 10:30:00'),
 (3, 2, 2, 5, 'Clear and practical, I made my first prototype.', '2026-09-13 08:00:00'),
 (4, 7, 2, 4, 'Lab was full but the speaker was great.',        '2026-09-13 12:00:00'),
 (5, 11,3, 5, 'Inspiring panel, very relatable stories.',       '2026-10-09 09:00:00'),
 (6, 2, 3, 4, NULL,                                             '2026-10-09 20:00:00'),
 (7, 3, 4, 5, 'Paskuhan never disappoints.',                    '2026-12-06 09:00:00'),
 (8, 6, 4, 3, 'Great show, sound system needs work.',           '2026-12-06 11:00:00');
