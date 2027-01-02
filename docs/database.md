# Database: PostgreSQL version

This describes the database behind the web app on `main`, as defined in `prisma/schema.prisma` and `prisma/migrations/`. The MySQL database for the DBA final is separate: see `dba-final/`.

Ten tables hold the campus event data. Two more, `sessions` and `login_attempts`, support sign-in.

## Diagram

```mermaid
erDiagram
  users ||--o{ sessions : "has"
  users ||--o{ events : "organizes"
  organizations ||--o{ events : "hosts"
  venues ||--o{ events : "holds"
  categories ||--o{ events : "groups"
  events ||--o{ ticket_types : "has"
  users ||--o{ bookings : "has"
  bookings ||--o{ booking_items : "has"
  ticket_types ||--o{ booking_items : "appears in"
  bookings ||--o| payments : "has"
  users ||--o{ reviews : "has"
  events ||--o{ reviews : "has"
  login_attempts {
    int login_attempt_id PK
    char key_hash
    timestamptz attempted_at
  }
```

`login_attempts` has no foreign key on purpose: it also counts tries for emails that have no account.

## Tables

### `users`

Everyone with an account.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `user_id` | SERIAL | No | Primary key |
| `first_name` | VARCHAR(50) | No |  |
| `last_name` | VARCHAR(50) | No |  |
| `email` | VARCHAR(120) | No | Unique |
| `password_hash` | VARCHAR(255) | No |  |
| `role` | enum | No | One of `attendee`, `organizer`, `admin`. Default: `attendee` |
| `created_at` | TIMESTAMPTZ | No | Default: current time |

### `sessions`

Signed-in browsers, kept for 7 days.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `token_hash` | CHAR(64) | No | Primary key |
| `user_id` | INTEGER | No | References `users` (on delete: cascade) |
| `expires_at` | TIMESTAMPTZ | No |  |

### `venues`

Places that host events.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `venue_id` | SERIAL | No | Primary key |
| `name` | VARCHAR(100) | No | Unique |
| `building` | VARCHAR(100) | No |  |
| `room` | VARCHAR(20) | Yes |  |
| `capacity` | INTEGER | No |  |

- Checks: `capacity > 0`

### `categories`

Kinds of events.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `category_id` | SERIAL | No | Primary key |
| `name` | VARCHAR(50) | No | Unique |
| `description` | TEXT | Yes |  |

### `organizations`

Student organizations that host events.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `organization_id` | SERIAL | No | Primary key |
| `name` | VARCHAR(120) | No | Unique |
| `short_name` | VARCHAR(20) | No | Unique |
| `description` | TEXT | Yes |  |
| `created_at` | TIMESTAMPTZ | No | Default: current time |

### `events`

Events listed by organizers.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `event_id` | SERIAL | No | Primary key |
| `organizer_id` | INTEGER | No | References `users` (on delete: restrict) |
| `organization_id` | INTEGER | No | References `organizations` (on delete: restrict) |
| `venue_id` | INTEGER | No | References `venues` (on delete: restrict) |
| `category_id` | INTEGER | No | References `categories` (on delete: restrict) |
| `title` | VARCHAR(150) | No |  |
| `description` | TEXT | Yes |  |
| `start_time` | TIMESTAMPTZ | No |  |
| `end_time` | TIMESTAMPTZ | No |  |
| `status` | enum | No | One of `draft`, `published`, `cancelled`, `completed`. Default: `draft` |
| `created_at` | TIMESTAMPTZ | No | Default: current time |

- Checks: `end_time > start_time`

### `ticket_types`

Ticket kinds sold for an event.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `ticket_type_id` | SERIAL | No | Primary key |
| `event_id` | INTEGER | No | References `events` (on delete: cascade) |
| `name` | VARCHAR(50) | No |  |
| `price` | DECIMAL(10,2) | No |  |
| `quantity` | INTEGER | No |  |
| `sales_start` | TIMESTAMPTZ | No |  |
| `sales_end` | TIMESTAMPTZ | No |  |

- Unique together: `event_id`, `name`
- Checks: `price >= 0`; `quantity > 0`; `sales_end > sales_start`

### `bookings`

A student's booking for one event.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `booking_id` | SERIAL | No | Primary key |
| `user_id` | INTEGER | No | References `users` (on delete: restrict) |
| `status` | enum | No | One of `pending`, `confirmed`, `cancelled`. Default: `pending` |
| `booked_at` | TIMESTAMPTZ | No | Default: current time |

### `booking_items`

The ticket types and quantities in a booking.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `booking_item_id` | SERIAL | No | Primary key |
| `booking_id` | INTEGER | No | References `bookings` (on delete: cascade) |
| `ticket_type_id` | INTEGER | No | References `ticket_types` (on delete: restrict) |
| `quantity` | INTEGER | No |  |
| `unit_price` | DECIMAL(10,2) | No |  |

- Unique together: `booking_id`, `ticket_type_id`
- Checks: `quantity > 0`; `unit_price >= 0`

### `payments`

The payment for a booking (at most one).

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `payment_id` | SERIAL | No | Primary key |
| `booking_id` | INTEGER | No | References `bookings` (on delete: cascade). Unique |
| `amount` | DECIMAL(10,2) | No |  |
| `method` | enum | No | One of `card`, `gcash`, `cash` |
| `status` | enum | No | One of `pending`, `paid`, `failed`, `refunded`. Default: `pending` |
| `transaction_ref` | VARCHAR(100) | Yes | Unique |
| `paid_at` | TIMESTAMPTZ | Yes |  |

- Checks: `amount >= 0`

### `reviews`

Ratings left by attendees.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `review_id` | SERIAL | No | Primary key |
| `user_id` | INTEGER | No | References `users` (on delete: cascade) |
| `event_id` | INTEGER | No | References `events` (on delete: cascade) |
| `rating` | SMALLINT | No |  |
| `comment` | TEXT | Yes |  |
| `created_at` | TIMESTAMPTZ | No | Default: current time |

- Unique together: `user_id`, `event_id`
- Checks: `rating` from 1 to 5

### `login_attempts`

Recent sign-in tries, used to limit password guesses. Rows are removed after 15 minutes, the next time someone signs in or signs up.

| Column | Type | Null? | Notes |
| --- | --- | --- | --- |
| `login_attempt_id` | SERIAL | No | Primary key |
| `key_hash` | CHAR(64) | No |  |
| `attempted_at` | TIMESTAMPTZ | No | Default: current time |
