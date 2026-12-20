-- =====================================================
-- EventHive - PostgreSQL schema
-- =====================================================



-- ---------- Refresh updated_at ----------
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ ;



-- =====================================================
-- USERS
-- =====================================================
CREATE TABLE IF NOT EXISTS users (
  id         SERIAL PRIMARY KEY,
  name       VARCHAR(100) NOT NULL,
  email      VARCHAR(100) NOT NULL UNIQUE,
  password   VARCHAR(255) NOT NULL,           
  role       VARCHAR(20)  NOT NULL DEFAULT 'attendee'
             CHECK (role IN ('attendee', 'organizer')),
  created_at TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);



CREATE TRIGGER trg_users_updated_at
BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- A user who organizes events cannot be changed to an attendee.
CREATE OR REPLACE FUNCTION prevent_organizer_role_downgrade()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF OLD.role = 'organizer'
     AND NEW.role <> 'organizer'
     AND EXISTS (SELECT 1 FROM events WHERE organizer_id = OLD.id) THEN
    RAISE EXCEPTION 'A user who organizes events must remain an organizer';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_users_preserve_organizer_role
BEFORE UPDATE OF role ON users
FOR EACH ROW EXECUTE FUNCTION prevent_organizer_role_downgrade();


-- =====================================================
-- EVENTS
-- =====================================================
CREATE TABLE IF NOT EXISTS events (
  id              SERIAL PRIMARY KEY,
  title           VARCHAR(100)  NOT NULL,
  description     TEXT          NOT NULL,
  category        VARCHAR(100)  NOT NULL,
  date            TIMESTAMPTZ   NOT NULL,
  location        VARCHAR(255)  NOT NULL,
  total_seats     INT           NOT NULL CHECK (total_seats > 0),
  available_seats INT           NOT NULL,
  price           NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  organizer_id    INT           NOT NULL REFERENCES users(id),
  created_at      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  CHECK (available_seats >= 0 AND available_seats <= total_seats)
);

CREATE INDEX IF NOT EXISTS idx_events_organizer_id ON events(organizer_id);

CREATE TRIGGER trg_events_updated_at
BEFORE UPDATE ON events
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE OR REPLACE FUNCTION validate_event_organizer()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE organizer_role VARCHAR(20);
BEGIN
  SELECT role INTO organizer_role
  FROM users
  WHERE id = NEW.organizer_id;

  IF organizer_role IS DISTINCT FROM 'organizer' THEN
    RAISE EXCEPTION 'An event must belong to a user with the organizer role';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_events_require_organizer
BEFORE INSERT OR UPDATE ON events
FOR EACH ROW EXECUTE FUNCTION validate_event_organizer();


-- A new event starts with all seats available
CREATE OR REPLACE FUNCTION set_initial_available_seats()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.available_seats = NEW.total_seats;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_events_initial_seats
BEFORE INSERT ON events
FOR EACH ROW EXECUTE FUNCTION set_initial_available_seats();


-- =====================================================
-- BOOKINGS
-- =====================================================
CREATE TABLE IF NOT EXISTS bookings (
  id             SERIAL PRIMARY KEY,
  event_id       INT           NOT NULL REFERENCES events(id),
  attendee_id    INT           NOT NULL REFERENCES users(id),
  tickets_booked INT           NOT NULL CHECK (tickets_booked >= 1),
  total_price    NUMERIC(10,2) NOT NULL CHECK (total_price >= 0),
  status         VARCHAR(20)   NOT NULL DEFAULT 'confirmed'
                 CHECK (status IN ('confirmed', 'cancelled')),
  created_at     TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);


CREATE INDEX IF NOT EXISTS idx_bookings_event_id    ON bookings(event_id);
CREATE INDEX IF NOT EXISTS idx_bookings_attendee_id ON bookings(attendee_id);

CREATE TRIGGER trg_bookings_updated_at
BEFORE UPDATE ON bookings
FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- On insert: validate, compute total price, reduce seats
CREATE OR REPLACE FUNCTION booking_before_insert()
RETURNS TRIGGER AS $$
DECLARE ev events%ROWTYPE;
BEGIN
  SELECT * INTO ev FROM events WHERE id = NEW.event_id FOR UPDATE;

  IF ev.organizer_id = NEW.attendee_id THEN
    RAISE EXCEPTION 'Organizers cannot book their own events';
  END IF;

  IF NEW.status <> 'confirmed' THEN
    RAISE EXCEPTION 'A new booking must be confirmed';
  END IF;

  IF ev.available_seats < NEW.tickets_booked THEN
    RAISE EXCEPTION 'Not enough seats available';
  END IF;

  NEW.total_price := NEW.tickets_booked * ev.price;

  UPDATE events
  SET available_seats = available_seats - NEW.tickets_booked
  WHERE id = NEW.event_id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_booking_before_insert
BEFORE INSERT ON bookings
FOR EACH ROW EXECUTE FUNCTION booking_before_insert();

-- On update: only confirmed -> cancelled is allowed; cancelling restores seats
CREATE OR REPLACE FUNCTION booking_before_update()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.event_id IS DISTINCT FROM OLD.event_id
     OR NEW.attendee_id IS DISTINCT FROM OLD.attendee_id
     OR NEW.tickets_booked IS DISTINCT FROM OLD.tickets_booked
     OR NEW.total_price IS DISTINCT FROM OLD.total_price THEN
    RAISE EXCEPTION 'Booking details and original total cannot be changed';
  END IF;

  IF OLD.status = 'cancelled' AND NEW.status <> OLD.status THEN
    RAISE EXCEPTION 'A cancelled booking cannot be re-confirmed';
  END IF;

  IF OLD.status = 'confirmed' AND NEW.status = 'cancelled' THEN
    UPDATE events
    SET available_seats = available_seats + OLD.tickets_booked
    WHERE id = OLD.event_id;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_booking_before_update
BEFORE UPDATE ON bookings
FOR EACH ROW EXECUTE FUNCTION booking_before_update();
