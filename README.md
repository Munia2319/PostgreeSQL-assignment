# EventHive

EventHive is a PostgreSQL database for managing events and ticket bookings. It supports two user roles: attendees and organizers.

## ERD Diagram

The EventHive entity relationship diagram is available at [DrawSQL](https://drawsql.app/teams/musfika-ikfat/diagrams/eventhive-er).

The diagram shows the tables, primary and foreign keys, constraints, and relationships described below.

## Table Relationships

- `users` stores the platform users. A user is either an `attendee` or an `organizer`.
- `events.organizer_id` is a foreign key that references `users.id`. One organizer can create many events.
- `bookings.event_id` is a foreign key that references `events.id`. One event can have many bookings.
- `bookings.attendee_id` is a foreign key that references `users.id`. One attendee can make many bookings.
- `bookings` acts as a junction record between attendees and events, with additional fields for the number of tickets, total price, status, and timestamps.

## Database Tables

### Users

Stores user names, unique email addresses, passwords, roles, and timestamps.

- Primary key: `id`
- Unique constraint: `email`
- Role constraint: `attendee` or `organizer`

### Events

Stores event details, location, date, category, seat information, price, and its organizer.

- Primary key: `id`
- Foreign key: `organizer_id` references `users(id)`
- `total_seats` must be greater than zero
- `available_seats` must be between zero and `total_seats`
- `price` must be zero or greater

### Bookings

Stores an attendee's booking for an event.

- Primary key: `id`
- Foreign key: `event_id` references `events(id)`
- Foreign key: `attendee_id` references `users(id)`
- `tickets_booked` must be at least one
- `total_price` must be zero or greater
- Status constraint: `confirmed` or `cancelled`

## Schema Features

- The schema creates and updates `users`, `events`, and `bookings`.
- New events automatically start with all seats available.
- Confirmed bookings automatically calculate `total_price` and reduce available seats.
- Cancelling a confirmed booking restores its seats.
- Organizers cannot book their own events.
- `updated_at` values are maintained by triggers.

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
