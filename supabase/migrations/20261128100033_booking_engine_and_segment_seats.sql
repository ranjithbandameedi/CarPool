
-- ============================================================
-- CARPOOL DATABASE
-- Migration 4: Booking Engine and Segment-Based Seat Allocation
-- ============================================================

-- 1. Enable GiST equality support for UUIDs.
CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA extensions;

-- 2. Booking lifecycle.
CREATE TYPE public.booking_status AS ENUM (
    'PENDING_PAYMENT',
    'CONFIRMED',
    'IN_PROGRESS',
    'COMPLETED',
    'CANCELLED',
    'EXPIRED',
    'DISPUTED'
);

CREATE TYPE public.booking_payment_status AS ENUM (
    'NOT_STARTED',
    'PENDING',
    'PAID',
    'FAILED',
    'REFUND_PENDING',
    'PARTIALLY_REFUNDED',
    'REFUNDED'
);

-- 3. Composite keys ensure booking references stay within
--    the same ride, route and ride-specific seat.

ALTER TABLE public.ride_seats
ADD CONSTRAINT uq_ride_seats_id_ride
UNIQUE (id, ride_id);

ALTER TABLE public.ride_stops
ADD CONSTRAINT uq_ride_stops_id_route_ride
UNIQUE (id, ride_route_id, ride_id);

-- 4. Bookings.
CREATE TABLE public.bookings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    guest_user_id UUID NOT NULL
        REFERENCES public.users(id) ON DELETE RESTRICT,

    ride_id UUID NOT NULL,
    ride_route_id UUID NOT NULL,
    ride_seat_id UUID NOT NULL,

    pickup_stop_id UUID NOT NULL,
    dropoff_stop_id UUID NOT NULL,

    pickup_stop_order INTEGER NOT NULL,
    dropoff_stop_order INTEGER NOT NULL,

    -- Half-open interval: pickup included, drop-off excluded.
    seat_segment INT4RANGE GENERATED ALWAYS AS (
        int4range(pickup_stop_order, dropoff_stop_order, '[)')
    ) STORED,

    fare NUMERIC(10,2) NOT NULL CHECK (fare > 0),
    currency CHAR(3) NOT NULL DEFAULT 'INR',

    status public.booking_status NOT NULL
        DEFAULT 'PENDING_PAYMENT',

    payment_status public.booking_payment_status NOT NULL
        DEFAULT 'PENDING',

    -- Temporary checkout hold; default 10 minutes.
    hold_expires_at TIMESTAMPTZ
        DEFAULT (NOW() + INTERVAL '10 minutes'),

    request_key UUID NOT NULL,

    cancellation_reason TEXT,
    cancelled_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_booking_segment
        CHECK (pickup_stop_order < dropoff_stop_order),

    CONSTRAINT valid_booking_hold
        CHECK (
            status <> 'PENDING_PAYMENT'
            OR hold_expires_at IS NOT NULL
        ),

    CONSTRAINT unique_guest_booking_request
        UNIQUE (guest_user_id, request_key),

    CONSTRAINT fk_booking_route
        FOREIGN KEY (ride_route_id, ride_id)
        REFERENCES public.ride_routes(id, ride_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_booking_ride_seat
        FOREIGN KEY (ride_seat_id, ride_id)
        REFERENCES public.ride_seats(id, ride_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_booking_pickup_stop
        FOREIGN KEY (pickup_stop_id, ride_route_id, ride_id)
        REFERENCES public.ride_stops(id, ride_route_id, ride_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_booking_dropoff_stop
        FOREIGN KEY (dropoff_stop_id, ride_route_id, ride_id)
        REFERENCES public.ride_stops(id, ride_route_id, ride_id)
        ON DELETE RESTRICT
);

-- 5. Database-level protection against overlapping bookings.
--    Different guests can reuse the same seat on sequential segments.
--    Cancelled and expired bookings release their segments.

ALTER TABLE public.bookings
ADD CONSTRAINT no_overlapping_active_seat_bookings
EXCLUDE USING GIST (
    ride_seat_id WITH =,
    seat_segment WITH &&
)
WHERE (
    status IN (
        'PENDING_PAYMENT',
        'CONFIRMED',
        'IN_PROGRESS',
        'COMPLETED',
        'DISPUTED'
    )
);

-- 6. Validate booking ownership, seat and pickup/drop-off stops.
CREATE OR REPLACE FUNCTION public.validate_booking_segment()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
    v_host_user_id UUID;
    v_ride_status public.ride_status;
    v_seat_status public.ride_seat_status;
    v_pickup_order INTEGER;
    v_dropoff_order INTEGER;
BEGIN
    SELECT r.host_user_id, r.ride_status
    INTO v_host_user_id, v_ride_status
    FROM public.rides r
    WHERE r.id = NEW.ride_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ride does not exist.';
    END IF;

    IF NEW.guest_user_id = v_host_user_id THEN
        RAISE EXCEPTION 'A host cannot book their own ride.';
    END IF;

    IF v_ride_status <> 'PUBLISHED' THEN
        RAISE EXCEPTION 'Only published rides can accept bookings.';
    END IF;

    IF NOT EXISTS (
    SELECT 1
    FROM public.ride_routes rr
    WHERE rr.id = NEW.ride_route_id
      AND rr.ride_id = NEW.ride_id
      AND rr.is_current = TRUE
) THEN
    RAISE EXCEPTION
        'Bookings are allowed only on the current active route.';
END IF;

    SELECT rs.seat_status
    INTO v_seat_status
    FROM public.ride_seats rs
    WHERE rs.id = NEW.ride_seat_id
      AND rs.ride_id = NEW.ride_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Selected seat does not belong to this ride.';
    END IF;

    IF v_seat_status = 'BLOCKED' THEN
        RAISE EXCEPTION 'Selected seat is blocked.';
    END IF;

    SELECT s.stop_order
    INTO v_pickup_order
    FROM public.ride_stops s
    WHERE s.id = NEW.pickup_stop_id
      AND s.ride_id = NEW.ride_id
      AND s.ride_route_id = NEW.ride_route_id
      AND s.is_active = TRUE
      AND s.allows_pickup = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Invalid or unavailable pickup stop.';
    END IF;

    SELECT s.stop_order
    INTO v_dropoff_order
    FROM public.ride_stops s
    WHERE s.id = NEW.dropoff_stop_id
      AND s.ride_id = NEW.ride_id
      AND s.ride_route_id = NEW.ride_route_id
      AND s.is_active = TRUE
      AND s.allows_dropoff = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Invalid or unavailable drop-off stop.';
    END IF;

    IF v_pickup_order >= v_dropoff_order THEN
        RAISE EXCEPTION
            'Drop-off must occur after pickup on the selected route.';
    END IF;

    -- Always derive the stop order from trusted database records.
    NEW.pickup_stop_order := v_pickup_order;
    NEW.dropoff_stop_order := v_dropoff_order;

    NEW.updated_at := NOW();

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_booking_segment
BEFORE INSERT OR UPDATE OF
    guest_user_id,
    ride_id,
    ride_route_id,
    ride_seat_id,
    pickup_stop_id,
    dropoff_stop_id
ON public.bookings
FOR EACH ROW
EXECUTE FUNCTION public.validate_booking_segment();

-- 7. Useful lookup indexes.
CREATE INDEX idx_bookings_guest
ON public.bookings(guest_user_id, created_at DESC);

CREATE INDEX idx_bookings_ride
ON public.bookings(ride_id, status);

CREATE INDEX idx_bookings_hold_expiry
ON public.bookings(hold_expires_at)
WHERE status = 'PENDING_PAYMENT';

-- 8. Row-level security.
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;

-- Guests can see their own bookings.
CREATE POLICY bookings_guest_read
ON public.bookings
FOR SELECT
TO authenticated
USING (
    guest_user_id = (SELECT auth.uid())
);

-- Hosts can see bookings for their rides.
CREATE POLICY bookings_host_read
ON public.bookings
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = bookings.ride_id
          AND r.host_user_id = (SELECT auth.uid())
    )
);

-- No direct client INSERT/UPDATE/DELETE policies.
-- Booking creation and sensitive state changes must go
-- through trusted backend functions.
