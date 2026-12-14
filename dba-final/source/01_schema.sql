-- =====================================================================
--  SEVS: Campus Event Booking System  (COMP 018 Database Administration)
--  Part 1: DDL (tables, keys, constraints, indexes)          MySQL 8.0+
-- =====================================================================
DROP DATABASE IF EXISTS campus_events;
CREATE DATABASE campus_events CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE campus_events;

-- People who use the system: attendees book, organizers list events, admins manage.
CREATE TABLE users (
  user_id       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  first_name    VARCHAR(50)  NOT NULL,
  last_name     VARCHAR(50)  NOT NULL,
  email         VARCHAR(120) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  role          ENUM('attendee','organizer','admin') NOT NULL DEFAULT 'attendee',
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_users PRIMARY KEY (user_id),
  CONSTRAINT uq_users_email UNIQUE (email),
  CONSTRAINT chk_users_email CHECK (email LIKE '%_@_%._%')
) ENGINE=InnoDB;

-- Student organizations that host events.
CREATE TABLE organizations (
  organization_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name            VARCHAR(120) NOT NULL,
  short_name      VARCHAR(20)  NOT NULL,
  description     TEXT,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_organizations PRIMARY KEY (organization_id),
  CONSTRAINT uq_org_name  UNIQUE (name),
  CONSTRAINT uq_org_short UNIQUE (short_name)
) ENGINE=InnoDB;

-- Rooms and halls on campus where events take place.
CREATE TABLE venues (
  venue_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name     VARCHAR(100) NOT NULL,
  building VARCHAR(100) NOT NULL,
  room     VARCHAR(20)  NULL,
  capacity INT UNSIGNED NOT NULL,
  CONSTRAINT pk_venues PRIMARY KEY (venue_id),
  CONSTRAINT uq_venues_name UNIQUE (name),
  CONSTRAINT chk_venues_capacity CHECK (capacity > 0)
) ENGINE=InnoDB;

-- Kinds of event (Workshop, Concert, Talk ...).
CREATE TABLE categories (
  category_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name        VARCHAR(50) NOT NULL,
  description TEXT,
  CONSTRAINT pk_categories PRIMARY KEY (category_id),
  CONSTRAINT uq_categories_name UNIQUE (name)
) ENGINE=InnoDB;

-- An event hosted by an organization, managed by an organizer account.
CREATE TABLE events (
  event_id        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  organizer_id    INT UNSIGNED NOT NULL,
  organization_id INT UNSIGNED NOT NULL,
  venue_id        INT UNSIGNED NOT NULL,
  category_id     INT UNSIGNED NOT NULL,
  title           VARCHAR(150) NOT NULL,
  description     TEXT,
  start_time      DATETIME NOT NULL,
  end_time        DATETIME NOT NULL,
  status          ENUM('draft','published','cancelled','completed') NOT NULL DEFAULT 'draft',
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_events PRIMARY KEY (event_id),
  CONSTRAINT fk_events_organizer    FOREIGN KEY (organizer_id)    REFERENCES users(user_id)                 ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_events_organization FOREIGN KEY (organization_id) REFERENCES organizations(organization_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_events_venue        FOREIGN KEY (venue_id)        REFERENCES venues(venue_id)               ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_events_category     FOREIGN KEY (category_id)     REFERENCES categories(category_id)        ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_events_time CHECK (end_time > start_time),
  INDEX idx_events_start_time (start_time),
  INDEX idx_events_status_start (status, start_time)
) ENGINE=InnoDB;

-- Ticket tiers of an event (Student, Regular, VIP) with price, stock and sales window.
CREATE TABLE ticket_types (
  ticket_type_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  event_id       INT UNSIGNED NOT NULL,
  name           VARCHAR(50) NOT NULL,
  price          DECIMAL(10,2) NOT NULL,
  quantity       INT UNSIGNED NOT NULL,
  sales_start    DATETIME NOT NULL,
  sales_end      DATETIME NOT NULL,
  CONSTRAINT pk_ticket_types PRIMARY KEY (ticket_type_id),
  CONSTRAINT fk_tt_event FOREIGN KEY (event_id) REFERENCES events(event_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT uq_tt_event_name UNIQUE (event_id, name),
  CONSTRAINT chk_tt_price    CHECK (price >= 0),
  CONSTRAINT chk_tt_quantity CHECK (quantity > 0),
  CONSTRAINT chk_tt_window   CHECK (sales_end > sales_start)
) ENGINE=InnoDB;

-- A user's checkout (the order header).
CREATE TABLE bookings (
  booking_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    INT UNSIGNED NOT NULL,
  status     ENUM('pending','confirmed','cancelled') NOT NULL DEFAULT 'pending',
  booked_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_bookings PRIMARY KEY (booking_id),
  CONSTRAINT fk_bookings_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  INDEX idx_bookings_status (status)
) ENGINE=InnoDB;

-- Lines of a booking: how many tickets of which type, at the price paid (bridge table for the M:N
-- relationship between bookings and ticket_types).
CREATE TABLE booking_items (
  booking_item_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  booking_id      INT UNSIGNED NOT NULL,
  ticket_type_id  INT UNSIGNED NOT NULL,
  quantity        INT UNSIGNED NOT NULL,
  unit_price      DECIMAL(10,2) NOT NULL,
  CONSTRAINT pk_booking_items PRIMARY KEY (booking_item_id),
  CONSTRAINT fk_bi_booking     FOREIGN KEY (booking_id)     REFERENCES bookings(booking_id)         ON DELETE CASCADE  ON UPDATE CASCADE,
  CONSTRAINT fk_bi_ticket_type FOREIGN KEY (ticket_type_id) REFERENCES ticket_types(ticket_type_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT uq_bi_booking_type UNIQUE (booking_id, ticket_type_id),
  CONSTRAINT chk_bi_quantity CHECK (quantity BETWEEN 1 AND 10),
  CONSTRAINT chk_bi_price    CHECK (unit_price >= 0)
) ENGINE=InnoDB;

-- One payment per booking (1:1).
CREATE TABLE payments (
  payment_id      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  booking_id      INT UNSIGNED NOT NULL,
  amount          DECIMAL(10,2) NOT NULL,
  method          ENUM('card','gcash','cash') NOT NULL,
  status          ENUM('pending','paid','failed','refunded') NOT NULL DEFAULT 'pending',
  transaction_ref VARCHAR(100) NULL,
  paid_at         DATETIME NULL,
  CONSTRAINT pk_payments PRIMARY KEY (payment_id),
  CONSTRAINT fk_payments_booking FOREIGN KEY (booking_id) REFERENCES bookings(booking_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT uq_payments_booking UNIQUE (booking_id),
  CONSTRAINT uq_payments_ref     UNIQUE (transaction_ref),
  CONSTRAINT chk_payments_amount CHECK (amount >= 0),
  CONSTRAINT chk_payments_paid_at CHECK (status <> 'paid' OR paid_at IS NOT NULL)
) ENGINE=InnoDB;

-- Ratings left by attendees after an event (one per user per event).
CREATE TABLE reviews (
  review_id  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    INT UNSIGNED NOT NULL,
  event_id   INT UNSIGNED NOT NULL,
  rating     TINYINT UNSIGNED NOT NULL,
  comment    TEXT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_reviews PRIMARY KEY (review_id),
  CONSTRAINT fk_reviews_user  FOREIGN KEY (user_id)  REFERENCES users(user_id)   ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_reviews_event FOREIGN KEY (event_id) REFERENCES events(event_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT uq_reviews_user_event UNIQUE (user_id, event_id),
  CONSTRAINT chk_reviews_rating CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- Audit trail written only by triggers (who/what/when changed).
CREATE TABLE audit_log (
  audit_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  table_name  VARCHAR(64)  NOT NULL,
  record_id   INT UNSIGNED NOT NULL,
  action      ENUM('INSERT','UPDATE','DELETE') NOT NULL,
  old_value   VARCHAR(255) NULL,
  new_value   VARCHAR(255) NULL,
  changed_by  VARCHAR(100) NOT NULL,
  changed_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_audit_log PRIMARY KEY (audit_id),
  INDEX idx_audit_table_record (table_name, record_id)
) ENGINE=InnoDB;
