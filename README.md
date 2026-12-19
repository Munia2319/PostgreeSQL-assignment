# EventHive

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

Uses `INNER JOIN` across `bookings`, `users`, and `events` to return each booking with the attendee name and event title. Cancelled bookings are included because the query filters on neither booking status nor booking history.

### Query 2: Events with No Booking History

Uses `NOT EXISTS` to return events that have no booking record at all. This correctly excludes events with confirmed or cancelled bookings, because a cancelled booking still represents booking history.

### Query 3: Available Tech Events

Uses `WHERE` and `AND` to filter technology events with at least one available seat and a date on or after the required starting date. `ORDER BY` presents the results in chronological order.

### Query 4: Ticket Sales and Revenue

Uses `WHERE` to include only confirmed bookings, `GROUP BY` to aggregate by event, `HAVING` to retain events with more than two bookings, and `SUM` and `COUNT` to calculate ticket sales and revenue.

## Table Relationships

- `users` stores the platform users. A user is either an `attendee` or an `organizer`.
- `events.organizer_id` is a foreign key that references `users.id`. One organizer can create many events.
- `bookings.event_id` is a foreign key that references `events.id`. One event can have many bookings.
- `bookings.attendee_id` is a foreign key that references `users.id`. One attendee can make many bookings.
- `bookings` acts as a junction record between attendees and events, with additional fields for the number of tickets, total price, status, and timestamps.

## Database Tables

### Users

Stores user names, unique email addresses, passwords, roles, and timestamps.

- `id`: `SERIAL`
- `name`: `VARCHAR(100)`
- `email`: `VARCHAR(100)`
- `password`: `VARCHAR(255)`
- `role`: `VARCHAR(20)`
- `created_at` and `updated_at`: `TIMESTAMPTZ`
- Primary key: `id`
- Unique constraint: `email`
- Role constraint: `attendee` or `organizer`

### Events

Stores event details, location, date, category, seat information, price, and its organizer.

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

### Bookings

Stores an attendee's booking for an event.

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

## Conclusion

This assignment demonstrates how primary keys, foreign keys, constraints, relationships, joins, filtering, grouping, and triggers create a consistent PostgreSQL database. The EventHive design connects attendees and events through the `bookings` table and supports useful booking, availability, sales, and revenue reports.
