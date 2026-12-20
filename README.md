# EventHive

## Project Overview

EventHive is a PostgreSQL database for managing events and ticket bookings. It stores users, event details, and booking records while keeping seat availability and ticket revenue consistent. The database supports two user roles: attendees and organizers.

## Design Considerations

- User roles are restricted to `attendee` and `organizer`.
- Primary keys uniquely identify each user, event, and booking.
- Foreign keys maintain valid relationships between users, events, and bookings.
- Check constraints validate roles, seat counts, prices, ticket quantities, and booking statuses.
- Unique email addresses prevent duplicate user accounts.
- A new event automatically starts with all seats available.
- Confirmed bookings calculate `total_price` and reduce available seats.
- Cancelling a confirmed booking restores its reserved seats.
- Organizers cannot book their own events.
- Triggers maintain `updated_at` values and booking rules.

## ERD Diagram

The EventHive entity relationship diagram is available at [DrawSQL](https://drawsql.app/teams/musfika-ikfat/diagrams/eventhive-er).

The diagram shows the tables, primary and foreign keys, constraints, and relationships described below.

## Viva Videos

The four viva answers are available in this [Google Drive folder](https://drive.google.com/drive/folders/1sYV_PQo61JBUvSQ7abOLw8PZT302bfLv).

## Query Explanations

### Query 1: Booking History

Uses `INNER JOIN` from `bookings` to `users` and `events`, selecting the required output aliases and ordering by booking ID ascending. It does not filter by status, so cancelled bookings remain in the history.

### Query 2: Events with No Booking History

Uses a correlated `NOT EXISTS` check for any `bookings` row with the event's ID, then orders by event ID ascending. It checks booking history rather than current sales, so an event with only cancelled bookings is not returned.

### Query 3: Available Tech Events

Uses `WHERE` and `AND` to require category `tech`, at least one available seat, and a start time at or after `2027-02-01 09:00:00+06`. The explicit timezone keeps the cutoff fixed at 09:00 in Dhaka regardless of the database session timezone. `ORDER BY` sorts by event start time and then event ID, ascending.

### Query 4: Ticket Sales and Revenue

Uses `WHERE` to include only confirmed bookings, groups by event ID and title so different events with the same title remain separate, and uses `HAVING COUNT(...) > 2` to keep events with more than two confirmed bookings. `SUM(tickets_booked)` gives tickets sold; `SUM(total_price)` uses each booking's stored original total, excluding cancelled bookings. Results sort by revenue descending, then event ID ascending.

## Table Relationships

- **Users organize events — 1:N:** One organizer can organize zero or many events; each event has exactly one organizer. This is implemented by `events.organizer_id` referencing `users.id`.
- **Users make bookings — 1:N:** One user can make zero or many bookings; each booking belongs to exactly one user. This is implemented by `bookings.attendee_id` referencing `users.id`.
- **Events receive bookings — 1:N:** One event can receive zero or many bookings; each booking is for exactly one event. This is implemented by `bookings.event_id` referencing `events.id`.
- **Users attend events — M:N:** A user can book tickets for many events, and an event can have bookings from many users. The `bookings` table resolves this many-to-many relationship and stores details such as ticket quantity, total price, status, and timestamps. The organizer-to-event relationship is separate.

## Database Tables

### Users

Stores user names, unique email addresses, password hashes, roles, and timestamps. All listed fields are required.

- `id`: `SERIAL`
- `name`: `VARCHAR(100)`
- `email`: `VARCHAR(100)`
- `password`: `VARCHAR(255)`
- `role`: `VARCHAR(20)`
- `created_at` and `updated_at`: `TIMESTAMPTZ`
- Primary key: `id`
- Unique constraint: `email`
- `role` defaults to `attendee` and is limited to `attendee` or `organizer`
- `created_at` and `updated_at` default to the current timestamp

The schema stores the password value but does not generate or verify its hash; password hashing is handled outside the database.

### Events

Stores event details, location, date, category, seat information, price, and its organizer. All listed fields are required.

- `id`: `SERIAL`
- `title`: `VARCHAR(100)`
- `description`: `TEXT`
- `category`: `VARCHAR(100)`
- `date`: `TIMESTAMPTZ`
- `location`: `VARCHAR(255)`
- `total_seats` and `available_seats`: `INT`
- `price`: `NUMERIC(10,2)`
- `organizer_id`: `INT`
- `created_at` and `updated_at`: `TIMESTAMPTZ`
- Primary key: `id`
- Foreign key: `organizer_id` references `users(id)`
- `total_seats` must be greater than zero
- `available_seats` must be between zero and `total_seats`
- `price` must be zero or greater
- `created_at` and `updated_at` default to the current timestamp
- New events start with `available_seats` equal to `total_seats`; `organizer_id` must reference a user with the organizer role

### Bookings

Stores a user's booking for an event. All listed fields are required.

- `id`: `SERIAL`
- `event_id` and `attendee_id`: `INT`
- `tickets_booked`: `INT`
- `total_price`: `NUMERIC(10,2)`
- `status`: `VARCHAR(20)`
- `created_at` and `updated_at`: `TIMESTAMPTZ`
- Primary key: `id`
- Foreign key: `event_id` references `events(id)`
- Foreign key: `attendee_id` references `users(id)`
- `tickets_booked` must be at least one
- `total_price` must be zero or greater
- `status` defaults to `confirmed` and is limited to `confirmed` or `cancelled`
- `created_at` and `updated_at` default to the current timestamp
- `total_price` is calculated from the ticket price at booking time and remains unchanged if the event price changes

## Schema Features

- The schema creates and updates `users`, `events`, and `bookings`.
- New events automatically start with all seats available.
- Confirmed bookings automatically calculate `total_price` and reduce available seats.
- Cancelling a confirmed booking restores its seats.
- Organizers cannot book their own events.
- `updated_at` values are maintained by triggers.

## SQL Concepts

- **Constraints:** `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `CHECK`, and `DEFAULT` define valid records and relationships.
- **Triggers and functions:** enforce booking rules, calculate booking totals, adjust seat availability, and refresh timestamps.
- **Joins and subqueries:** `INNER JOIN` combines booking, user, and event details; `NOT EXISTS` finds events with no booking history.
- **Filtering and sorting:** `WHERE`, `AND`, and `ORDER BY` select and order report results.
- **Aggregation:** `COUNT`, `SUM`, `GROUP BY`, and `HAVING` calculate confirmed booking counts, tickets sold, and revenue.

## SQL Files

- `schema.sql` contains the table definitions, constraints, indexes, functions, and triggers.
- `queries.sql` contains the four assignment SQL queries, labeled in query order.

## Setup

Create a PostgreSQL database named `eventhive`, then load the schema:

```sql
psql -U postgres -d eventhive -f schema.sql
```

After creating the required sample data, run the four assignment queries:

```sql
psql -U postgres -d eventhive -f queries.sql
```

## Conclusion

This assignment demonstrates how primary keys, foreign keys, constraints, relationships, joins, filtering, grouping, and triggers create a consistent PostgreSQL database. The EventHive design connects attendees and events through the `bookings` table and supports useful booking, availability, sales, and revenue reports.
