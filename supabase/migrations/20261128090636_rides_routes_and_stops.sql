-- =========================================================
-- CARPOOL DATABASE
-- Migration 2: Rides, Routes and Stops
-- =========================================================

-- 1. ENUM TYPES

CREATE TYPE public.ride_status AS ENUM (
    'DRAFT',
    'PUBLISHED',
    'STARTED',
    'COMPLETED',
    'CANCELLED'
);

CREATE TYPE public.stop_type AS ENUM (
    'ORIGIN',
    'DESTINATION',
    'INTERMEDIATE'
);

CREATE TYPE public.stop_source AS ENUM (
    'ORIGIN',
    'DESTINATION',
    'SUGGESTED',
    'HOST_ADDED'
);

CREATE TYPE public.ride_seat_status AS ENUM (
    'AVAILABLE',
    'HELD',
    'BOOKED',
    'BLOCKED'
);


-- 2. RIDES

CREATE TABLE public.rides (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    host_user_id UUID NOT NULL
        REFERENCES public.users(id),

    vehicle_id UUID NOT NULL
        REFERENCES public.vehicles(id),

    origin_name TEXT NOT NULL,
    origin_latitude NUMERIC(10,7) NOT NULL,
    origin_longitude NUMERIC(10,7) NOT NULL,

    destination_name TEXT NOT NULL,
    destination_latitude NUMERIC(10,7) NOT NULL,
    destination_longitude NUMERIC(10,7) NOT NULL,

    departure_at TIMESTAMPTZ NOT NULL,
    estimated_arrival_at TIMESTAMPTZ,

    total_seats_offered INTEGER NOT NULL
        CHECK (total_seats_offered > 0),

    standard_fare NUMERIC(10,2)
        CHECK (standard_fare IS NULL OR standard_fare >= 0),

    ride_status public.ride_status NOT NULL DEFAULT 'DRAFT',

    published_at TIMESTAMPTZ,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_ride_coordinates CHECK (
        origin_latitude BETWEEN -90 AND 90
        AND origin_longitude BETWEEN -180 AND 180
        AND destination_latitude BETWEEN -90 AND 90
        AND destination_longitude BETWEEN -180 AND 180
    ),

    CONSTRAINT valid_ride_times CHECK (
        estimated_arrival_at IS NULL
        OR estimated_arrival_at > departure_at
    )
);


-- 3. RIDE ROUTES
-- Each route change creates a new version.
-- Existing bookings will retain their original route details.

CREATE TABLE public.ride_routes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    ride_id UUID NOT NULL
        REFERENCES public.rides(id) ON DELETE CASCADE,

    route_version INTEGER NOT NULL
        CHECK (route_version > 0),

    origin_latitude NUMERIC(10,7) NOT NULL,
    origin_longitude NUMERIC(10,7) NOT NULL,

    destination_latitude NUMERIC(10,7) NOT NULL,
    destination_longitude NUMERIC(10,7) NOT NULL,

    route_geometry JSONB,

    distance_meters INTEGER
        CHECK (distance_meters IS NULL OR distance_meters > 0),

    duration_seconds INTEGER
        CHECK (duration_seconds IS NULL OR duration_seconds > 0),

    provider TEXT,

    is_current BOOLEAN NOT NULL DEFAULT FALSE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT unique_ride_route_version
        UNIQUE (ride_id, route_version),
        
    CONSTRAINT unique_route_id_ride
    UNIQUE (id, ride_id),    

    CONSTRAINT valid_route_coordinates CHECK (
        origin_latitude BETWEEN -90 AND 90
        AND origin_longitude BETWEEN -180 AND 180
        AND destination_latitude BETWEEN -90 AND 90
        AND destination_longitude BETWEEN -180 AND 180
    )
);

CREATE UNIQUE INDEX unique_current_route_per_ride
ON public.ride_routes(ride_id)
WHERE is_current = TRUE;


-- 4. RIDE STOPS
-- Stops belong to a specific route version.
-- Suggested stops are not automatically bookable.

CREATE TABLE public.ride_stops (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    ride_id UUID NOT NULL
        REFERENCES public.rides(id) ON DELETE CASCADE,

    ride_route_id UUID NOT NULL
        REFERENCES public.ride_routes(id) ON DELETE CASCADE,

    stop_order INTEGER NOT NULL
        CHECK (stop_order >= 0),

    stop_type public.stop_type NOT NULL,

    stop_source public.stop_source NOT NULL,

    location_name TEXT NOT NULL,

    latitude NUMERIC(10,7) NOT NULL,
    longitude NUMERIC(10,7) NOT NULL,

    allows_pickup BOOLEAN NOT NULL DEFAULT FALSE,
    allows_dropoff BOOLEAN NOT NULL DEFAULT FALSE,

    detour_distance_meters INTEGER DEFAULT 0
        CHECK (detour_distance_meters >= 0),

    estimated_arrival_at TIMESTAMPTZ,

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT unique_stop_order_per_route
        UNIQUE (ride_route_id, stop_order),

    CONSTRAINT valid_stop_coordinates CHECK (
        latitude BETWEEN -90 AND 90
        AND longitude BETWEEN -180 AND 180
    ),

    CONSTRAINT stop_ride_route_consistency
        FOREIGN KEY (ride_route_id, ride_id)
        REFERENCES public.ride_routes(id, ride_id)
        ON DELETE CASCADE
);


-- 5. RIDE SEATS
-- Snapshot of the vehicle seats offered for this ride.

CREATE TABLE public.ride_seats (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    ride_id UUID NOT NULL
        REFERENCES public.rides(id) ON DELETE CASCADE,

    vehicle_seat_id UUID NOT NULL
        REFERENCES public.vehicle_seats(id),

    seat_code TEXT NOT NULL,

    seat_category public.seat_category NOT NULL,

    fare NUMERIC(10,2) NOT NULL
        CHECK (fare >= 0),

    seat_status public.ride_seat_status NOT NULL
        DEFAULT 'AVAILABLE',

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT unique_vehicle_seat_per_ride
        UNIQUE (ride_id, vehicle_seat_id),

    CONSTRAINT unique_seat_code_per_ride
        UNIQUE (ride_id, seat_code)
);


-- 6. INDEXES

CREATE INDEX idx_rides_host
ON public.rides(host_user_id);

CREATE INDEX idx_rides_vehicle
ON public.rides(vehicle_id);

CREATE INDEX idx_rides_status_departure
ON public.rides(ride_status, departure_at);

CREATE INDEX idx_rides_origin_destination
ON public.rides(origin_name, destination_name);

CREATE INDEX idx_ride_routes_ride
ON public.ride_routes(ride_id);

CREATE INDEX idx_ride_stops_route_order
ON public.ride_stops(ride_route_id, stop_order);

CREATE INDEX idx_ride_stops_location
ON public.ride_stops(latitude, longitude);

CREATE INDEX idx_ride_seats_ride_status
ON public.ride_seats(ride_id, seat_status);


-- 7. ROW LEVEL SECURITY

ALTER TABLE public.rides ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ride_routes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ride_stops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ride_seats ENABLE ROW LEVEL SECURITY;


-- 8. RIDE ACCESS POLICIES

CREATE POLICY "Users can view published rides"
ON public.rides
FOR SELECT
USING (
    ride_status = 'PUBLISHED'
    OR host_user_id = (SELECT auth.uid())
);

CREATE POLICY "Verified hosts can create their own rides"
ON public.rides
FOR INSERT
WITH CHECK (
    host_user_id = (SELECT auth.uid())
    AND EXISTS (
        SELECT 1
        FROM public.host_profiles hp
        WHERE hp.user_id = (SELECT auth.uid())
          AND hp.verification_status = 'VERIFIED'
    )
    AND EXISTS (
        SELECT 1
        FROM public.vehicles v
        WHERE v.id = vehicle_id
          AND v.host_profile_id = (
              SELECT hp.id
              FROM public.host_profiles hp
              WHERE hp.user_id = (SELECT auth.uid())
          )
          AND v.verification_status = 'VERIFIED'
    )
);

CREATE POLICY "Hosts can update their own rides"
ON public.rides
FOR UPDATE
USING (host_user_id = (SELECT auth.uid()))
WITH CHECK (host_user_id = (SELECT auth.uid()));


-- 9. ROUTE ACCESS POLICIES

CREATE POLICY "Users can view routes of accessible rides"
ON public.ride_routes
FOR SELECT
USING (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND (
              r.ride_status = 'PUBLISHED'
              OR r.host_user_id = (SELECT auth.uid())
          )
    )
);

CREATE POLICY "Hosts can manage their ride routes"
ON public.ride_routes
FOR ALL
USING (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND r.host_user_id = (SELECT auth.uid())
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND r.host_user_id = (SELECT auth.uid())
    )
);


-- 10. STOP ACCESS POLICIES

CREATE POLICY "Users can view stops of accessible rides"
ON public.ride_stops
FOR SELECT
USING (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND (
              r.ride_status = 'PUBLISHED'
              OR r.host_user_id = (SELECT auth.uid())
          )
    )
);

CREATE POLICY "Hosts can manage their ride stops"
ON public.ride_stops
FOR ALL
USING (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND r.host_user_id = (SELECT auth.uid())
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND r.host_user_id = (SELECT auth.uid())
    )
);


-- 11. RIDE SEAT ACCESS POLICIES

CREATE POLICY "Users can view seats of accessible rides"
ON public.ride_seats
FOR SELECT
USING (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND (
              r.ride_status = 'PUBLISHED'
              OR r.host_user_id = (SELECT auth.uid())
          )
    )
);

CREATE POLICY "Hosts can manage their ride seats"
ON public.ride_seats
FOR ALL
USING (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND r.host_user_id = (SELECT auth.uid())
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM public.rides r
        WHERE r.id = ride_id
          AND r.host_user_id = (SELECT auth.uid())
    )
);

-- =========================================================
-- END OF MIGRATION 2
-- =========================================================