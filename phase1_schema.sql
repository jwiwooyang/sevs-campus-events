CREATE TABLE users (
  user_id       SERIAL PRIMARY KEY,
  first_name    VARCHAR(50)  NOT NULL,
  last_name     VARCHAR(50)  NOT NULL,
  email         VARCHAR(120) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role          VARCHAR(20)  NOT NULL DEFAULT 'attendee'
                CHECK (role IN ('attendee', 'organizer', 'admin')),
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE TABLE venues (
  venue_id SERIAL PRIMARY KEY,
  name     VARCHAR(100) NOT NULL UNIQUE,
  building VARCHAR(100) NOT NULL,
  room     VARCHAR(20),
  capacity INTEGER NOT NULL CHECK (capacity > 0)
);
CREATE TABLE categories (
  category_id SERIAL PRIMARY KEY,
  name        VARCHAR(50) NOT NULL UNIQUE,
  description TEXT
);
CREATE TABLE organizations (
  organization_id SERIAL PRIMARY KEY,
  name            VARCHAR(120) NOT NULL UNIQUE,
  short_name      VARCHAR(20)  NOT NULL UNIQUE,
  description     TEXT,
  created_at      TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE TABLE events (
  event_id     SERIAL PRIMARY KEY,
  organizer_id INTEGER NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
  organization_id INTEGER NOT NULL REFERENCES organizations(organization_id) ON DELETE RESTRICT,
  venue_id     INTEGER NOT NULL REFERENCES venues(venue_id) ON DELETE RESTRICT,
  category_id  INTEGER NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
  title        VARCHAR(150) NOT NULL,
  description  TEXT,
  start_time   TIMESTAMPTZ NOT NULL,
  end_time     TIMESTAMPTZ NOT NULL,
  status       VARCHAR(20) NOT NULL DEFAULT 'draft'
               CHECK (status IN ('draft', 'published', 'cancelled', 'completed')),
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (end_time > start_time)
);
CREATE TABLE ticket_types (
  ticket_type_id SERIAL PRIMARY KEY,
  event_id    INTEGER NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,
  name        VARCHAR(50) NOT NULL,
  price       NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  quantity    INTEGER NOT NULL CHECK (quantity > 0),
  sales_start TIMESTAMPTZ NOT NULL,
  sales_end   TIMESTAMPTZ NOT NULL,
  UNIQUE (event_id, name),
  CHECK (sales_end > sales_start)
);
CREATE TABLE bookings (
  booking_id SERIAL PRIMARY KEY,
  user_id    INTEGER NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
  status     VARCHAR(20) NOT NULL DEFAULT 'pending'
             CHECK (status IN ('pending', 'confirmed', 'cancelled')),
  booked_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE booking_items (
  booking_item_id SERIAL PRIMARY KEY,
  booking_id     INTEGER NOT NULL REFERENCES bookings(booking_id) ON DELETE CASCADE,
  ticket_type_id INTEGER NOT NULL REFERENCES ticket_types(ticket_type_id) ON DELETE RESTRICT,
  quantity       INTEGER NOT NULL CHECK (quantity > 0),
  unit_price     NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
  UNIQUE (booking_id, ticket_type_id)
);
CREATE TABLE payments (
  payment_id      SERIAL PRIMARY KEY,
  booking_id      INTEGER NOT NULL UNIQUE REFERENCES bookings(booking_id) ON DELETE CASCADE,
  amount          NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
  method          VARCHAR(20) NOT NULL CHECK (method IN ('card', 'gcash', 'cash')),
  status          VARCHAR(20) NOT NULL DEFAULT 'pending'
                  CHECK (status IN ('pending', 'paid', 'failed', 'refunded')),
  transaction_ref VARCHAR(100) UNIQUE,
  paid_at         TIMESTAMPTZ
);
CREATE TABLE reviews (
  review_id  SERIAL PRIMARY KEY,
  user_id    INTEGER NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
  event_id   INTEGER NOT NULL REFERENCES events(event_id) ON DELETE CASCADE,
  rating     SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment    TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, event_id)
);
CREATE INDEX idx_events_start_time   ON events(start_time);
CREATE INDEX idx_events_category     ON events(category_id);
CREATE INDEX idx_events_venue        ON events(venue_id);
CREATE INDEX idx_events_organizer    ON events(organizer_id);
CREATE INDEX idx_events_organization ON events(organization_id);
CREATE INDEX idx_ticket_types_event  ON ticket_types(event_id);
CREATE INDEX idx_bookings_user       ON bookings(user_id);
CREATE INDEX idx_booking_items_type  ON booking_items(ticket_type_id);
CREATE INDEX idx_reviews_event       ON reviews(event_id);
INSERT INTO users (first_name, last_name, email, password_hash, role) VALUES
  ('Ana', 'Cruz', 'ana@school.edu', '$2b$10$examplehashA', 'attendee'),
  ('Ben', 'Lim',  'ben@school.edu', '$2b$10$examplehashB', 'attendee'),
  ('Carla', 'Reyes', 'carla@school.edu', '$2b$10$examplehashC', 'organizer');
INSERT INTO venues (name, building, room, capacity) VALUES
  ('Main Hall', 'Student Center', NULL, 300),
  ('Lab 204', 'Engineering Building', '204', 40);
INSERT INTO categories (name, description) VALUES
  ('Workshop', 'Hands-on learning sessions'),
  ('Concert', 'Live music');
INSERT INTO organizations (name, short_name, description) VALUES
  ('Iskolar Developers Society', 'IDS', 'Student developers building for the PUP community');
INSERT INTO events (organizer_id, organization_id, venue_id, category_id, title, start_time, end_time, status) VALUES
  (3, 1, 1, 1, 'Web Dev Summit', '2027-02-10 09:00+08', '2027-02-10 17:00+08', 'published');
INSERT INTO ticket_types (event_id, name, price, quantity, sales_start, sales_end) VALUES
  (1, 'Student', 150.00, 200, '2027-01-05 00:00+08', '2027-02-09 23:59+08'),
  (1, 'Regular', 250.00,  80, '2027-01-05 00:00+08', '2027-02-09 23:59+08'),
  (1, 'VIP',     500.00,  20, '2027-01-05 00:00+08', '2027-02-09 23:59+08');
INSERT INTO bookings (user_id, status) VALUES (1, 'confirmed'), (2, 'pending');
INSERT INTO booking_items (booking_id, ticket_type_id, quantity, unit_price) VALUES
  (1, 1, 2, 150.00), (1, 3, 1, 500.00), (2, 2, 1, 250.00);
INSERT INTO payments (booking_id, amount, method, status, transaction_ref, paid_at) VALUES
  (1, 800.00, 'gcash', 'paid', 'GC-0001', now());
SELECT t.ticket_type_id, t.name, t.quantity,
       t.quantity - COALESCE(SUM(bi.quantity) FILTER (WHERE b.status <> 'cancelled'), 0) AS remaining
FROM ticket_types t
LEFT JOIN booking_items bi ON bi.ticket_type_id = t.ticket_type_id
LEFT JOIN bookings b       ON b.booking_id = bi.booking_id
WHERE t.event_id = 1
GROUP BY t.ticket_type_id, t.name, t.quantity
ORDER BY t.ticket_type_id;
SELECT e.event_id, e.title,
       SUM(bi.quantity)                 AS tickets_sold,
       SUM(bi.quantity * bi.unit_price) AS revenue
FROM events e
JOIN ticket_types t  ON t.event_id = e.event_id
JOIN booking_items bi ON bi.ticket_type_id = t.ticket_type_id
JOIN bookings b      ON b.booking_id = bi.booking_id
WHERE b.status = 'confirmed' AND e.organizer_id = 3
GROUP BY e.event_id, e.title;
CREATE VIEW booking_totals AS
SELECT booking_id, SUM(quantity * unit_price) AS total
FROM booking_items
GROUP BY booking_id;
SELECT * FROM booking_totals ORDER BY 1;
SELECT e.title, c.name AS category, v.name AS venue, e.start_time,
       ROUND(AVG(r.rating), 1) AS avg_rating
FROM events e
JOIN categories c ON c.category_id = e.category_id
JOIN venues v     ON v.venue_id = e.venue_id
LEFT JOIN reviews r ON r.event_id = e.event_id
WHERE e.status = 'published' AND e.start_time > now()
GROUP BY e.event_id, c.name, v.name
ORDER BY e.start_time;
